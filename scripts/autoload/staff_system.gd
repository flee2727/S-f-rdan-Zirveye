extends Node
## Personel sistemi (Aşama 2). İşe alma, günlük maaş, gelir/yıpranma/itibar etkileri.
## Aşama 3+ için genişlemeye açık: her personel türü Balance.STAFF içinde veri olarak tanımlıdır.

signal changed()

var hired: Array = []
var bonuses: Dictionary = {}

func _ready() -> void:
	Events.day_changed.connect(_on_day_changed)

func reset() -> void:
	hired = []
	bonuses.clear()
	changed.emit()

func is_hired(id: String) -> bool:
	return hired.has(id)

func hire(id: String) -> bool:
	if not Balance.STAFF.has(id) or is_hired(id):
		return false
	var data := Balance.staff_data(id)
	var cost := int(data.get("hire_cost", 0))
	if not GameState.spend(cost, "salon", "Personel işe alımı"):
		Events.toast.emit(Loc.t("toast_no_money"))
		return false
	hired.append(id)
	Events.staff_hired.emit(id)
	changed.emit()
	Events.toast.emit(Loc.tf("toast_staff_hired", {"name": data.get("name", id)}))
	return true

func size_of_role(id: String) -> int:
	return 1 if hired.has(id) else 0

func cleaner_count() -> int:
	return size_of_role("cleaner")

func income_bonus() -> float:
	var total := 0.0
	for id in hired:
		total += float(Balance.staff_data(String(id)).get("income_bonus", 0.0))
	return total

func wear_multiplier() -> float:
	var mult := 1.0
	for id in hired:
		mult *= float(Balance.staff_data(String(id)).get("wear_multiplier", 1.0))
	return mult

func reputation_bonus() -> float:
	var total := 0.0
	for id in hired:
		total += float(Balance.staff_data(String(id)).get("reputation_bonus", 0.0))
	return total

func wage_of(id: String) -> int:
	return int(Balance.staff_data(id).get("daily_wage", 0)) + int(bonuses.get(id, 0))

func set_bonus(id: String, value: int) -> bool:
	if not is_hired(id) or value < 0 or value > 500:
		return false
	bonuses[id] = value
	return true

func daily_wages() -> int:
	var total := 0
	for id in hired:
		total += wage_of(String(id))
	return int(round(float(total) * City.wage_mult()))

func auto_repair_per_day() -> float:
	var total := 0.0
	for id in hired:
		total += float(Balance.staff_data(String(id)).get("auto_repair", 0.0))
	return total

func _on_day_changed(_day: int) -> void:
	_pay_wages()
	_auto_repair()

func _pay_wages() -> void:
	var wages := daily_wages()
	if wages <= 0:
		return
	if GameState.spend(wages, "salon", "Personel maaşları"):
		Events.toast.emit(Loc.tf("toast_wages_paid", {"amount": wages}))
		return
	var leaving := hired.duplicate()
	hired.clear()
	changed.emit()
	for id in leaving:
		Events.staff_left.emit(String(id))
	Events.toast.emit(Loc.t("toast_wages_unpaid"))

func _auto_repair() -> void:
	var amount := auto_repair_per_day()
	if amount <= 0.0:
		return
	if Enterprise.active():
		for i in range(Gym.installed.size()):
			Gym.set_condition(i, Gym.condition_at(i) + amount)
		return
	var repaired := 0
	for node in get_tree().get_nodes_in_group("equipment"):
		if node is Equipment and not node.is_ghost and node.condition < Balance.CONDITION_MAX:
			node.condition = minf(Balance.CONDITION_MAX, node.condition + amount)
			repaired += 1
	if repaired > 0:
		Events.toast.emit(Loc.tf("toast_auto_repair", {"count": repaired}))

func to_dict() -> Dictionary:
	return {"hired": hired.duplicate(), "bonuses": bonuses.duplicate()}

func from_dict(data: Dictionary) -> void:
	hired = []
	bonuses = data.get("bonuses", {}).duplicate()
	for id in data.get("hired", []):
		var key := String(id)
		if Balance.STAFF.has(key):
			hired.append(key)
	changed.emit()

func dismiss(id: String) -> bool:
	if not hired.has(id):
		return false
	hired.erase(id)
	bonuses.erase(id)
	changed.emit()
	return true
