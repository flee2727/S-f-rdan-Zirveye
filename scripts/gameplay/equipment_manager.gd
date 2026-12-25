class_name EquipmentManager
extends Node3D
## Ekipman görünümü (Aşama 9): gerçek veri `Gym` autoload'unda tutulur; bu düğüm
## o veriyi 3B sahneye yansıtır. Kurulum/satış/onarım Gym üzerinden yapılır.

var equipment_list: Array[Equipment] = []
var pending_price := 0
var _syncing := false

func _ready() -> void:
	Gym.changed.connect(_on_gym_changed)
	sync_from_gym()

func _on_gym_changed() -> void:
	sync_from_gym()

## Gym verisini sahneye eşle. Kullanımdaki düğümler korunur, yalnızca farklar yeniden kurulur.
func sync_from_gym() -> void:
	if _syncing:
		return
	_syncing = true
	var old := equipment_list.duplicate()
	var kept: Array[Equipment] = []
	for i in range(Gym.installed.size()):
		var type := String(Gym.installed[i]["type"])
		var node: Equipment = null
		for candidate in old:
			if is_instance_valid(candidate) and candidate.type == type and candidate.gym_index == i \
					and candidate.users.is_empty():
				node = candidate
				old.erase(candidate)
				break
		if node == null:
			node = Equipment.new()
			node.name = "Equipment_%s_%d" % [type, i]
			node.setup(type)
			add_child(node)
		node.gym_index = i
		node.position = Gym.item_position(i)
		node.rotation_degrees.y = Gym.item_rotation(i)
		kept.append(node)
	for leftover in old:
		if not is_instance_valid(leftover):
			continue
		if leftover.users.is_empty():
			leftover.queue_free()
		else:
			leftover.orphaned = true
	equipment_list = kept
	_syncing = false

## Mağaza: piyasadan al ve yerleştirme modunu başlat.
func purchase(type: String) -> bool:
	if not Balance.is_valid_equipment(type):
		return false
	if not GameState.pending_equipment.is_empty():
		Events.toast.emit(Loc.t("placement_hint"))
		return false
	pending_price = Market.price_of(type)
	if not Market.buy(type):
		return false
	GameState.register_equipment_bought()
	GameState.pending_equipment = type
	Events.equipment_purchased.emit(type)
	Events.toast.emit(Loc.tf("toast_equipment_bought", {"name": Balance.equipment_data(type).get("name", type)}))
	Events.placement_started.emit(type)
	return true

func refund_pending() -> void:
	if GameState.pending_equipment.is_empty():
		return
	var type := GameState.pending_equipment
	Market.stock.erase(type)
	Market.changed.emit()
	GameState.earn(pending_price, false)
	pending_price = 0
	GameState.pending_equipment = ""

## Yerleştirme onayı: veri Gym'e yazılır, görünüm sinyalle kendini eşler.
func place(type: String, pos: Vector3, rot_y_deg: float, silent: bool = false) -> Equipment:
	if not Gym.install(type, pos, rot_y_deg):
		return null
	GameState.pending_equipment = ""
	if not silent:
		GameState.register_equipment_placed()
	sync_from_gym()
	for node in equipment_list:
		if node.type == type and node.global_position.distance_to(pos) < 0.05:
			return node
	return equipment_list.back() if not equipment_list.is_empty() else null

func add_existing(equipment: Equipment) -> void:
	equipment_list.append(equipment)

func remove_equipment(equipment: Equipment) -> void:
	if equipment.gym_index >= 0:
		Gym.uninstall(equipment.gym_index)
	equipment_list.erase(equipment)
	equipment.queue_free()

func count() -> int:
	return equipment_list.size()

func available_equipment() -> Equipment:
	for e in equipment_list:
		if is_instance_valid(e) and e.is_available():
			return e
	return null

func active_user_count() -> int:
	var total := 0
	for e in equipment_list:
		if is_instance_valid(e):
			total += e.user_count()
	return total

func footprint_rects() -> Array:
	var rects: Array = []
	for i in range(Gym.installed.size()):
		rects.append(Gym.item_rect(i))
	return rects

func total_daily_capacity() -> int:
	return Gym.capacity_total()

func clear() -> void:
	for e in equipment_list:
		if is_instance_valid(e):
			e.queue_free()
	equipment_list.clear()

## Yeni oyun: veri tarafında başlangıç seti (görünüm sinyalle kurulur).
func setup_starter_equipment() -> void:
	Gym.starter_set()

func serialize() -> Array:
	return Gym.installed.duplicate(true)

func restore(data: Array) -> void:
	Gym.from_dict({"installed": data, "slots_extra": Gym.slots_extra})
	sync_from_gym()
