extends Node
## Araç ticareti (Aşama 12): ilanlar, ekspertiz, pazarlık, galeri envanteri ve satış.
## Tüm ilanlar çevrimdışı üretilir; gerçek marka/model kullanılmaz.

signal changed()
signal offer_resolved(listing_id: int, kind: String, amount: int, message: String)

var unlocked := false
var slots := Balance.GALLERY_BASE_SLOTS
var listings: Array = []
var inventory: Array = []
var sales_staff := 0
var deals := 0
var realized_profit := 0
var recent_sales: Array = []
const SALES_WAGE := 90
const DETAIL_COST := 300
const CUSTOMER_INTERVAL := 60.0
const CUSTOMER_EXPRESS_COST := 250

var customer_id := 1
var customer_remaining := CUSTOMER_INTERVAL
var customer_served := false

const REQUESTS := [
	{"client": "Duru Fotoğraf", "segment": "", "clean": true, "repair": false, "bonus": 2},
	{"client": "Ada Çiçek", "segment": "Hatchback", "clean": false, "repair": true, "bonus": 5},
	{"client": "Kıyı Transfer", "segment": "Sedan", "clean": true, "repair": true, "bonus": 7},
	{"client": "Kent Servis", "segment": "", "clean": false, "repair": true, "bonus": 3},
]

const STARTER_SLOTS := 1
const GALLERY_SALES_REQUIRED := 3
const GALLERY_CASH_RESERVE := 3000

var _last_market_day := 0
var _next_id := 1
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	Events.day_changed.connect(_on_day_changed)
	_rng.randomize()

func reset() -> void:
	unlocked = false
	slots = Balance.GALLERY_BASE_SLOTS
	listings.clear()
	inventory.clear()
	sales_staff = 0
	deals = 0
	realized_profit = 0
	recent_sales.clear()
	customer_id = 1
	customer_remaining = CUSTOMER_INTERVAL
	customer_served = false
	_last_market_day = 0
	_next_id = 1
	changed.emit()

func _on_day_changed(_day: int) -> void:
	if not is_unlocked() and not Enterprise.active():
		return
	refresh_listings()
	if Enterprise.active():
		Enterprise.favorites = Enterprise.favorites.filter(func(id): return not find_listing(int(id)).is_empty())
		if sales_staff > 0:
			Enterprise._charge(sales_staff * SALES_WAGE, "arac", "Galeri maaşları")
		for item in inventory:
			item.days_held = int(item.get("days_held", 0)) + 1
	else:
		_auto_sell_pass()

## --- Galeri açılışı ve kapasite ---

func is_unlocked() -> bool:
	return unlocked or Business.is_unlocked("oto_galeri")

func gallery_requirement() -> String:
	if not Enterprise.active():
		return ""
	if deals < GALLERY_SALES_REQUIRED:
		return "sales"
	if not GameState.can_afford(Balance.GALLERY_OPEN_COST + GALLERY_CASH_RESERVE):
		return "reserve"
	return ""

func can_unlock() -> Dictionary:
	return Business.can_unlock("oto_galeri")

func unlock() -> bool:
	if unlocked or Business.is_unlocked("oto_galeri"):
		unlocked = true
		Events.toast.emit("Oto galeri zaten açık.")
		return false
	if not Business.unlock("oto_galeri"):
		return false
	unlocked = true
	listings.clear()
	refresh_listings()
	Events.toast.emit("Oto galeri açıldı. İlanları inceleyip araç alıp satabilirsin.")
	changed.emit()
	return true

func expand_cost() -> int:
	return Balance.GALLERY_EXPAND_COST * slots / Balance.GALLERY_BASE_SLOTS

func expand() -> bool:
	if not is_unlocked():
		return false
	var cost := expand_cost()
	if not GameState.spend(cost, "arac", "Galeri büyütme"):
		Events.toast.emit(Loc.t("toast_no_money"))
		return false
	slots += 2
	Events.toast.emit("Galeri büyüdü: %d araçlık yer." % slots)
	changed.emit()
	return true

func stock_limit() -> int:
	return STARTER_SLOTS if Enterprise.active() and not is_unlocked() else slots

func free_slots() -> int:
	return maxi(0, stock_limit() - inventory.size())

func ensure_market() -> void:
	if Enterprise.active() and _last_market_day != Clock.day:
		if not listings.is_empty() and (is_unlocked() or listings[0].has("budget_factor")):
			_last_market_day = Clock.day
		else:
			refresh_listings()

func inventory_value() -> int:
	var total := 0
	for item in inventory:
		total += fair_value_of(item)
	return total

func inventory_cost() -> int:
	var total := 0
	for item in inventory:
		total += int(item.get("expenses", 0))
	return total

## --- İlan üretimi ---

func refresh_listings() -> void:
	var starter := Enterprise.active() and not is_unlocked()
	if starter and _last_market_day == Clock.day:
		return
	_last_market_day = Clock.day
	if Enterprise.active():
		listings = listings.filter(func(item):
			return Clock.day - int(item.listed_day) < 3 and (not starter or item.has("budget_factor")))
	else:
		listings.clear()
	var count := 2 if starter else _rng.randi_range(3, 5)
	for i in range(count):
		listings.append(_make_listing(starter, i == 0))
	changed.emit()

func _make_listing(starter := false, entry_offer := false) -> Dictionary:
	var ids := ["zeytin", "ruzgar", "kirac", "meltem", "derya"] if starter else Balance.car_ids()
	var model_id := String(ids[_rng.randi_range(0, ids.size() - 1)])
	var model := Balance.car_data(model_id)
	var year := _rng.randi_range(int(model.get("first_year", 2008)), int(model.get("last_year", 2020)))
	var age := maxi(Balance.CALENDAR_YEAR - year, 1)
	var km := int(model.get("km_year", 16000)) * age + _rng.randi_range(-9000, 24000)
	km = maxi(km, 4000)
	var condition := clampf(88.0 - float(age) * 2.1 - float(km) / 9000.0 + _rng.randf_range(-5.0, 5.0), 28.0, 97.0)
	var faults: Array = []
	for visible in [["kaporta", 0.55], ["boya", 0.5], ["suspansiyon", 0.35]]:
		if _rng.randf() < float(visible[1]):
			faults.append(_make_fault(String(visible[0])))
	for hidden in [["motor", 0.38], ["vites", 0.3], ["elektrik", 0.28]]:
		if _rng.randf() < float(hidden[1]) + (100.0 - condition) / 400.0:
			faults.append(_make_fault(String(hidden[0])))
	var clean := _clean_value(model, year, km, condition)
	var ask := int(round(float(clean) * _rng.randf_range(1.02, 1.20)))
	var listing := {
		"id": _next_id,
		"model": model_id,
		"year": year,
		"service_km": maxi(0, km - _rng.randi_range(1200, 18500)),
		"km": km,
		"condition": condition,
		"faults": faults,
		"seller": Balance.SELLER_TYPES[_rng.randi_range(0, Balance.SELLER_TYPES.size() - 1)],
		"patience": _rng.randf_range(0.25, 1.0),
		"ask": ask,
		"agreed": 0,
		"counter": 0,
		"attempts": 0,
		"revealed": false,
		"opened": false,
		"expertise_paid": 0,
		"listed_day": Clock.day,
	}
	if starter:
		# Mahalle pazarında düşük segment, masraflar da aynı oranda ölçeklenir.
		listing.budget_factor = 10400.0 / maxf(1000, clean)
		if entry_offer:
			listing.faults = [{"id": "boya", "severity": 0.42}]
			listing.ask = _rng.randi_range(6650, 7350)
		else:
			listing.ask = _rng.randi_range(7450, 10000)
	_next_id += 1
	return listing

func _make_fault(id: String) -> Dictionary:
	return {
		"id": id,
		"severity": _rng.randf_range(0.35, 1.0),
	}

## --- Değerleme ---

func _clean_value(model: Dictionary, year: int, km: int, condition: float) -> int:
	var age := maxi(Balance.CALENDAR_YEAR - year, 1)
	var age_factor := clampf(1.0 - float(age) * 0.048, 0.30, 1.0)
	var expected_km := float(age * int(model.get("km_year", 16000)))
	var km_factor := clampf(1.0 - (float(km) - expected_km) / maxf(expected_km, 1.0) * 0.18, 0.70, 1.06)
	var cond_factor := 0.72 + condition / 100.0 * 0.28
	return int(round(float(model.get("base", 50000)) * (Enterprise.car_index() if Enterprise.active() else 1.0) * age_factor * km_factor * cond_factor))

func repair_cost_of(vehicle: Dictionary) -> int:
	var model := Balance.car_data(String(vehicle.get("model", "")))
	var base := float(model.get("base", 50000)) * float(vehicle.get("budget_factor", 1.0))
	var total := 0.0
	for fault in vehicle.get("faults", []):
		var data := Balance.fault_data(String(fault.get("id", "")))
		total += base * float(data.get("cost", 0.05)) * float(fault.get("severity", 0.5))
	return int(round(total))

## Onarım görmemiş bir aracın adil piyasa değeri.
func fair_value_of(vehicle: Dictionary) -> int:
	var model := Balance.car_data(String(vehicle.get("model", "")))
	if model.is_empty():
		return 0
	var clean := _clean_value(model, int(vehicle.get("year", 2015)), int(vehicle.get("km", 100000)),
			float(vehicle.get("condition", 70.0))) * float(vehicle.get("budget_factor", 1.0))
	return maxi(1500, clean - repair_cost_of(vehicle) + (500 if bool(vehicle.get("detailed", false)) else 0))

func fair_value(listing: Dictionary) -> int:
	return fair_value_of(listing)

func hidden_faults(listing: Dictionary) -> Array:
	return _faults_matching(listing, true)

func visible_faults(listing: Dictionary) -> Array:
	return _faults_matching(listing, false)

func _faults_matching(vehicle: Dictionary, hidden: bool) -> Array:
	var out: Array = []
	for fault in vehicle.get("faults", []):
		var data := Balance.fault_data(String(fault.get("id", "")))
		if bool(data.get("hidden", false)) == hidden:
			out.append(fault)
	return out

func fault_names(vehicle: Dictionary, include_hidden: bool = true) -> String:
	var names: Array = []
	for fault in vehicle.get("faults", []):
		var data := Balance.fault_data(String(fault.get("id", "")))
		if not include_hidden and bool(data.get("hidden", false)):
			continue
		names.append(String(data.get("name", fault.get("id", "?"))))
	return ", ".join(names)

## --- Ekspertiz ---

func find_listing(id: int) -> Dictionary:
	for listing in listings:
		if int(listing["id"]) == id:
			return listing
	return {}

func inspect(id: int) -> bool:
	var listing := find_listing(id)
	if listing.is_empty():
		return false
	listing["opened"] = true
	changed.emit()
	return true

func expertise_price(listing: Dictionary = {}) -> int:
	return 350 if listing.has("budget_factor") else Balance.EXPERTISE_COST

func run_expertise(id: int) -> bool:
	var listing := find_listing(id)
	if listing.is_empty():
		return false
	if bool(listing.get("revealed", false)):
		Events.toast.emit("Bu araç için ekspertiz yapıldı.")
		return false
	var cost := expertise_price(listing)
	if not GameState.spend(cost, "arac", "Ekspertiz ücreti"):
		Events.toast.emit(Loc.t("toast_no_money"))
		return false
	listing["revealed"] = true
	listing["opened"] = true
	listing["expertise_paid"] = int(listing.get("expertise_paid", 0)) + cost
	changed.emit()
	var report := fault_names(listing)
	var estimate := repair_cost_of(listing)
	Events.toast.emit("Ekspertiz: %s · tahmini tamir %s" % [
		report if not report.is_empty() else "arıza yok", UITheme.money(estimate),
	])
	return true

## --- Pazarlık ---

## Satıcının kabul edeceği alt sınır. Ekspertiz yaptırmak pazarlık gücünü artırır.
func _accept_anchor(listing: Dictionary) -> int:
	var fair := float(fair_value(listing))
	var leverage := 0.0
	if bool(listing.get("revealed", false)):
		leverage += 0.05
	leverage += (1.0 - float(listing.get("patience", 0.5))) * 0.05
	leverage += minf(float(listing.get("attempts", 0)) * 0.01, 0.03)
	return int(round(fair * clampf(1.06 - leverage, 0.92, 1.06)))

func offer(id: int, amount: int) -> Dictionary:
	var listing := find_listing(id)
	if listing.is_empty():
		return _resolve(id, "reject", 0, "İlan bulunamadı.")
	if int(listing.get("counter", 0)) > 0:
		return _resolve(id, "counter", int(listing["counter"]), "Satıcı zaten karşı teklif verdi.")
	if int(listing.get("attempts", 0)) >= Balance.MAX_OFFER_ATTEMPTS:
		return _resolve(id, "silent", 0, "Satıcı bu araç için görüşmeyi kapattı.")
	if amount <= 0:
		return _resolve(id, "reject", 0, "Teklif geçersiz.")
	var ask := int(listing.get("ask", 0))
	listing["attempts"] = int(listing.get("attempts", 0)) + 1
	if amount >= ask:
		listing["agreed"] = amount
		return _resolve(id, "accept", amount, "Satıcı teklifini kabul etti: %s" % UITheme.money(amount))
	var anchor := _accept_anchor(listing)
	if amount >= anchor:
		listing["agreed"] = amount
		return _resolve(id, "accept", amount, "El sıkıştınız: %s" % UITheme.money(amount))
	if amount >= int(round(float(anchor) * 0.90)):
		var counter := int(round(float(anchor) * 1.15))
		listing["counter"] = counter
		changed.emit()
		return _resolve(id, "counter", counter, "Satıcı karşı teklif verdi: %s" % UITheme.money(counter))
	listing["patience"] = maxf(0.0, float(listing.get("patience", 0.5)) - 0.3)
	changed.emit()
	if int(listing.get("attempts", 0)) >= Balance.MAX_OFFER_ATTEMPTS:
		listings.erase(listing)
		changed.emit()
		return _resolve(id, "silent", 0, "Satıcı teklifleri düşük buldu ve ilandan çekildi.")
	return _resolve(id, "reject", 0, "Teklif çok düşük. Satıcı kabul etmedi.")

func _resolve(id: int, kind: String, amount: int, message: String) -> Dictionary:
	Events.toast.emit(message)
	offer_resolved.emit(id, kind, amount, message)
	return {"kind": kind, "amount": amount, "message": message}

func accept_counter(id: int) -> bool:
	var listing := find_listing(id)
	if listing.is_empty():
		return false
	var counter := int(listing.get("counter", 0))
	if counter <= 0:
		return false
	listing["agreed"] = counter
	listing["counter"] = 0
	changed.emit()
	Events.toast.emit("Karşı teklif kabul edildi: %s. Aracı satın alabilirsin." % UITheme.money(counter))
	return true

## --- Satın alma ve galeri ---

func agreed_price(listing: Dictionary) -> int:
	var agreed := int(listing.get("agreed", 0))
	return agreed if agreed > 0 else int(listing.get("ask", 0))

func buy(id: int) -> bool:
	var listing := find_listing(id)
	if listing.is_empty() or (not is_unlocked() and not Enterprise.active()):
		return false
	if free_slots() == 0:
		Events.toast.emit("Stok dolu. Önce elindeki aracı sat.")
		return false
	var price := agreed_price(listing)
	if not GameState.spend(price, "arac", "Araç alımı"):
		Events.toast.emit(Loc.t("toast_no_money"))
		return false
	var owned := {
		"id": int(listing["id"]),
		"model": String(listing["model"]),
		"year": int(listing["year"]),
		"km": int(listing["km"]),
		"condition": float(listing["condition"]),
		"faults": (listing["faults"] as Array).duplicate(true),
		"cost": price,
		"expenses": price + int(listing.get("expertise_paid", 0)),
		"ask": 0,
		"days_held": 0,
		"bought_day": Clock.day,
	}
	if listing.has("budget_factor"):
		owned.budget_factor = float(listing.budget_factor)
	inventory.append(owned)
	listings.erase(listing)
	Events.vehicle_purchased.emit(String(listing["model"]))
	Events.toast.emit("Araç stokta: %s · %s" % [vehicle_label(listing), UITheme.money(price)])
	changed.emit()
	return true

func vehicle_label(vehicle: Dictionary) -> String:
	var model := Balance.car_data(String(vehicle.get("model", "")))
	var name := String(model.get("name", vehicle.get("model", "Araç")))
	return "%s (%d)" % [name, int(vehicle.get("year", 0))]

func repair_cost(index: int) -> int:
	if index < 0 or index >= inventory.size():
		return 0
	return repair_cost_of(inventory[index])

func repair(index: int) -> bool:
	if index < 0 or index >= inventory.size():
		return false
	var item: Dictionary = inventory[index]
	var cost := repair_cost_of(item)
	if cost <= 0:
		Events.toast.emit("Aracın onarım gerektiren arızası yok.")
		return false
	if not GameState.spend(cost, "arac", "Araç bakımı"):
		Events.toast.emit(Loc.t("toast_no_money"))
		return false
	item["faults"] = []
	item["condition"] = _condition_after_repair(item)
	item["expenses"] = int(item.get("expenses", 0)) + cost
	changed.emit()
	Events.toast.emit("Araç bakımı yapıldı (%s)." % UITheme.money(cost))
	return true

func _condition_after_repair(item: Dictionary) -> float:
	return clampf(float(item.get("condition", 70.0)) + 12.0, 0.0, 100.0)

func suggested_price(index: int) -> int:
	if index < 0 or index >= inventory.size():
		return 0
	return fair_value_of(inventory[index])

func set_ask(index: int, price: int) -> void:
	if index < 0 or index >= inventory.size():
		return
	var next_price := maxi(0, price)
	if int(inventory[index].get("ask", 0)) == next_price:
		return
	inventory[index]["ask"] = next_price
	inventory[index].erase("buyer_offer")
	changed.emit()

func buyer_chance(index: int) -> float:
	if index < 0 or index >= inventory.size():
		return 0.0
	var item: Dictionary = inventory[index]
	var ask := int(item.get("ask", 0))
	if ask <= 0:
		return 0.0
	return _buyer_chance_at(item, ask)

func _buyer_chance_at(item: Dictionary, ask: int) -> float:
	var fair := maxf(1.0, float(fair_value_of(item)))
	var ratio := float(ask) / fair
	return clampf(1.05 - (ratio - 1.0) * 2.4, 0.03, 0.97)

func _is_starter_deal(item: Dictionary, ask: int) -> bool:
	return Enterprise.active() and item.has("budget_factor") and ask <= fair_value_of(item)

## The public listing pays at most the asking price. The customer can offer less.
func listing_outlook(item: Dictionary, ask: int) -> Dictionary:
	if ask <= 0:
		return {}
	var entry_deal := _is_starter_deal(item, ask)
	var fair := fair_value_of(item)
	var cost := int(item.get("expenses", 0))
	var low := maxi(1, mini(ask, roundi(fair * (0.92 if entry_deal else 0.78))))
	var high := maxi(1, mini(ask, roundi(fair * (1.02 if entry_deal else 1.06))))
	return {
		"chance": 1.0 if entry_deal else minf(0.9, _buyer_chance_at(item, ask) * (0.45 + sales_staff * 0.08)),
		"low": low, "high": high, "net_low": low - cost, "net_high": high - cost,
	}


func profit_of(index: int) -> int:
	if index < 0 or index >= inventory.size():
		return 0
	var item: Dictionary = inventory[index]
	return int(item.get("ask", 0)) - int(item.get("expenses", 0))

func try_sell(index: int) -> bool:
	if index < 0 or index >= inventory.size():
		return false
	var item: Dictionary = inventory[index]
	var ask := int(item.get("ask", 0))
	if ask <= 0:
		Events.toast.emit("Önce satış fiyatı belirle.")
		return false
	if _rng.randf() > buyer_chance(index):
		Events.toast.emit("Bu fiyata alıcı çıkmadı. Fiyatı düşür veya yarın tekrar dene.")
		changed.emit()
		return false
	return _complete_sale(index)

func current_request() -> Dictionary:
	return REQUESTS[(customer_id - 1) % REQUESTS.size()]

func upcoming_request() -> Dictionary:
	return REQUESTS[customer_id % REQUESTS.size()]

func preparation_outlook(item: Dictionary, request: Dictionary) -> Dictionary:
	if not _matches_request(item, request):
		return {}
	var projected := item.duplicate()
	var prep := 0
	if request.clean and not projected.get("detailed", false):
		prep += DETAIL_COST
		projected.detailed = true
	if request.repair and not (projected.get("faults", []) as Array).is_empty():
		prep += repair_cost_of(projected)
		projected.faults = []
		projected.condition = _condition_after_repair(projected)
	var quote := _request_quote(projected, request)
	return {"prep": prep, "quote": quote, "net": quote - int(item.get("expenses", 0)) - prep}


func advance_customer_time(seconds: float) -> bool:
	if not Enterprise.active() or seconds <= 0.0:
		return false
	customer_remaining -= seconds
	if customer_remaining > 0.0:
		return false
	_next_customer()
	_auto_sell_pass()
	return true

func call_next_customer(expected_customer: int) -> bool:
	if not Enterprise.active() or expected_customer != customer_id:
		return false
	if not GameState.spend(CUSTOMER_EXPRESS_COST, "arac", "Hızlı müşteri çağırma"):
		return false
	_next_customer()
	return true

func _next_customer() -> void:
	customer_id += 1
	customer_remaining = CUSTOMER_INTERVAL
	customer_served = false

func matches_request(item: Dictionary) -> bool:
	return _matches_request(item, current_request())

func _matches_request(item: Dictionary, request: Dictionary) -> bool:
	var segment: String = request.segment
	return segment.is_empty() or Balance.car_data(item.model).segment == segment

func delivery_price(item: Dictionary) -> int:
	var request := current_request()
	if not Enterprise.active() or customer_served or not matches_request(item):
		return 0
	if request.clean and not item.get("detailed", false):
		return 0
	if request.repair and not item.faults.is_empty():
		return 0
	return _request_quote(item, request)

func _request_quote(item: Dictionary, request: Dictionary) -> int:
	return roundi(fair_value_of(item) * (1.0 + request.bonus / 100.0))

func deliver(id: int, expected_customer: int, quoted: int) -> bool:
	if expected_customer != customer_id or quoted <= 0:
		return false
	for index in range(inventory.size()):
		var item: Dictionary = inventory[index]
		if item.id == id and delivery_price(item) == quoted:
			customer_served = true
			customer_remaining = CUSTOMER_INTERVAL
			item.ask = quoted
			return _complete_sale(index, current_request().client)
	return false

func _complete_sale(index: int, client := "İlan") -> bool:
	var item: Dictionary = inventory[index]
	var ask := int(item.get("ask", 0))
	var profit := ask - int(item.get("expenses", 0))
	GameState.earn(ask, true, "arac", "Araç satışı")
	inventory.remove_at(index)
	deals += 1
	realized_profit += profit
	recent_sales.push_front({"day": Clock.day, "car": vehicle_label(item), "client": client,
		"price": ask, "cost": int(item.expenses), "profit": profit})
	if recent_sales.size() > 5:
		recent_sales.pop_back()
	Events.vehicle_sold.emit(String(item.get("model", "")))
	Events.toast.emit("Araç satıldı: %s · %s%s" % [
		vehicle_label(item), "+" if profit >= 0 else "", UITheme.money(profit),
	])
	changed.emit()
	return true

func _auto_sell_pass() -> void:
	var index := inventory.size() - 1
	while index >= 0:
		var item: Dictionary = inventory[index]
		if not Enterprise.active():
			item.days_held = int(item.get("days_held", 0)) + 1
		var ask := int(item.get("ask", 0))
		if ask > 0:
			var outlook := listing_outlook(item, ask)
			var chance := float(outlook.chance)
			if Enterprise.active():
				if int(item.get("buyer_offer", 0)) <= 0 and (chance >= 1.0 or _rng.randf() < chance):
					var entry_deal := _is_starter_deal(item, ask)
					var offer := roundi(fair_value_of(item) * (_rng.randf_range(0.92, 1.02) if entry_deal else _rng.randf_range(0.78, 1.06)))
					item.buyer_offer = maxi(1, mini(ask, offer))
			elif _rng.randf() < chance:
				_complete_sale(index)
		index -= 1

## --- Kayıt ---

func to_dict() -> Dictionary:
	return {
		"unlocked": unlocked,
		"slots": slots,
		"listings": listings.duplicate(true),
		"inventory": inventory.duplicate(true),
		"deals": deals,
		"sales_staff": sales_staff,
		"realized_profit": realized_profit,
		"customer_id": customer_id,
		"customer_remaining": customer_remaining,
		"customer_served": customer_served,
		"recent_sales": recent_sales.duplicate(true),
		"next_id": _next_id,
		"last_market_day": _last_market_day,
	}

func from_dict(data: Dictionary) -> void:
	unlocked = bool(data.get("unlocked", false)) or GameState.unlocked_businesses.has("oto_galeri")
	slots = maxi(Balance.GALLERY_BASE_SLOTS, int(data.get("slots", Balance.GALLERY_BASE_SLOTS)))
	listings.clear()
	for entry in data.get("listings", []):
		if entry is Dictionary and Balance.car_data(String(entry.get("model", ""))) != {}:
			listings.append((entry as Dictionary).duplicate(true))
	inventory.clear()
	for entry in data.get("inventory", []):
		if entry is Dictionary and Balance.car_data(String(entry.get("model", ""))) != {}:
			inventory.append((entry as Dictionary).duplicate(true))
	sales_staff = clampi(int(data.get("sales_staff", 0)), 0, 3)
	deals = int(data.get("deals", 0))
	realized_profit = int(data.get("realized_profit", 0))
	customer_id = maxi(1, int(data.get("customer_id", Clock.day)))
	customer_remaining = clampf(float(data.get("customer_remaining", CUSTOMER_INTERVAL)), 0.0, CUSTOMER_INTERVAL)
	customer_served = bool(data.get("customer_served", int(data.get("delivered_day", 0)) == Clock.day))
	recent_sales.clear()
	for sale in data.get("recent_sales", []):
		if sale is Dictionary and sale.has_all(["day", "car", "client", "price", "cost", "profit"]) and recent_sales.size() < 5:
			recent_sales.append(sale.duplicate())
	_next_id = int(data.get("next_id", 1))
	_last_market_day = int(data.get("last_market_day", 0))
	changed.emit()

func hire_salesperson() -> bool:
	if not is_unlocked() or sales_staff >= 3 or not GameState.spend(3500, "arac", "Galeri işe alımı"):
		return false
	sales_staff += 1
	return true

func detail(index: int) -> bool:
	if index < 0 or index >= inventory.size():
		return false
	var item: Dictionary = inventory[index]
	if bool(item.get("detailed", false)) or not GameState.spend(DETAIL_COST, "arac", "Araç temizliği"):
		return false
	item.detailed = true
	item.expenses = int(item.expenses) + DETAIL_COST
	return true

func accept_buyer(index: int) -> bool:
	if index < 0 or index >= inventory.size():
		return false
	var item: Dictionary = inventory[index]
	var amount := int(item.get("buyer_offer", 0))
	if amount <= 0:
		return false
	item.ask = amount
	return _complete_sale(index)

func counter_buyer(index: int, amount: int) -> bool:
	if index < 0 or index >= inventory.size():
		return false
	var item: Dictionary = inventory[index]
	var prior := int(item.get("buyer_offer", 0))
	if prior <= 0 or amount <= prior:
		return false
	if amount <= roundi(prior * 1.08) and amount <= fair_value_of(item):
		item.buyer_offer = amount
		return accept_buyer(index)
	item.erase("buyer_offer")
	Events.toast.emit("Alıcı karşı teklifi reddetti.")
	return false
