class_name CameraRig
extends Node3D
## Üçüncü şahıs kamera: sağ tarafta parmak sürükleme (dokunmatik) veya fare ile döner,
## duvara girmemek için ışın izleme ile mesafeyi kısaltır.

var target: Node3D
var camera: Camera3D
var yaw := 0.0
var pitch := -0.16
var distance := 4.6
var min_distance := 2.0
var max_distance := 7.0
var target_height := 1.5
var look_sensitivity := 0.0045

var _drag_index := -1
var _mouse_dragging := false
var _last_pos := Vector2.ZERO
var _input_enabled := true

func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.near = 0.05
	camera.far = 120.0
	camera.position = Vector3(0.0, 0.0, distance)
	camera.current = true
	add_child(camera)

func _process(delta: float) -> void:
	if target != null:
		var desired := target.global_position + Vector3(0.0, target_height, 0.0)
		global_position = global_position.lerp(desired, clampf(delta * 12.0, 0.0, 1.0))
	rotation = Vector3(pitch, yaw, 0.0)
	_resolve_collision()

func _resolve_collision() -> void:
	if camera == null or get_world_3d() == null:
		return
	var from := global_position
	var to := global_position + basis * Vector3(0.0, 0.0, distance)
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 1
	if target is CollisionObject3D:
		query.exclude = [target.get_rid()]
	var hit := space.intersect_ray(query)
	var resolved := distance
	if not hit.is_empty():
		resolved = clampf(from.distance_to(hit["position"]) - 0.25, min_distance, distance)
	camera.position = Vector3(0.0, 0.0, resolved)

func set_input_enabled(enabled: bool) -> void:
	_input_enabled = enabled
	if not enabled:
		_drag_index = -1
		_mouse_dragging = false

func set_target(node: Node3D, height: float = 1.5, dist: float = 4.6) -> void:
	target = node
	target_height = height
	max_distance = maxf(7.0, dist)
	distance = clampf(dist, min_distance, max_distance)

func _unhandled_input(event: InputEvent) -> void:
	if not _input_enabled:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _drag_index == -1 and _is_look_area(event.position):
				_drag_index = event.index
				_last_pos = event.position
		elif event.index == _drag_index:
			_drag_index = -1
	elif event is InputEventScreenDrag:
		if event.index == _drag_index:
			var rel: Vector2 = event.position - _last_pos
			_last_pos = event.position
			_apply_look(rel)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_mouse_dragging = event.pressed and _is_look_area(event.position)
			_last_pos = event.position
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			distance = clampf(distance - 0.4, min_distance, max_distance)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			distance = clampf(distance + 0.4, min_distance, max_distance)
	elif event is InputEventMouseMotion and _mouse_dragging:
		_apply_look(event.relative)

func _is_look_area(pos: Vector2) -> bool:
	var size := get_viewport().get_visible_rect().size
	return pos.x > size.x * 0.3

func _apply_look(rel: Vector2) -> void:
	yaw -= rel.x * look_sensitivity
	pitch = clampf(pitch - rel.y * look_sensitivity * 0.85, -0.85, 0.32)
