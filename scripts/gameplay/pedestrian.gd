class_name Pedestrian
extends Node3D
## Yaya (Aşama 4). Kaldırımda iki nokta arasında gider gelir.
## Hızlı bir araç yaklaşırsa çarpışma tepkisi verir: düşer, ceza uygulanır ve yeniden doğar.

signal hit(pedestrian: Pedestrian)

var speed := Balance.PEDESTRIAN_SPEED
var x_min := -80.0
var x_max := 80.0
var direction := 1.0
var is_hit := false
var hit_cooldown := 0.0

var _model: HumanoidRig
var _walk_phase := 0.0
var _fall_timer := 0.0

func setup(z: float, p_x_min: float, p_x_max: float) -> void:
	x_min = p_x_min
	x_max = p_x_max
	position = Vector3(randf_range(p_x_min, p_x_max), 0.0, z)
	direction = 1.0 if randf() > 0.5 else -1.0
	rotation.y = 0.0 if direction > 0.0 else PI
	_build_model()

func _physics_process(delta: float) -> void:
	if is_hit:
		_fall_timer -= delta
		if _model != null:
			_model.rotation.z = lerpf(_model.rotation.z, PI * 0.5, clampf(delta * 6.0, 0.0, 1.0))
		if _fall_timer <= 0.0:
			queue_free()
		return
	hit_cooldown = maxf(0.0, hit_cooldown - delta)
	global_position.x += direction * speed * delta
	if global_position.x > x_max:
		direction = -1.0
		rotation.y = PI
	elif global_position.x < x_min:
		direction = 1.0
		rotation.y = 0.0
	_animate_walk(delta)
	if hit_cooldown <= 0.0:
		_check_vehicles()

func _check_vehicles() -> void:
	var world := get_world_3d()
	if world == null:
		return
	for body in world.direct_space_state.intersect_shape(_hit_query(), 4):
		var collider: Object = body.get("collider")
		if collider is Vehicle:
			var vehicle: Vehicle = collider
			if vehicle.speed_kmh() >= Balance.PEDESTRIAN_HIT_SPEED * 3.6:
				_take_hit(vehicle)
				return

func _hit_query() -> PhysicsShapeQueryParameters3D:
	var params := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = Balance.PEDESTRIAN_HIT_RADIUS
	params.shape = sphere
	params.transform = Transform3D(Basis(), global_position + Vector3(0.0, 0.8, 0.0))
	params.collision_mask = 1
	return params

func _take_hit(vehicle: Vehicle) -> void:
	if is_hit:
		return
	is_hit = true
	hit_cooldown = 999.0
	_fall_timer = 1.6
	vehicle.apply_damage(Balance.VEHICLE_DAMAGE_PER_HIT * 0.5)
	hit.emit(self)

func _animate_walk(delta: float) -> void:
	if _model != null:
		_model.set_walk(delta, 3.2, 0.8)

func _build_model() -> void:
	var rig := HumanoidRig.new()
	rig.name = "Rig"
	_model = rig
	add_child(rig)
	rig.build({
		"skin": MeshFactory.material(Color(0.8, 0.63, 0.5).lerp(Color(0.55, 0.4, 0.3), randf()), 0.9),
		"shirt": MeshFactory.material(Color(randf_range(0.2, 0.85), randf_range(0.2, 0.85), randf_range(0.3, 0.85)), 0.85),
		"pants": MeshFactory.material(Color(0.18, 0.2, 0.26), 0.9),
	})
	rig.set_idle(0.0)
