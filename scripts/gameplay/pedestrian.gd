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

var _model: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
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
	_walk_phase += delta * 8.0
	var swing := sin(_walk_phase) * 0.45
	if _leg_l != null:
		_leg_l.rotation.x = swing
		_leg_r.rotation.x = -swing

func _build_model() -> void:
	_model = Node3D.new()
	add_child(_model)
	var skin := MeshFactory.material(Color(0.8, 0.63, 0.5).lerp(Color(0.55, 0.4, 0.3), randf()), 0.9)
	var shirt := MeshFactory.material(Color(randf_range(0.2, 0.85), randf_range(0.2, 0.85), randf_range(0.3, 0.85)), 0.85)
	var pants := MeshFactory.material(Color(0.18, 0.2, 0.26), 0.9)
	MeshFactory.box(_model, Vector3(0.4, 0.52, 0.22), Vector3(0.0, 1.1, 0.0), shirt)
	MeshFactory.sphere(_model, 0.15, Vector3(0.0, 1.48, 0.0), skin, 10)
	MeshFactory.box(_model, Vector3(0.3, 0.2, 0.22), Vector3(0.0, 0.84, 0.0), pants)
	_leg_l = _limb(Vector3(0.14, 0.7, 0.16), Vector3(-0.1, 0.8, 0.0), Vector3(0.0, -0.35, 0.0), pants)
	_leg_r = _limb(Vector3(0.14, 0.7, 0.16), Vector3(0.1, 0.8, 0.0), Vector3(0.0, -0.35, 0.0), pants)
	MeshFactory.box(_model, Vector3(0.12, 0.46, 0.12), Vector3(-0.26, 1.12, 0.0), shirt)
	MeshFactory.box(_model, Vector3(0.12, 0.46, 0.12), Vector3(0.26, 1.12, 0.0), shirt)

func _limb(size: Vector3, pivot: Vector3, offset: Vector3, mat: Material) -> Node3D:
	var node := Node3D.new()
	node.position = pivot
	_model.add_child(node)
	MeshFactory.box(node, size, offset, mat)
	return node
