extends Node
## Piyasa (Aşama 8): ekipman alım-satımı. Fiyatlar günlük dalgalanır, oyuncu
## düşükken alıp yüksekken satarak ticaret yapabilir. Alınan ekipman depoya gelir.

signal changed()

var index: Dictionary = {}
var history: Dictionary = {}
var stock: Array = []

var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 90210
	ensure_types()

func reset() -> void:
	index.clear()
	history.clear()
	stock.clear()
	ensure_types()
	changed.emit()

func ensure_types() -> void:
	for type in Balance.EQUIPMENT.keys():
		var key := String(type)
		if not index.has(key):
			index[key] = 1.0
		if not history.has(key):
			history[key] = [1.0]

func index_of(type: String) -> float:
	return float(index.get(type, 1.0))

func price_of(type: String) -> int:
	return int(round(float(Balance.equipment_price(type)) * index_of(type)))

func sell_value(type: String, condition: float = 100.0) -> int:
	var condition_factor := clampf(condition / 100.0, 0.25, 1.0)
	return int(round(float(Balance.equipment_price(type)) * index_of(type)
		* Balance.MARKET_SELL_RATIO * condition_factor))

func trend_of(type: String) -> float:
	var values: Array = history.get(type, [])
	if values.size() < 2:
		return 0.0
	return float(values[values.size() - 1]) - float(values[values.size() - 2])

func update_prices() -> void:
	for type in Balance.EQUIPMENT.keys():
		var key := String(type)
		var current := index_of(key)
		var drift := _rng.randf_range(-Balance.MARKET_VOLATILITY, Balance.MARKET_VOLATILITY)
		var pull := (1.0 - current) * 0.18
		var next := clampf(current + drift + pull, Balance.MARKET_MIN, Balance.MARKET_MAX)
		index[key] = next
		var values: Array = history.get(key, [])
		values.append(next)
		while values.size() > Balance.MARKET_HISTORY:
			values.pop_front()
		history[key] = values
	changed.emit()

func buy(type: String) -> bool:
	if not Balance.is_valid_equipment(type):
		return false
	var cost := price_of(type)
	if not GameState.spend(cost, "salon", "Ekipman alımı"):
		Events.toast.emit(Loc.t("toast_no_money"))
		return false
	stock.append(type)
	Events.toast.emit("Depoya alındı: %s (%d ₺)" % [Balance.equipment_data(type).get("name", type), cost])
	changed.emit()
	return true

func take_stock(type: String) -> bool:
	var at := stock.find(type)
	if at < 0:
		return false
	stock.remove_at(at)
	changed.emit()
	return true

func stock_count(type: String) -> int:
	var total := 0
	for item in stock:
		if String(item) == type:
			total += 1
	return total

func sell_from_stock(at: int) -> bool:
	if at < 0 or at >= stock.size():
		return false
	var type := String(stock[at])
	var value := sell_value(type, 100.0)
	stock.remove_at(at)
	GameState.earn(value, true, "salon", "Ekipman satışı")
	Events.toast.emit("Satıldı: %s (+%d ₺)" % [Balance.equipment_data(type).get("name", type), value])
	changed.emit()
	return true

func portfolio_value() -> int:
	var total := 0
	for item in stock:
		total += sell_value(String(item), 100.0)
	return total

func to_dict() -> Dictionary:
	return {
		"index": index.duplicate(true),
		"history": history.duplicate(true),
		"stock": stock.duplicate(),
	}

func from_dict(data: Dictionary) -> void:
	reset()
	var loaded_index: Dictionary = data.get("index", {})
	for type in loaded_index.keys():
		if Balance.EQUIPMENT.has(String(type)):
			index[String(type)] = float(loaded_index[type])
	var loaded_history: Dictionary = data.get("history", {})
	for type in loaded_history.keys():
		if not history.has(String(type)):
			continue
		var values: Array = []
		for value in loaded_history[type]:
			values.append(float(value))
		history[String(type)] = values
	for item in data.get("stock", []):
		if Balance.is_valid_equipment(String(item)):
			stock.append(String(item))
	changed.emit()
