extends Node
## Görev zinciri yöneticisi. Olayları dinler, ilerlemeyi kaydeder, ödülleri verir.

var current_index: int = 0
var completed: Array = []
var progress: Dictionary = {}

func _ready() -> void:
	Events.enter_gym.connect(_on_enter_gym)
	Events.customer_served.connect(_on_customer_served)
	Events.equipment_placed.connect(_on_equipment_placed)
	Events.equipment_repaired.connect(_on_equipment_repaired)
	Events.staff_hired.connect(_on_staff_hired)
	Events.business_unlocked.connect(_on_business_unlocked)

func reset() -> void:
	current_index = 0
	completed = []
	progress = {}

func current() -> Dictionary:
	if current_index < 0 or current_index >= Balance.QUESTS.size():
		return {}
	return Balance.QUESTS[current_index]

func is_all_done() -> bool:
	return current_index >= Balance.QUESTS.size()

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

func _on_business_unlocked(_id: String) -> void:
	_handle("business_unlocked")

func _handle(event_name: String) -> void:
	var quest := current()
	if quest.is_empty():
		return
	if quest.get("event", "") != event_name:
		return
	var id: String = quest["id"]
	var value := progress_of(id) + 1
	progress[id] = value
	var target := int(quest.get("target", 1))
	Events.quest_progressed.emit(id, value, target)
	if value >= target:
		_complete(quest)

func _complete(quest: Dictionary) -> void:
	var id: String = quest["id"]
	if completed.has(id):
		return
	completed.append(id)
	var reward := int(quest.get("reward", 0))
	GameState.earn(reward, false)
	current_index += 1
	Events.quest_completed.emit(id, reward)
	Events.toast.emit(Loc.tf("quest_completed_toast", {"title": quest.get("title", ""), "reward": reward}))
	var next_quest := current()
	if not next_quest.is_empty():
		Events.toast.emit(Loc.tf("quest_new", {"title": next_quest.get("title", "")}))

func to_dict() -> Dictionary:
	return {
		"index": current_index,
		"completed": completed.duplicate(),
		"progress": progress.duplicate(true),
	}

func from_dict(data: Dictionary) -> void:
	current_index = clampi(int(data.get("index", 0)), 0, Balance.QUESTS.size())
	completed = []
	for id in data.get("completed", []):
		completed.append(String(id))
	progress = {}
	var loaded: Dictionary = data.get("progress", {})
	for key in loaded.keys():
		progress[String(key)] = int(loaded[key])
