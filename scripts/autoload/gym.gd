extends Node
## Salon (Aşama 8): yönetim modunda ekipmanlar dünya düğümü değil, veri olarak tutulur.
## Diorama bu veriyi çizer; kurulum, onarım, söküm ve satış buradan yönetilir.

signal changed()

var installed: Array = []
var slots_extra := 0

func reset() -> void:
	installed.clear()
	slots_extra = 0
	starter_set()
	changed.emit()

func slots() -> int:
	return Balance.GYM_BASE_SLOTS + slots_extra

func used_slots() -> int:
	return installed.size()

func free_slots() -> int:
	return maxi(0, slots() - used_slots())

func add_slot(count: int = 1) -> void:
	slots_extra += count
	changed.emit()

func install(type: String) -> bool:
	if not Balance.is_valid_equipment(type):
		return false
	if free_slots() <= 0:
		Events.toast.emit("Salonda boş yer yok. Yeni alan açmalısın.")
		return false
	if not Market.take_stock(type):
		return false
	installed.append({"type": type, "condition": Balance.CONDITION_MAX})
	Events.equipment_placed.emit(type, null)
	Events.toast.emit("Kuruldu: %s" % Balance.equipment_data(type).get("name", type))
	changed.emit()
	return true

func uninstall(at: int) -> bool:
	if at < 0 or at >= installed.size():
		return false
	var type := String(installed[at]["type"])
	installed.remove_at(at)
	Market.stock.append(type)
	changed.emit()
	return true

func repair(at: int) -> bool:
	if at < 0 or at >= installed.size():
		return false
	var item: Dictionary = installed[at]
	var condition := float(item["condition"])
	if condition >= Balance.CONDITION_MAX:
		return false
	var missing := Balance.CONDITION_MAX - condition
	var cost := maxi(Balance.REPAIR_MIN_COST, int(round(missing * Balance.REPAIR_COST_PER_POINT)))
	if not GameState.spend(cost):
		Events.toast.emit(Loc.t("toast_no_money"))
		return false
	item["condition"] = Balance.CONDITION_MAX
	Events.equipment_repaired.emit(String(item["type"]))
	Events.toast.emit("Onarıldı: %s (-%d ₺)" % [Balance.equipment_data(item["type"]).get("name", ""), cost])
	changed.emit()
	return true

func repair_cost(at: int) -> int:
	if at < 0 or at >= installed.size():
		return 0
	var missing := Balance.CONDITION_MAX - float(installed[at]["condition"])
	if missing <= 0.0:
		return 0
	return maxi(Balance.REPAIR_MIN_COST, int(round(missing * Balance.REPAIR_COST_PER_POINT)))

func sell(at: int) -> bool:
	if at < 0 or at >= installed.size():
		return false
	var item: Dictionary = installed[at]
	var type := String(item["type"])
	var value := Market.sell_value(type, float(item["condition"]))
	installed.remove_at(at)
	GameState.earn(value)
	Events.equipment_sold.emit(type)
	Events.toast.emit("Satıldı: %s (+%d ₺)" % [Balance.equipment_data(type).get("name", type), value])
	changed.emit()
	return true

func count_of(type: String) -> int:
	var total := 0
	for item in installed:
		if String(item["type"]) == type:
			total += 1
	return total

func average_condition() -> float:
	if installed.is_empty():
		return 0.0
	var total := 0.0
	for item in installed:
		total += float(item["condition"])
	return total / float(installed.size())

## 0..1 arası donanım kalitesi: adet, çeşitlilik ve bakım durumu.
func quality_score() -> float:
	if installed.is_empty():
		return 0.0
	var variety := {}
	var capacity := 0
	for item in installed:
		variety[String(item["type"])] = true
		capacity += int(Balance.equipment_data(item["type"]).get("capacity", 1))
	var condition := average_condition() / Balance.CONDITION_MAX
	var variety_score := clampf(float(variety.size()) / 5.0, 0.0, 1.0)
	var capacity_score := clampf(float(capacity) / 10.0, 0.0, 1.0)
	return clampf(condition * 0.5 + variety_score * 0.3 + capacity_score * 0.2, 0.0, 1.0)

func capacity_total() -> int:
	var total := 0
	for item in installed:
		total += int(Balance.equipment_data(item["type"]).get("capacity", 1))
	return total

func daily_wear() -> void:
	var mult := float(Staff.wear_multiplier())
	for item in installed:
		var wear := 2.2 * mult
		item["condition"] = maxf(0.0, float(item["condition"]) - wear)
	changed.emit()

func broken_count() -> int:
	var total := 0
	for item in installed:
		if float(item["condition"]) <= Balance.BROKEN_CONDITION:
			total += 1
	return total

func starter_set() -> void:
	if not installed.is_empty():
		return
	installed = [
		{"type": "bench", "condition": 92.0},
		{"type": "dumbbell_rack", "condition": 88.0},
	]
	changed.emit()

func to_dict() -> Dictionary:
	return {"installed": installed.duplicate(true), "slots_extra": slots_extra}

func from_dict(data: Dictionary) -> void:
	installed.clear()
	slots_extra = 0
	for item in data.get("installed", []):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var type := String(item.get("type", ""))
		if not Balance.is_valid_equipment(type):
			continue
		installed.append({
			"type": type,
			"condition": clampf(float(item.get("condition", Balance.CONDITION_MAX)), 0.0, Balance.CONDITION_MAX),
		})
	slots_extra = int(data.get("slots_extra", 0))
	changed.emit()
