class_name EquipmentManager
extends Node3D
## Ekipman envanteri: satın alma, yerleştirme, kayıt/geri yükleme.

var equipment_list: Array[Equipment] = []

func purchase(type: String) -> bool:
	if not Balance.is_valid_equipment(type):
		return false
	if not GameState.pending_equipment.is_empty():
		Events.toast.emit(Loc.t("placement_hint"))
		return false
	var price := Balance.equipment_price(type)
	if not GameState.spend(price):
		Events.toast.emit(Loc.t("toast_no_money"))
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
	var price := Balance.equipment_price(GameState.pending_equipment)
	GameState.earn(price, false)
	GameState.pending_equipment = ""

func place(type: String, pos: Vector3, rot_y_deg: float, silent: bool = false) -> Equipment:
	var equipment := Equipment.new()
	equipment.name = "Equipment_%s_%d" % [type, equipment_list.size()]
	equipment.setup(type)
	add_child(equipment)
	equipment.position = pos
	equipment.rotation_degrees.y = rot_y_deg
	equipment_list.append(equipment)
	GameState.pending_equipment = ""
	if not silent:
		GameState.register_equipment_placed()
		Events.equipment_placed.emit(type, equipment)
	return equipment

func add_existing(equipment: Equipment) -> void:
	equipment_list.append(equipment)

func remove_equipment(equipment: Equipment) -> void:
	equipment_list.erase(equipment)
	Events.equipment_sold.emit(equipment.type)
	equipment.queue_free()

func count() -> int:
	return equipment_list.size()

func available_equipment() -> Equipment:
	for e in equipment_list:
		if e.is_available():
			return e
	return null

func active_user_count() -> int:
	var total := 0
	for e in equipment_list:
		total += e.user_count()
	return total

func footprint_rects() -> Array:
	var rects: Array = []
	for e in equipment_list:
		rects.append(e.footprint())
	return rects

func total_daily_capacity() -> int:
	var total := 0
	for e in equipment_list:
		total += e.capacity()
	return total

func clear() -> void:
	for e in equipment_list:
		e.queue_free()
	equipment_list.clear()

## Yeni oyun: salonda tek bir başlangıç koşu bandı.
func setup_starter_equipment() -> void:
	if not equipment_list.is_empty():
		return
	place("treadmill", Vector3(2.6, 0.0, -1.6), 180.0, true)

func serialize() -> Array:
	var out: Array = []
	for e in equipment_list:
		out.append(e.to_dict())
	return out

func restore(data: Array) -> void:
	clear()
	for entry in data:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var type := String(entry.get("type", ""))
		if not Balance.is_valid_equipment(type):
			continue
		var p: Array = entry.get("pos", [0.0, 0.0, 0.0])
		var pos := Vector3(float(p[0]), float(p[1]), float(p[2]))
		var equipment := Equipment.new()
		equipment.setup(type)
		add_child(equipment)
		equipment.position = pos
		equipment.rotation_degrees.y = float(entry.get("rot", 0.0))
		equipment.condition = clampf(float(entry.get("condition", Balance.CONDITION_MAX)), 0.0, Balance.CONDITION_MAX)
		equipment_list.append(equipment)
	GameState.pending_equipment = ""
