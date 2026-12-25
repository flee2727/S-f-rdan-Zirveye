class_name PlayerController
extends CharacterBody3D
## Oyuncu karakteri: joystick/klavye hareketi, kamera yönüne göre dönüş, çarpışma.
## Görsel model prosedüreldir (geçici varlık) ve yürüme animasyonu kodla üretilir.

var camera_yaw := 0.0
var input_vector := Vector2.ZERO
var can_move := true
var driving := false
var vehicle: Vehicle = null

var _model: HumanoidRig
var _step_timer := 0.0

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
	if _model != null:
		_model.set_walk(delta, speed)
	_step_timer -= delta
	if _step_timer <= 0.0:
		_step_timer = 0.34
		Sfx.play("step")

func _reset_pose(delta: float) -> void:
	if _model != null:
		_model.set_idle(delta)

func _build_model() -> void:
	var rig := HumanoidRig.new()
	rig.name = "Rig"
	_model = rig
	add_child(rig)
	rig.build({
		"skin": MeshFactory.material(Color(0.86, 0.69, 0.56), 0.85),
		"shirt": MeshFactory.material(Color(0.15, 0.42, 0.75), 0.75),
		"pants": MeshFactory.material(Color(0.15, 0.16, 0.2), 0.9),
		"shoe": MeshFactory.material(Color(0.95, 0.95, 0.95), 0.6),
		"accent": MeshFactory.material(Color(0.95, 0.34, 0.25), 0.7),
	})
	rig.set_idle(0.0)
