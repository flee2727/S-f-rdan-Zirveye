class_name StaffNPC
extends Node3D
## Personel görseli (Aşama 9): işe alınan antrenör/temizlikçi salonda gerçekten dolaşır.
## Davranış kodla üretilir; ekonomi etkileri Staff autoload'unda hesaplanır.

var staff_id := ""
var _model: HumanoidRig
var _label: Label3D
var _target := Vector3.ZERO
var _wait := 0.0
var _speed := 1.1
var _rng := RandomNumberGenerator.new()

func setup(id: String) -> void:
	staff_id = id
	_rng.randomize()
	_speed = 1.35 if id == "cleaner" else 1.0
	_build_model()
	_pick_target()

func _build_model() -> void:
	var rig := HumanoidRig.new()
	rig.name = "Rig"
	_model = rig
	add_child(rig)
	var shirt := Color(0.16, 0.52, 0.42) if staff_id == "cleaner" else Color(0.85, 0.42, 0.16)
	rig.build({
		"skin": MeshFactory.material(Color(0.82, 0.65, 0.52), 0.9),
		"shirt": MeshFactory.material(shirt, 0.8),
		"pants": MeshFactory.material(Color(0.16, 0.17, 0.2), 0.9),
		"shoe": MeshFactory.material(Color(0.1, 0.1, 0.12), 0.7),
		"accent": MeshFactory.material(shirt.lightened(0.25), 0.7),
	})
	rig.set_idle(0.0)
	var role := String(Balance.staff_data(staff_id).get("name", staff_id))
	_label = MeshFactory.label3d(self, role, Vector3(0.0, 2.15, 0.0), 48, Color(1.0, 0.92, 0.65), true)
	_label.no_depth_test = true

func _physics_process(delta: float) -> void:
	if _model == null:
		return
	if _wait > 0.0:
		_wait -= delta
		_model.set_idle(delta)
		return
	var to := _target - global_position
	to.y = 0.0
	var dist := to.length()
	if dist < 0.25:
		_pick_target()
		_wait = _rng.randf_range(0.8, 2.4)
		_model.set_idle(delta)
		return
	var dir := to / dist
	global_position += dir * _speed * delta
	global_position.y = 0.0
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), clampf(delta * 6.0, 0.0, 1.0))
	_model.set_walk(delta, _speed)

## Salon içinde boş bir nokta seç (ekipmanların üstüne yürümez).
func _pick_target() -> void:
	var bounds := Balance.GYM_BUILD_BOUNDS
	for _attempt in range(16):
		var x := _rng.randf_range(bounds.position.x + 0.6, bounds.position.x + bounds.size.x - 0.6)
		var z := _rng.randf_range(bounds.position.y + 0.6, minf(bounds.position.y + bounds.size.y - 0.6, 1.0))
		var spot := Vector3(x, 0.0, z)
		if spot.distance_to(Vector3(0.0, 0.0, 3.0)) < 1.6:
			continue
		if Gym.rect_free(Rect2(x - 0.3, z - 0.3, 0.6, 0.6), -1):
			_target = spot
			return
	_target = Vector3(0.0, 0.0, -3.4)
