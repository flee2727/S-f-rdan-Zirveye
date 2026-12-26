extends Node
## Simülasyon (Aşama 8): yönetim modunun zaman motoru. Günü hızlandırır, gün sonunda
## aidat/gider/piyasa/bakım hesaplarını yürütür ve günlük mali defteri tutar.

signal day_settled(summary: Dictionary)
signal speed_changed(value: float)

var active := false
var drive_clock := true
var speed := 1.0
var paused := false
var ledger: Array = []
var _day_money := 0
var _last_summary: Dictionary = {}
var _lines_from_day := 1

func _ready() -> void:
	Events.day_changed.connect(_on_day_changed)
	_day_money = GameState.money

## Yönetim modu: Sim zamanı kendisi ilerletir (hız düğmeleri).
func start() -> void:
	active = true
	paused = false
	drive_clock = true
	_day_money = GameState.money
	Clock.running = false

## Dünya modu: saat normal akar (Clock), Sim yalnızca gün sonunda hesaplaşır.
func start_passive() -> void:
	active = true
	paused = false
	drive_clock = false
	_day_money = GameState.money
	Clock.running = true

func stop() -> void:
	active = false
	drive_clock = true
	Clock.running = true

func set_speed(value: float) -> void:
	speed = clampf(value, 0.0, 8.0)
	paused = speed <= 0.0
	speed_changed.emit(speed)

func toggle_pause() -> void:
	paused = not paused
	speed_changed.emit(0.0 if paused else speed)

func _process(delta: float) -> void:
	if not active or not drive_clock or paused or speed <= 0.0:
		return
	var factor := Balance.DAY_LENGTH / Balance.SIM_DAY_SECONDS
	Clock.advance(delta * speed * factor)

func day_progress() -> float:
	return clampf(Clock.day_time, 0.0, 1.0)

func time_label() -> String:
	return Clock.time_string()

func last_summary() -> Dictionary:
	return _last_summary

func end_day() -> void:
	if not active:
		return
	var remaining := (1.0 - Clock.day_time) * Balance.DAY_LENGTH
	Clock.advance(maxf(remaining, 0.01))

func _on_day_changed(day: int) -> void:
	if not active:
		return
	Market.update_prices()
	Gym.daily_wear()
	Gym.daily_dirty(Members.active_count())

	var member_result: Dictionary = Members.settle(day)

	var rent: int = Members.daily_rent()
	if rent > 0:
		if Enterprise.active():
			Enterprise._charge(rent, "salon", "Salon kirası")
		else:
			GameState.spend(rent, "salon", "Salon kirası")

	var prospects: int = Members.prospects.size() if Enterprise.active() else Members.generate_prospects()

	var net: int = GameState.money - _day_money
	var lines: Array = _day_lines()
	var known := 0
	for line in lines:
		known += int(line["amount"])
	var other: int = net - known
	if other != 0:
		lines.append({"label": "Diğer hareketler", "amount": other})

	var entry := {
		"day": day,
		"net": net,
		"lines": lines,
		"members": Members.active_count(),
		"prospects": prospects,
		"renewals": int(member_result.get("renewals", 0)),
		"churned": int(member_result.get("churned", 0)),
		"satisfaction": float(member_result.get("satisfaction", 0.0)),
	}
	ledger.append(entry)
	while ledger.size() > 60:
		ledger.pop_front()
	_last_summary = entry
	_day_money = GameState.money
	_lines_from_day = day
	day_settled.emit(entry)
	Events.management_day.emit(day, entry)
	if day % 5 == 0 and not Enterprise.active():
		SaveManager.save_game(false)

## Günün para hareketlerini işlem geçmişinden etiketlerine göre toplar.
func _day_lines() -> Array:
	var grouped: Dictionary = {}
	var order: Array = []
	for entry in Ledger.entries:
		if int(entry.get("day", 0)) < _lines_from_day:
			continue
		var key := String(entry.get("label", ""))
		if key.is_empty():
			key = Ledger.category_label(String(entry.get("category", "genel")))
		if not grouped.has(key):
			grouped[key] = 0
			order.append(key)
		grouped[key] = int(grouped[key]) + int(entry.get("amount", 0))
	var out: Array = []
	for key in order:
		if int(grouped[key]) != 0:
			out.append({"label": String(key), "amount": int(grouped[key])})
	return out

func total_net(days: int = 30) -> int:
	var total := 0
	var start := maxi(0, ledger.size() - days)
	for i in range(start, ledger.size()):
		total += int(ledger[i].get("net", 0))
	return total

func last_net() -> int:
	if ledger.is_empty():
		return 0
	return int(ledger[ledger.size() - 1].get("net", 0))

func reset() -> void:
	_lines_from_day = Clock.day
	ledger = []
	speed = 1.0
	paused = false
	_last_summary = {}
	_day_money = GameState.money

func to_dict() -> Dictionary:
	return {"ledger": ledger.duplicate(true), "speed": speed}

func from_dict(data: Dictionary) -> void:
	ledger = []
	for entry in data.get("ledger", []):
		if typeof(entry) == TYPE_DICTIONARY:
			ledger.append(entry)
	speed = float(data.get("speed", 1.0))
	_lines_from_day = int(data.get("lines_from_day", Clock.day))
