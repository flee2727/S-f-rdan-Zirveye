extends Node
## Emlak sistemi (Aşama 4). Mülk satın alınır, her gün kira geliri işler,
## istenirse satılır. Sahiplik tür bazında adet olarak tutulur (kayıt dostu).

var owned: Dictionary = {}
var leases: Dictionary = {}
var asking: Dictionary = {}
var improvements: Dictionary = {}
var occupied: Dictionary = {}
var review_days: Dictionary = {}

func _ready() -> void:
	Events.day_changed.connect(_on_day_changed)

func reset() -> void:
	owned = {}
	leases = {}
	asking = {}
	improvements = {}
	occupied = {}
	review_days = {}

func count(id: String) -> int:
	return int(owned.get(id, 0))

func total_owned() -> int:
	var total := 0
	for id in owned.keys():
		total += int(owned[id])
	return total

func max_of(id: String) -> int:
	return int(Balance.property_data(id).get("max", 0))

func can_buy(id: String) -> Dictionary:
	if not Balance.PROPERTIES.has(id):
		return {"ok": false, "reason": "unknown"}
	if count(id) >= max_of(id):
		return {"ok": false, "reason": "limit"}
	var price := price_of(id)
	if not GameState.can_afford(price):
		return {"ok": false, "reason": "money"}
	return {"ok": true, "reason": ""}

func buy(id: String) -> bool:
	var check := can_buy(id)
	if not bool(check["ok"]):
		match String(check["reason"]):
			"money":
				Events.toast.emit(Loc.t("toast_no_money"))
			"limit":
				Events.toast.emit(Loc.t("toast_property_limit"))
			_:
				Events.toast.emit(Loc.t("toast_property_unknown"))
		return false
	var price := price_of(id)
	if not GameState.spend(price, "emlak", "Mülk alımı"):
		Events.toast.emit(Loc.t("toast_no_money"))
		return false
	owned[id] = count(id) + 1
	Events.property_bought.emit(id)
	Events.toast.emit(Loc.tf("toast_property_bought", {
		"name": String(Balance.property_data(id).get("name", id)),
	}))
	return true

func sell(id: String) -> bool:
	if count(id) <= int(occupied.get(id, 0)):
		return false
	var refund := resale_of(id)
	var active_leases: Array = leases.get(id, [])
	if active_leases.size() + int(occupied.get(id, 0)) >= count(id):
		active_leases.pop_back()
	owned[id] = count(id) - 1
	if int(owned[id]) <= 0:
		owned.erase(id)
		asking.erase(id)
		review_days.erase(id)
		improvements.erase(id)
	GameState.earn(refund, false, "emlak", "Mülk satışı")
	Events.property_sold.emit(id)
	Events.toast.emit(Loc.tf("toast_property_sold", {
		"name": String(Balance.property_data(id).get("name", id)),
		"value": refund,
	}))
	return true

func daily_rent() -> int:
	var total := 0
	if Enterprise.active():
		for id in leases:
			for rent in leases[id]:
				total += int(rent)
		return total
	for id in owned.keys():
		total += int(Balance.property_data(String(id)).get("rent", 0)) * int(owned[id])
	return total

func portfolio_value() -> int:
	var total := 0
	for id in owned.keys():
		total += resale_of(String(id)) * int(owned[id])
	return total

func _on_day_changed(_day: int) -> void:
	if Enterprise.active():
		_find_tenants(_day)
	var rent := daily_rent()
	if rent > 0:
		GameState.earn(rent, true, "emlak", "Kira geliri")
		Events.toast.emit(Loc.tf("toast_rent_income", {"amount": rent}))

func to_dict() -> Dictionary:
	return {"owned": owned.duplicate(), "leases": leases.duplicate(true), "asking": asking.duplicate(),
		"improvements": improvements.duplicate(), "occupied": occupied.duplicate(), "review_days": review_days.duplicate()}

func from_dict(data: Dictionary) -> void:
	reset()
	leases = data.get("leases", {}).duplicate(true)
	asking = data.get("asking", {}).duplicate()
	improvements = data.get("improvements", {}).duplicate()
	occupied = data.get("occupied", {}).duplicate()
	review_days = data.get("review_days", {}).duplicate()
	if not data.has("leases"):
		for id in data.get("owned", {}):
			if Balance.PROPERTIES.has(id):
				var legacy: Array = []
				legacy.resize(clampi(int(data.owned[id]), 0, max_of(id)))
				legacy.fill(int(Balance.property_data(id).rent))
				leases[id] = legacy
	var loaded: Dictionary = data.get("owned", {})
	for id in loaded.keys():
		var key := String(id)
		if Balance.PROPERTIES.has(key):
			owned[key] = maxi(0, int(loaded[id]))

func price_of(id: String) -> int:
	var base := int(Balance.property_data(id).get("price", 0))
	return roundi(base * _index()) if Enterprise.active() else base

func _index() -> float:
	return Enterprise.inflation() * (1.0 + sin(Clock.day * 0.14) * 0.13) * (0.7 + City.rent_mult() * 0.3)

func resale_of(id: String) -> int:
	if not Enterprise.active():
		return Balance.property_resale_value(id)
	var base := roundi(Balance.property_resale_value(id) * _index())
	return base + int(improvements.get(id, 0)) * renovation_cost(id) * 6 / 5 if count(id) == 1 else base

func ask_rent(id: String) -> int:
	return int(asking.get(id, Balance.property_data(id).get("rent", 0)))

func rent_reference(id: String) -> int:
	var base := float(Balance.property_data(id).get("rent", 0))
	return maxi(1, roundi(base * _index() * (1.0 + int(improvements.get(id, 0)) * 0.15)))

func listing_wait_days(id: String, rent: int) -> int:
	return maxi(1, ceili(3.0 * rent / rent_reference(id)))

func next_review_day(id: String) -> int:
	return int(review_days.get(id, 0)) if vacant_count(id) > 0 else 0

func list_rent(id: String, rent: int) -> bool:
	if vacant_count(id) <= 0 or rent <= 0 or rent > 100000:
		return false
	if int(asking.get(id, 0)) == rent and next_review_day(id) > 0:
		return true
	asking[id] = rent
	review_days[id] = Clock.day + listing_wait_days(id, rent)
	return true

func cancel_rent_listing(id: String) -> bool:
	if not asking.has(id):
		return false
	asking.erase(id)
	review_days.erase(id)
	return true

func renovation_cost(id: String) -> int:
	return maxi(1, int(Balance.property_data(id).get("price", 0)) / 8)

func renovate(id: String) -> bool:
	var levels := int(improvements.get(id, 0))
	if count(id) <= 0 or levels >= 3 or not GameState.spend(renovation_cost(id), "emlak", "Tadilat"):
		return false
	improvements[id] = levels + 1
	return true

func lease_status(id: String) -> String:
	var active: Array = leases.get(id, [])
	var total := 0
	for rent in active:
		total += int(rent)
	return "%d kiracı · %s/gün · Tadilat %d/3" % [active.size(), UITheme.money(total), int(improvements.get(id, 0))]

func open_gym() -> bool:
	if count("dukkan") <= int(occupied.get("dukkan", 0)) + (leases.get("dukkan", []) as Array).size():
		return false
	if not Enterprise.open_company("Spor salonu", City.selected, 6000, "Çarşı Şubesi"):
		return false
	Enterprise.branches.back()["property"] = "dukkan"
	occupied["dukkan"] = int(occupied.get("dukkan", 0)) + 1
	return true

func vacant_count(id: String) -> int:
	return maxi(0, count(id) - int(occupied.get(id, 0)) - leases.get(id, []).size())

func viewing_rent(id: String, renovated: bool) -> int:
	var base := int(Balance.property_data(id).get("rent", 0))
	var factor := 1.10 if renovated else 0.78
	return roundi(base * _index() * factor)

func sign_viewing_lease(id: String, renovated: bool, quoted_rent: int) -> bool:
	if not Enterprise.active() or vacant_count(id) <= 0:
		return false
	if renovated and int(improvements.get(id, 0)) < 1:
		return false
	if quoted_rent <= 0 or quoted_rent != viewing_rent(id, renovated):
		return false
	_add_lease(id, quoted_rent)
	if vacant_count(id) == 0:
		review_days.erase(id)
	Events.toast.emit("Anahtar teslim! İlk kira gün kapanışında kasaya girer.")
	return true

func _add_lease(id: String, rent: int) -> void:
	var current: Array = leases.get(id, [])
	current.append(rent)
	leases[id] = current

func _find_tenants(day: int) -> void:
	for id in asking:
		if vacant_count(id) <= 0:
			review_days.erase(id)
			continue
		var rent := ask_rent(id)
		var interval := listing_wait_days(id, rent)
		var due := int(review_days.get(id, 0))
		if due > 0 and day < due:
			continue
		# Existing save files used calendar-based searches. Keep that cadence until the next lease.
		if due == 0 and day % interval != 0:
			continue
		_add_lease(id, rent)
		Events.toast.emit("%s kiralandı · %s/gün" % [Balance.property_data(id).name, UITheme.money(rent)])
		if vacant_count(id) > 0:
			review_days[id] = day + interval
		else:
			review_days.erase(id)
