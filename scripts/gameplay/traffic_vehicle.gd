class_name TrafficVehicle
extends CharacterBody3D
## Cadde trafiğindeki NPC aracı (Aşama 4.5). Şerit boyunca sabit hızla gider,
## kırmızı ışıkta ve önünde araç varsa durur. Oyuncu aracıyla çarpışabilir.
## Model prosedüreldir (geçici varlık).

const LANE_OFFSET := 1.75

var direction := 1.0
var lane_z := 0.0
var speed := 9.0
var cruise_speed := 9.0
var color := Color(0.7, 0.72, 0.75)
var lights: Array = []
var flow: Node = null
var distance_driven := 0.0

var _body: Node3D
var _wheels: Array[Node3D] = []
var _brake_lights: Array[MeshInstance3D] = []

func setup(p_direction: float, p_lane_z: float, p_color: Color, p_speed: float) -> void:
	direction = signf(p_direction)
	lane_z = p_lane_z
	color = p_color
	speed = p_speed
	cruise_speed = p_speed
	_build_model()

func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING

## Önümüzdeki durma noktasına olan mesafe (şerit yönünde, negatifse geçilmiş).
func _ahead_distance(x: float) -> float:
	return (x - global_position.x) * direction

func _physics_process(delta: float) -> void:
	if flow == null:
		return
	var target_speed := cruise_speed
	var blocker: float = flow.blocker_distance(self)
	if blocker < 9.0:
		target_speed = minf(target_speed, cruise_speed * clampf((blocker - 3.2) / 5.8, 0.0, 1.0))
	if _red_light_ahead(4.6):
		target_speed = 0.0
	speed = move_toward(speed, target_speed, 9.0 * delta)
	_brake_lights_on(speed < cruise_speed * 0.55)

	var motion := speed * direction * delta
	global_position.x += motion
	distance_driven += absf(motion)
	var spin := speed * delta * 2.4
	for wheel in _wheels:
		wheel.rotation.x -= spin * direction
	flow.recycle_if_off_map(self)

func _red_light_ahead(reach: float) -> bool:
	for light in lights:
		if not is_instance_valid(light):
			continue
		var ahead := _ahead_distance(light.stop_x)
		if ahead > 0.0 and ahead < reach and light.is_red():
			return true
	return false

func _brake_lights_on(on: bool) -> void:
	var mat := MeshFactory.emissive(Color(1.0, 0.18, 0.12), 1.6) if on else MeshFactory.material(Color(0.35, 0.08, 0.07), 0.5)
	for lamp in _brake_lights:
		lamp.material_override = mat

func _build_model() -> void:
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	var paint := MeshFactory.material(color, 0.35, 0.35)
	MeshFactory.box(_body, Vector3(3.6, 0.62, 1.7), Vector3(0.0, 0.62, 0.0), paint)
	MeshFactory.box(_body, Vector3(1.9, 0.55, 1.55), Vector3(-0.15, 1.2, 0.0), paint)
	MeshFactory.box(_body, Vector3(1.75, 0.4, 1.5), Vector3(-0.15, 1.28, 0.0), MeshFactory.glass())
	MeshFactory.box(_body, Vector3(0.1, 0.22, 1.5), Vector3(1.82, 0.72, 0.0), MeshFactory.emissive(Color(0.95, 0.94, 0.82), 1.2))
	for side in [-1.0, 1.0]:
		for offset in [-1.2, 1.15]:
			var wheel := Node3D.new()
			wheel.position = Vector3(offset, 0.34, side * 0.82)
			_body.add_child(wheel)
			var tyre := MeshFactory.cylinder(wheel, 0.34, 0.26, Vector3.ZERO,
				MeshFactory.material(Color(0.09, 0.09, 0.1), 0.9))
			tyre.rotation_degrees.x = 90.0
			_wheels.append(wheel)
		var lamp := MeshFactory.box(_body, Vector3(0.12, 0.18, 0.3), Vector3(-1.78, 0.78, side * 0.55),
			MeshFactory.material(Color(0.35, 0.08, 0.07), 0.5))
		_brake_lights.append(lamp)
	_build_collision()

func _build_collision() -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.7, 1.5, 1.8)
	shape.shape = box
	shape.position = Vector3(0.0, 0.75, 0.0)
	add_child(shape)
