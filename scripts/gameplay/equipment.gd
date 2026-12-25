class_name Equipment
extends Node3D
## Satın alınabilir ve yerleştirilebilir ekipman. Görsel model prosedüreldir.
## Müşteri kapasitesi, kullanım noktası ve çarpışma kutusu burada yönetilir.

var type: String = ""
var data: Dictionary = {}
var users: Array = []
var is_ghost: bool = false
var gym_index := -1
var orphaned := false
var _condition := Balance.CONDITION_MAX

## Bakım durumu Gym verisinden okunur/yazılır (tek doğruluk kaynağı).
var condition: float:
	get:
		if gym_index >= 0 and gym_index < Gym.installed.size():
			return float(Gym.installed[gym_index].get("condition", Balance.CONDITION_MAX))
		return _condition
	set(value):
		_condition = clampf(value, 0.0, Balance.CONDITION_MAX)
		if gym_index >= 0 and gym_index < Gym.installed.size():
			Gym.installed[gym_index]["condition"] = _condition

var _mesh_instances: Array[MeshInstance3D] = []
var _collision: StaticBody3D
var _status: Label3D
var _status_timer := 0.0

func _ready() -> void:
	add_to_group("equipment")

func setup(p_type: String) -> void:
	type = p_type
	data = Balance.equipment_data(type)
	_build_visual()
	_status = MeshFactory.label3d(self, "", Vector3(0.0, 2.05, 0.0), 26, Color(1.0, 0.8, 0.35), true)
	_status.visible = false

func _process(delta: float) -> void:
	if is_ghost or _status == null:
		return
	_status_timer += delta
	if _status_timer < 0.5:
		return
	_status_timer = 0.0
	_refresh_status()

## Düşük bakım durumu dünyada görünür olsun diye ekipman üstünde uyarı etiketi.
func _refresh_status() -> void:
	var pct := condition_percent()
	if pct >= 60:
		_status.visible = false
		return
	_status.visible = true
	if is_broken():
		_status.text = "ARIZALI"
		_status.modulate = Color(1.0, 0.35, 0.3)
	else:
		_status.text = "Bakım %%%d" % pct
		_status.modulate = Color(1.0, 0.78, 0.3)

func equipment_name() -> String:
	return String(data.get("name", type))

func size() -> Vector2:
	return data.get("size", Vector2(1.0, 1.0))

func capacity() -> int:
	return int(data.get("capacity", 1))

func income() -> int:
	return int(data.get("income", 0))

## Bakım durumu ve personel etkileri hesaba katılmış gerçek gelir.
func income_now() -> int:
	if is_broken():
		return 0
	var mult := 1.0
	if condition < Balance.LOW_CONDITION:
		mult *= Balance.LOW_CONDITION_INCOME_MULT
	mult *= 1.0 + Staff.income_bonus()
	mult *= 1.0 + Construction.income_multiplier()
	return int(round(float(income()) * mult))

func apply_wear() -> void:
	condition = maxf(0.0, condition - Balance.WEAR_PER_USE * Staff.wear_multiplier())

func is_broken() -> bool:
	return condition <= Balance.BROKEN_CONDITION

func condition_percent() -> int:
	return int(round(condition / Balance.CONDITION_MAX * 100.0))

func repair_cost() -> int:
	var missing := Balance.CONDITION_MAX - condition
	if missing <= 0.5:
		return 0
	return maxi(Balance.REPAIR_MIN_COST, int(ceil(missing * Balance.REPAIR_COST_PER_POINT)))

func repair() -> bool:
	var cost := repair_cost()
	if cost <= 0:
		return false
	if not GameState.spend(cost):
		Events.toast.emit(Loc.t("toast_no_money"))
		return false
	condition = Balance.CONDITION_MAX
	Events.equipment_repaired.emit(type)
	Events.toast.emit(Loc.tf("toast_repaired", {"name": equipment_name(), "cost": cost}))
	return true

func use_time() -> float:
	return float(data.get("use_time", 5.0))

func reputation_gain() -> float:
	return float(data.get("reputation", 0.0))

func is_available() -> bool:
	return not is_broken() and users.size() < capacity()

func user_count() -> int:
	return users.size()

## Müşterinin duracağı dünya konumu.
func use_spot() -> Vector3:
	var local := Vector3(0.0, 0.0, 0.9)
	match type:
		"treadmill":
			local = Vector3(0.0, 0.0, 0.35)
		"bike":
			local = Vector3(0.0, 0.0, 0.2)
		"smith":
			local = Vector3(0.0, 0.0, 1.0)
	return global_transform * local

func begin_use(customer: Node) -> bool:
	if not is_available():
		return false
	users.append(customer)
	return true

func end_use(customer: Node) -> void:
	users.erase(customer)
	if orphaned and users.is_empty():
		queue_free()

## x/z düzleminde dünya dikdörtgeni (90° katları için doğru).
func footprint() -> Rect2:
	var s := size()
	var rot := int(round(rotation_degrees.y)) % 360
	if rot == 90 or rot == 270:
		s = Vector2(s.y, s.x)
	return Rect2(global_position.x - s.x * 0.5, global_position.z - s.y * 0.5, s.x, s.y)

func set_ghost(valid: bool) -> void:
	is_ghost = true
	set_ghost_valid(valid)
	if _collision != null:
		_collision.queue_free()
		_collision = null

## Ghost modunda sadece malzemeyi günceller (her karede yeniden oluşturmaz).
func set_ghost_valid(valid: bool) -> void:
	var mat := MeshFactory.ghost_material(valid)
	for mi in _mesh_instances:
		mi.material_override = mat

func to_dict() -> Dictionary:
	return {
		"type": type,
		"pos": [global_position.x, global_position.y, global_position.z],
		"rot": rotation_degrees.y,
		"condition": condition,
	}

func from_dict(d: Dictionary) -> void:
	setup(String(d.get("type", "treadmill")))
	var p: Array = d.get("pos", [0.0, 0.0, 0.0])
	position = Vector3(float(p[0]), float(p[1]), float(p[2]))
	rotation_degrees.y = float(d.get("rot", 0.0))

# ---------------------------------------------------------------- görsel model

func _part(size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot
	mi.material_override = mat
	add_child(mi)
	_mesh_instances.append(mi)
	return mi

func _cyl(radius: float, height: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot
	mi.material_override = mat
	add_child(mi)
	_mesh_instances.append(mi)
	return mi

func _build_visual() -> void:
	var body := MeshFactory.material(data.get("color", Color(0.2, 0.2, 0.2)), 0.45, 0.35)
	var accent := MeshFactory.material(data.get("accent", Color(0.8, 0.3, 0.25)), 0.5, 0.2)
	var dark := MeshFactory.material(Color(0.07, 0.07, 0.08), 0.85)
	var metal := MeshFactory.material(Color(0.72, 0.74, 0.78), 0.3, 0.85)
	var screen := MeshFactory.emissive(Color(0.3, 0.65, 0.9), 1.0)
	match type:
		"treadmill":
			_part(Vector3(0.95, 0.14, 2.0), Vector3(0, 0.07, 0), body)
			_part(Vector3(0.8, 0.06, 1.5), Vector3(0, 0.16, 0.12), dark)
			_part(Vector3(0.1, 0.1, 1.9), Vector3(-0.46, 0.2, 0), accent)
			_part(Vector3(0.1, 0.1, 1.9), Vector3(0.46, 0.2, 0), accent)
			_part(Vector3(0.12, 1.25, 0.12), Vector3(-0.4, 0.72, -0.92), metal)
			_part(Vector3(0.12, 1.25, 0.12), Vector3(0.4, 0.72, -0.92), metal)
			_part(Vector3(0.95, 0.12, 0.28), Vector3(0, 1.34, -0.9), body)
			_part(Vector3(0.7, 0.34, 0.05), Vector3(0, 1.5, -0.82), screen, Vector3(-20, 0, 0))
			_part(Vector3(0.9, 0.06, 0.06), Vector3(0, 1.02, -0.62), metal)
		"bench":
			_part(Vector3(0.5, 0.14, 1.75), Vector3(0, 0.56, 0), accent)
			_part(Vector3(0.12, 0.5, 0.12), Vector3(-0.2, 0.25, -0.65), metal)
			_part(Vector3(0.12, 0.5, 0.12), Vector3(0.2, 0.25, -0.65), metal)
			_part(Vector3(0.12, 0.9, 0.12), Vector3(-0.2, 0.45, 0.7), metal)
			_part(Vector3(0.12, 0.9, 0.12), Vector3(0.2, 0.45, 0.7), metal)
			_part(Vector3(0.3, 0.08, 0.3), Vector3(-0.2, 0.92, 0.7), dark)
			_part(Vector3(0.3, 0.08, 0.3), Vector3(0.2, 0.92, 0.7), dark)
			_cyl(0.035, 1.9, Vector3(0, 1.02, -0.35), metal, Vector3(0, 0, 90))
			for x in [-0.75, -0.62, 0.62, 0.75]:
				_cyl(0.16, 0.08, Vector3(x, 1.02, -0.35), dark, Vector3(0, 0, 90))
		"dumbbell_rack":
			_part(Vector3(1.2, 0.12, 0.66), Vector3(0, 0.95, 0), body)
			_part(Vector3(1.2, 0.1, 0.6), Vector3(0, 0.55, 0), body)
			_part(Vector3(0.1, 1.0, 0.62), Vector3(-0.55, 0.5, 0), metal)
			_part(Vector3(0.1, 1.0, 0.62), Vector3(0.55, 0.5, 0), metal)
			for i in range(4):
				var x := -0.42 + float(i) * 0.28
				_cyl(0.075, 0.34, Vector3(x, 1.05, 0), dark, Vector3(0, 0, 90))
				_cyl(0.075, 0.34, Vector3(x, 0.65, 0), accent, Vector3(0, 0, 90))
		"bike":
			_part(Vector3(0.2, 0.12, 1.2), Vector3(0, 0.55, 0), body)
			_part(Vector3(0.5, 0.12, 0.4), Vector3(0, 0.85, -0.42), dark)
			_part(Vector3(0.12, 0.7, 0.12), Vector3(0, 0.5, -0.5), metal)
			_part(Vector3(0.1, 0.7, 0.1), Vector3(0, 0.95, 0.4), metal)
			_part(Vector3(0.6, 0.06, 0.06), Vector3(0, 1.3, 0.42), metal)
			_cyl(0.36, 0.06, Vector3(0, 0.36, 0.5), dark, Vector3(0, 0, 90))
			_cyl(0.18, 0.05, Vector3(0, 0.36, -0.5), accent, Vector3(0, 0, 90))
			_part(Vector3(0.16, 0.06, 0.3), Vector3(0, 0.3, 0.0), body)
		"cable":
			_part(Vector3(1.2, 0.16, 1.2), Vector3(0, 0.08, 0), body)
			_part(Vector3(0.22, 2.1, 0.22), Vector3(-0.45, 1.1, -0.4), metal)
			_part(Vector3(0.22, 2.1, 0.22), Vector3(0.45, 1.1, -0.4), metal)
			_part(Vector3(1.2, 0.18, 0.3), Vector3(0, 2.2, -0.4), body)
			_part(Vector3(0.5, 1.1, 0.28), Vector3(0, 0.8, -0.42), dark)
			_part(Vector3(0.4, 0.12, 0.2), Vector3(0, 1.55, 0.15), accent)
			_part(Vector3(0.16, 0.3, 0.16), Vector3(-0.5, 1.4, -0.05), metal)
			_part(Vector3(0.16, 0.3, 0.16), Vector3(0.5, 1.4, -0.05), metal)
		"smith":
			_part(Vector3(1.7, 0.16, 2.1), Vector3(0, 0.08, 0), body)
			_part(Vector3(0.16, 2.2, 0.16), Vector3(-0.72, 1.15, -0.8), metal)
			_part(Vector3(0.16, 2.2, 0.16), Vector3(0.72, 1.15, -0.8), metal)
			_part(Vector3(1.7, 0.14, 0.16), Vector3(0, 2.2, -0.8), body)
			_cyl(0.035, 1.6, Vector3(0, 1.35, -0.55), metal, Vector3(0, 0, 90))
			for x in [-0.5, 0.5]:
				_cyl(0.18, 0.1, Vector3(x, 1.35, -0.55), dark, Vector3(0, 0, 90))
			_part(Vector3(0.5, 0.14, 1.6), Vector3(0, 0.62, 0.15), accent)
			_part(Vector3(0.12, 0.5, 0.12), Vector3(-0.2, 0.3, -0.4), metal)
			_part(Vector3(0.12, 0.5, 0.12), Vector3(0.2, 0.3, -0.4), metal)
		_:
			_part(Vector3(1.0, 1.0, 1.0), Vector3(0, 0.5, 0), body)
	if not is_ghost:
		var s := size()
		_collision = MeshFactory.collision_only(self, Vector3(s.x, 1.4, s.y), Vector3(0.0, 0.7, 0.0))
