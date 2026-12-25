class_name PlayerController
extends CharacterBody3D
## Oyuncu karakteri: joystick/klavye hareketi, kamera yönüne göre dönüş, çarpışma.
## Görsel model prosedüreldir (geçici varlık) ve yürüme animasyonu kodla üretilir.

var camera_yaw := 0.0
var input_vector := Vector2.ZERO
var can_move := true
var driving := false
var vehicle: Vehicle = null

var _model: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _walk_phase := 0.0

func _ready() -> void:
	_setup_collision()
	_build_model()

func _setup_collision() -> void:
	collision_layer = 1
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.7
	shape.shape = capsule
	shape.position = Vector3(0.0, 0.85, 0.0)
	add_child(shape)
	floor_snap_length = 0.4

func _physics_process(delta: float) -> void:
	if driving:
		if vehicle != null:
			global_position = vehicle.global_position
		return
	var input := input_vector
	if input.length() < 0.08:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input.length() > 1.0:
		input = input.normalized()
	if not can_move:
		input = Vector2.ZERO
	var dir := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, camera_yaw)
	var speed := Balance.PLAYER_WALK_SPEED
	if Input.is_action_pressed("sprint"):
		speed = Balance.PLAYER_SPRINT_SPEED
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= 22.0 * delta
	move_and_slide()
	if dir.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), clampf(delta * 10.0, 0.0, 1.0))
		_animate_walk(delta, speed)
	else:
		_reset_pose(delta)

func is_moving() -> bool:
	return Vector2(velocity.x, velocity.z).length() > 0.2

func enter_vehicle(v: Vehicle) -> void:
	vehicle = v
	driving = true
	can_move = false
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	if _model != null:
		_model.visible = false
	global_position = v.global_position

func exit_vehicle(v: Vehicle) -> void:
	driving = false
	vehicle = null
	can_move = true
	collision_layer = 1
	collision_mask = 1
	if _model != null:
		_model.visible = true
	var side := v.global_transform.basis.x.normalized()
	global_position = v.global_position + side * 2.2 + Vector3(0.0, 0.1, 0.0)
	velocity = Vector3.ZERO

func _animate_walk(delta: float, speed: float) -> void:
	_walk_phase += delta * speed * 2.6
	var swing := sin(_walk_phase) * 0.55
	_leg_l.rotation.x = swing
	_leg_r.rotation.x = -swing
	_arm_l.rotation.x = -swing * 0.75
	_arm_r.rotation.x = swing * 0.75
	_model.position.y = absf(sin(_walk_phase)) * 0.035

func _reset_pose(delta: float) -> void:
	var factor := clampf(delta * 10.0, 0.0, 1.0)
	_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, factor)
	_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, factor)
	_arm_l.rotation.x = lerpf(_arm_l.rotation.x, 0.0, factor)
	_arm_r.rotation.x = lerpf(_arm_r.rotation.x, 0.0, factor)
	_model.position.y = lerpf(_model.position.y, 0.0, factor)

func _build_model() -> void:
	_model = Node3D.new()
	add_child(_model)
	var skin := MeshFactory.material(Color(0.86, 0.69, 0.56), 0.85)
	var shirt := MeshFactory.material(Color(0.15, 0.42, 0.75), 0.75)
	var accent := MeshFactory.material(Color(0.95, 0.34, 0.25), 0.7)
	var pants := MeshFactory.material(Color(0.15, 0.16, 0.2), 0.9)
	var shoe := MeshFactory.material(Color(0.95, 0.95, 0.95), 0.6)
	MeshFactory.box(_model, Vector3(0.46, 0.58, 0.26), Vector3(0.0, 1.2, 0.0), shirt)
	MeshFactory.box(_model, Vector3(0.34, 0.22, 0.25), Vector3(0.0, 0.88, 0.0), pants)
	MeshFactory.box(_model, Vector3(0.12, 0.34, 0.03), Vector3(0.0, 1.24, 0.14), accent)
	MeshFactory.sphere(_model, 0.165, Vector3(0.0, 1.62, 0.0), skin, 12)
	MeshFactory.box(_model, Vector3(0.3, 0.08, 0.3), Vector3(0.0, 1.75, 0.0), accent)
	MeshFactory.cylinder(_model, 0.075, 0.12, Vector3(0.0, 1.47, 0.0), skin, 8)
	_arm_l = _limb(Vector3(0.12, 0.52, 0.13), Vector3(-0.31, 1.4, 0.0), Vector3(0.0, -0.26, 0.0), shirt)
	_arm_r = _limb(Vector3(0.12, 0.52, 0.13), Vector3(0.31, 1.4, 0.0), Vector3(0.0, -0.26, 0.0), shirt)
	_leg_l = _limb(Vector3(0.16, 0.74, 0.18), Vector3(-0.12, 0.84, 0.0), Vector3(0.0, -0.37, 0.0), pants)
	_leg_r = _limb(Vector3(0.16, 0.74, 0.18), Vector3(0.12, 0.84, 0.0), Vector3(0.0, -0.37, 0.0), pants)
	MeshFactory.box(_model, Vector3(0.18, 0.09, 0.3), Vector3(-0.12, 0.06, 0.05), shoe)
	MeshFactory.box(_model, Vector3(0.18, 0.09, 0.3), Vector3(0.12, 0.06, 0.05), shoe)

func _limb(size: Vector3, pivot: Vector3, offset: Vector3, mat: Material) -> Node3D:
	var node := Node3D.new()
	node.position = pivot
	_model.add_child(node)
	MeshFactory.box(node, size, offset, mat)
	return node
