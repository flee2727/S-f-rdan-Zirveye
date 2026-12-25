class_name PlacementController
extends Node3D
## Hayalet ekipmanı oyuncunun önünde gezdirir, geçerliliği denetler ve yerleştirir.

var active := false
var type: String = ""
var rot_y := 0.0
var ghost: Equipment = null
var valid := true
var last_reason := ""
var player: Node3D = null
var manager: EquipmentManager = null
var distance := 2.3

func start(p_type: String) -> void:
	_clear_ghost()
	type = p_type
	rot_y = 0.0
	active = true
	ghost = Equipment.new()
	ghost.setup(type)
	ghost.set_ghost(true)
	add_child(ghost)
	_refresh()

func _process(_delta: float) -> void:
	if active:
		_refresh()

func _refresh() -> void:
	if ghost == null or player == null or manager == null:
		return
	var forward := player.global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.001:
		forward = Vector3.FORWARD
	forward = forward.normalized()
	var raw := player.global_position + forward * distance
	var pos := PlacementValidator.snap_position(raw)
	pos.y = 0.0
	ghost.position = pos
	ghost.rotation_degrees.y = rot_y
	var result := PlacementValidator.validate(pos, Balance.equipment_size(type), rot_y, manager.footprint_rects())
	valid = bool(result["valid"])
	last_reason = String(result["reason"])
	ghost.set_ghost_valid(valid)

func rotate_ghost() -> void:
	rot_y = fmod(rot_y + 90.0, 360.0)
	_refresh()

func confirm() -> bool:
	if not active or ghost == null:
		return false
	if not valid:
		Events.toast.emit(PlacementValidator.reason_text(last_reason))
		return false
	var placed_pos := ghost.position
	manager.place(type, placed_pos, rot_y)
	Events.toast.emit(Loc.tf("placement_confirm", {"name": Balance.equipment_data(type).get("name", type)}))
	_clear_ghost()
	active = false
	Events.placement_ended.emit(true)
	return true

func cancel() -> void:
	if not active:
		return
	if manager != null:
		manager.refund_pending()
	Events.toast.emit(Loc.t("placement_cancelled"))
	_clear_ghost()
	active = false
	Events.placement_ended.emit(false)

func _clear_ghost() -> void:
	if ghost != null:
		ghost.queue_free()
		ghost = null
