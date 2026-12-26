extends Node
## Görev zinciri yöneticisi. Olayları dinler, ilerlemeyi kaydeder, ödülleri verir.

var current_index: int = 0
var completed: Array = []
var progress: Dictionary = {}
var chain_id: String = "classic"

func _ready() -> void:
	Events.enter_gym.connect(_on_enter_gym)
	Events.customer_served.connect(_on_customer_served)
	Events.equipment_placed.connect(_on_equipment_placed)
	Events.equipment_repaired.connect(_on_equipment_repaired)
	Events.staff_hired.connect(_on_staff_hired)
	Events.business_unlocked.connect(_on_business_unlocked)
	Events.member_signed.connect(_on_member_signed)
	Events.management_day.connect(_on_management_day)
	Events.gym_named.connect(func(_name: String) -> void: _handle("gym_named"))
	Events.gym_opened.connect(func(is_open: bool) -> void:
		if is_open:
			_handle("gym_opened"))
	Events.vehicle_purchased.connect(func(_type: String) -> void: _handle("vehicle_purchased"))
	Events.vehicle_sold.connect(func(_type: String) -> void: _handle("vehicle_sold"))
	Events.land_bought.connect(func(_id: String) -> void: _handle("land_bought"))
	Events.contract_completed.connect(func(_id: String) -> void: _handle("contract_completed"))
	Events.apartment_sold.connect(func(_id: String) -> void: _handle("apartment_sold"))
	Events.money_changed.connect(func(_money: int, _delta: int) -> void: _check_money())

func chain() -> Array:
	return Balance.quest_chain(chain_id)

func chain_size() -> int:
	return chain().size()

func set_chain(id: String) -> void:
	if id == chain_id:
		return
	chain_id = id
	current_index = 0
	completed = []
	progress = {}

func reset() -> void:
	current_index = 0
	completed = []
	progress = {}

func current() -> Dictionary:
	var list := chain()
	if current_index < 0 or current_index >= list.size():
		return {}
	return list[current_index]

func is_all_done() -> bool:
	return current_index >= chain().size()

func progress_of(id: String) -> int:
	return int(progress.get(id, 0))

func _on_enter_gym() -> void:
	_handle("enter_gym")

func _on_customer_served(_income: int) -> void:
	_handle("customer_served")

func _on_equipment_placed(_type: String, _equipment: Node) -> void:
	_handle("equipment_placed")

func _on_equipment_repaired(_type: String) -> void:
	_handle("equipment_repaired")

func _on_staff_hired(_id: String) -> void:
	_handle("staff_hired")

func _on_business_unlocked(id: String) -> void:
	_handle("business_unlocked", id)

func _on_member_signed(_name: String) -> void:
	_handle("member_signed")

func _on_management_day(_day: int, _summary: Dictionary) -> void:
	_handle("management_day")

func _handle(event_name: String, extra: String = "") -> void:
	for quest in chain():
		if String(quest.get("event", "")) != event_name:
			continue
		var wanted := String(quest.get("business", ""))
		if not wanted.is_empty() and wanted != extra:
			continue
		var id := String(quest["id"])
		if completed.has(id):
			continue
		var value := progress_of(id) + 1
		progress[id] = value
		var target := int(quest.get("target", 1))
		Events.quest_progressed.emit(id, value, target)
		if value >= target:
			_complete(quest)

## Kasa hedefli görevler: hedefe ulaşınca (tek sefer) tamamlanır.
func _check_money() -> void:
	for quest in chain():
		if String(quest.get("event", "")) != "money":
			continue
		var id := String(quest["id"])
		if completed.has(id):
			continue
		var target := int(quest.get("target", 1))
		if GameState.money < target:
			continue
		progress[id] = target
		Events.quest_progressed.emit(id, target, target)
		_complete(quest)

func _complete(quest: Dictionary) -> void:
	var id: String = quest["id"]
	if completed.has(id):
		return
	completed.append(id)
	var reward := int(quest.get("reward", 0))
	GameState.earn(reward, false, "gorev", "Görev ödülü")
	_advance()
	Events.quest_completed.emit(id, reward)
	Events.toast.emit(Loc.tf("quest_completed_toast", {"title": quest.get("title", ""), "reward": reward}))
	var next_quest := current()
	if not next_quest.is_empty():
		Events.toast.emit(Loc.tf("quest_new", {"title": next_quest.get("title", "")}))

func _advance() -> void:
	var list := chain()
	while current_index < list.size() and completed.has(String(list[current_index]["id"])):
		current_index += 1

func to_dict() -> Dictionary:
	return {
		"index": current_index,
		"completed": completed.duplicate(),
		"progress": progress.duplicate(true),
		"chain": chain_id,
	}

func from_dict(data: Dictionary) -> void:
	chain_id = String(data.get("chain", "classic"))
	current_index = clampi(int(data.get("index", 0)), 0, chain_size())
	completed = []
	for id in data.get("completed", []):
		completed.append(String(id))
	progress = {}
	var loaded: Dictionary = data.get("progress", {})
	for key in loaded.keys():
		progress[String(key)] = int(loaded[key])
