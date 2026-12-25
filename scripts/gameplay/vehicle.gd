class_name Vehicle
extends CharacterBody3D
## Sürülebilir araç (Aşama 3). Arcade fizik: gaz/fren, hızla orantılı direksiyon.
## Model prosedüreldir (geçici varlık). Oyuncu binince kamera bu aracı izler.

var type: String = ""
var data: Dictionary = {}
var driver: Node = null

var _wheels: Array[Node3D] = []
var _body: Node3D = null

func setup(p_type: String) -> void:
	type = p_type
	data = Balance.vehicle_data(type)
	_build_model()
	_build_collision()

func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	floor_snap_length = 0.4

func vehicle_name() -> String:
	return String(data.get("name", type))

func is_occupied() -> bool:
	return driver != null

func max_speed() -> float:
	return float(data.get("max_speed", 12.0))

func speed_kmh() -> float:
	return velocity.length() * 3.6

func enter(player: Node) -> void:
	if driver != null:
		return
	driver = player
	player.enter_vehicle(self)
	Events.vehicle_entered.emit(self)

func leave() -> void:
	if driver == null:
		return
	var player := driver
	driver = null
	velocity = Vector3.ZERO
	player.exit_vehicle(self)
	Events.vehicle_exited.emit(self)

func _physics_process(delta: float) -> void:
	var throttle := 0.0
	var steer := 0.0
	if driver != null:
		var input: Vector2 = driver.input_vector
		if input.length() < 0.08:
			input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		throttle = clampf(-input.y, -1.0, 1.0)
		steer = clampf(input.x, -1.0, 1.0)

	var forward := -global_transform.basis.z
	var speed := velocity.dot(forward)
	var accel := float(data.get("accel", 6.0))
	var reverse_max := float(data.get("reverse_speed", 4.0))
	if throttle > 0.05:
		speed = move_toward(speed, max_speed() * throttle, accel * delta)
	elif throttle < -0.05:
		speed = move_toward(speed, -reverse_max * absf(throttle), accel * 0.8 * delta)
	else:
		speed = move_toward(speed, 0.0, accel * 0.55 * delta)

	if absf(speed) > 0.15 and absf(steer) > 0.05:
		var grip := clampf(absf(speed) / 6.0, 0.15, 1.0)
		rotation.y -= steer * float(data.get("turn_rate", 1.6)) * delta * grip * signf(speed)

	forward = -global_transform.basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= 22.0 * delta
	move_and_slide()

	var spin := speed * delta * 2.2
	for wheel in _wheels:
		wheel.rotation.x -= spin

func to_dict() -> Dictionary:
	return {
		"type": type,
		"pos": [global_position.x, global_position.y, global_position.z],
		"rot": rotation.y,
	}

func from_dict(d: Dictionary) -> void:
	var p: Array = d.get("pos", [0.0, 0.0, 0.0])
	position = Vector3(float(p[0]), float(p[1]), float(p[2]))
	rotation.y = float(d.get("rot", 0.0))

# ---------------------------------------------------------------- görsel model

func _build_collision() -> void:
	var size: Vector3 = data.get("size", Vector3(1.8, 1.3, 4.0))
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3(0.0, size.y * 0.5, 0.0)
	add_child(shape)

func _build_model() -> void:
	_body = Node3D.new()
	add_child(_body)
	var size: Vector3 = data.get("size", Vector3(1.8, 1.3, 4.0))
	var paint := MeshFactory.material(data.get("color", Color(0.8, 0.3, 0.25)), 0.35, 0.35)
	var glass := MeshFactory.material(Color(0.12, 0.16, 0.2), 0.15, 0.6)
	var dark := MeshFactory.material(Color(0.09, 0.09, 0.1), 0.8)
	var metal := MeshFactory.material(Color(0.72, 0.74, 0.78), 0.3, 0.8)
	var light := MeshFactory.emissive(Color(1.0, 0.95, 0.8), 1.2)

	var body_h := size.y * 0.55
	MeshFactory.box(_body, Vector3(size.x, body_h, size.z), Vector3(0.0, body_h * 0.5 + 0.32, 0.0), paint)
	var cabin_h := size.y * 0.42
	MeshFactory.box(_body, Vector3(size.x * 0.86, cabin_h, size.z * 0.48),
		Vector3(0.0, body_h + cabin_h * 0.5 + 0.3, -size.z * 0.04), paint)
	MeshFactory.box(_body, Vector3(size.x * 0.8, cabin_h * 0.8, 0.06),
		Vector3(0.0, body_h + cabin_h * 0.55 + 0.3, size.z * 0.2), glass)
	MeshFactory.box(_body, Vector3(size.x * 0.8, cabin_h * 0.8, 0.06),
		Vector3(0.0, body_h + cabin_h * 0.55 + 0.3, -size.z * 0.28), glass)
	MeshFactory.box(_body, Vector3(0.06, cabin_h * 0.8, size.z * 0.44),
		Vector3(-size.x * 0.43, body_h + cabin_h * 0.55 + 0.3, -size.z * 0.04), glass)
	MeshFactory.box(_body, Vector3(0.06, cabin_h * 0.8, size.z * 0.44),
		Vector3(size.x * 0.43, body_h + cabin_h * 0.55 + 0.3, -size.z * 0.04), glass)
	MeshFactory.box(_body, Vector3(size.x * 0.9, 0.08, 0.1),
		Vector3(0.0, body_h * 0.55 + 0.32, size.z * 0.5), metal)
	for side in [-1.0, 1.0]:
		MeshFactory.box(_body, Vector3(0.28, 0.14, 0.06),
			Vector3(side * size.x * 0.3, body_h * 0.72 + 0.32, size.z * 0.5), light)
		MeshFactory.box(_body, Vector3(0.24, 0.12, 0.06),
			Vector3(side * size.x * 0.3, body_h * 0.72 + 0.32, -size.z * 0.5), dark)

	var wheel_r := 0.34
	var wheel_w := 0.22
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var pivot := Node3D.new()
			pivot.position = Vector3(x * size.x * 0.5, wheel_r, z * size.z * 0.32)
			_body.add_child(pivot)
			var wheel := MeshFactory.cylinder(pivot, wheel_r, wheel_w, Vector3.ZERO, dark, 12)
			wheel.rotation_degrees.z = 90.0
			_wheels.append(pivot)
