extends Node
## Emlak sistemi (Aşama 4). Mülk satın alınır, her gün kira geliri işler,
## istenirse satılır. Sahiplik tür bazında adet olarak tutulur (kayıt dostu).

var owned: Dictionary = {}

func _ready() -> void:
	Events.day_changed.connect(_on_day_changed)

func reset() -> void:
	owned = {}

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
	var price := int(Balance.property_data(id).get("price", 0))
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
	var price := int(Balance.property_data(id).get("price", 0))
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
	if count(id) <= 0:
		return false
	var refund := Balance.property_resale_value(id)
	owned[id] = count(id) - 1
	if int(owned[id]) <= 0:
		owned.erase(id)
	GameState.earn(refund, false, "emlak", "Mülk satışı")
	Events.property_sold.emit(id)
	Events.toast.emit(Loc.tf("toast_property_sold", {
		"name": String(Balance.property_data(id).get("name", id)),
		"value": refund,
	}))
	return true

func daily_rent() -> int:
	var total := 0
	for id in owned.keys():
		total += int(Balance.property_data(String(id)).get("rent", 0)) * int(owned[id])
	return total

func portfolio_value() -> int:
	var total := 0
	for id in owned.keys():
		total += Balance.property_resale_value(String(id)) * int(owned[id])
	return total

func _on_day_changed(_day: int) -> void:
	var rent := daily_rent()
	if rent > 0:
		GameState.earn(rent, true, "emlak", "Kira geliri")
		Events.toast.emit(Loc.tf("toast_rent_income", {"amount": rent}))

func to_dict() -> Dictionary:
	return {"owned": owned.duplicate()}

func from_dict(data: Dictionary) -> void:
	owned = {}
	var loaded: Dictionary = data.get("owned", {})
	for id in loaded.keys():
		var key := String(id)
		if Balance.PROPERTIES.has(key):
			owned[key] = maxi(0, int(loaded[id]))
