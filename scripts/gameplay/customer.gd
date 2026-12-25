class_name Customer
extends Node3D
## Salon müşterisi. Basit durum makinesi: gelir, ekipman seçer, çalışır, öder, ayrılır.
## Görsel model prosedüreldir (geçici varlık) ve yürüme/antrenman animasyonu kodla üretilir.

signal finished(customer: Customer)

enum State { WALK_IN, WAITING, WALK_TO_EQUIPMENT, WORKOUT, LEAVING, DONE }

var state: int = State.WALK_IN
var route: Array = []
var route_index := 0
var speed := Balance.CUSTOMER_SPEED
var equipment: Equipment = null
var manager: EquipmentManager = null
var auto_tick := true
var patience := Balance.CUSTOMER_PATIENCE
var work_left := 0.0
var work_total := 0.0
var served := false
var paid_amount := 0

var _walk_phase := 0.0
var _model: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D

func _ready() -> void:
	_build_model()

func setup(p_manager: EquipmentManager) -> void:
	manager = p_manager

func start_route(p_route: Array) -> void:
	route = p_route
	route_index = 0
	state = State.WALK_IN

func _physics_process(delta: float) -> void:
	if auto_tick:
		tick(delta)

func tick(delta: float) -> void:
	match state:
		State.WALK_IN:
			if _advance_route(delta):
				_arrive_lobby()
		State.WAITING:
			patience -= delta
			if not _try_start_workout() and patience <= 0.0:
				Events.toast.emit(Loc.t("toast_salon_full"))
				_leave()
		State.WALK_TO_EQUIPMENT:
			if _advance_route(delta):
				_begin_workout()
		State.WORKOUT:
			work_left -= delta
			_animate_workout(delta)
			if work_left <= 0.0:
				_finish_workout()
		State.LEAVING:
			if _advance_route(delta):
				_finish()

func _advance_route(delta: float) -> bool:
	if route_index >= route.size():
		return true
	var target: Vector3 = route[route_index]
	var to := target - global_position
	to.y = 0.0
	var dist := to.length()
	if dist < 0.18:
		route_index += 1
		return route_index >= route.size()
	var dir := to / dist
	global_position += dir * speed * delta
	global_position.y = 0.0
	_face(dir, delta)
	_animate_walk(delta)
	return false

func _arrive_lobby() -> void:
	state = State.WAITING
	patience = Balance.CUSTOMER_PATIENCE
	if not _try_start_workout():
		pass

func _try_start_workout() -> bool:
	if manager == null:
		return false
	if equipment != null:
		return true
	var candidate := manager.available_equipment()
	if candidate == null:
		return false
	if not candidate.begin_use(self):
		return false
	equipment = candidate
	route = [equipment.use_spot()]
	route_index = 0
	state = State.WALK_TO_EQUIPMENT
	return true

func _begin_workout() -> void:
	state = State.WORKOUT
	work_total = equipment.use_time() * randf_range(0.9, 1.15)
	work_left = work_total
	var to := equipment.global_position - global_position
	to.y = 0.0
	if to.length() > 0.01:
		_face(to.normalized(), 1.0)

func _finish_workout() -> void:
	if equipment != null:
		paid_amount = equipment.income_now()
		GameState.register_customer_served(paid_amount)
		GameState.add_reputation(equipment.reputation_gain() + Staff.reputation_bonus())
		equipment.apply_wear()
		_show_payment(paid_amount)
		equipment.end_use(self)
		equipment = null
		served = true
	_leave()

func _leave() -> void:
	if equipment != null:
		equipment.end_use(self)
		equipment = null
	state = State.LEAVING
	route = WorldLayout.customer_route_out(global_position)
	route_index = 0

func _finish() -> void:
	state = State.DONE
	finished.emit(self)
	queue_free()

func _face(dir: Vector3, delta: float) -> void:
	var target_yaw := atan2(dir.x, dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 8.0, 0.0, 1.0))

# ---------------------------------------------------------------- animasyon

func _animate_walk(delta: float) -> void:
	_walk_phase += delta * 9.0
	var swing := sin(_walk_phase) * 0.5
	if _leg_l != null:
		_leg_l.rotation.x = swing
		_leg_r.rotation.x = -swing
	if _arm_l != null:
		_arm_l.rotation.x = -swing * 0.7
		_arm_r.rotation.x = swing * 0.7
	if _model != null:
		_model.position.y = absf(sin(_walk_phase)) * 0.03

func _animate_workout(delta: float) -> void:
	_walk_phase += delta * 5.0
	var pump := sin(_walk_phase) * 0.45
	if _arm_l != null:
		_arm_l.rotation.x = -1.0 + pump
		_arm_r.rotation.x = -1.0 - pump
	if _leg_l != null:
		_leg_l.rotation.x = 0.0
		_leg_r.rotation.x = 0.0
	if _model != null:
		_model.position.y = absf(sin(_walk_phase * 0.7)) * 0.04

func _show_payment(amount: int) -> void:
	if amount <= 0:
		return
	var label := MeshFactory.label3d(self, "+₺%d" % amount, Vector3(0.0, 2.05, 0.0), 64, Color(0.35, 1.0, 0.45), true)
	label.no_depth_test = true
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", 2.9, 1.2)
	tween.tween_property(label, "modulate:a", 0.0, 1.2)
	tween.chain().tween_callback(label.queue_free)

# ---------------------------------------------------------------- model

func _build_model() -> void:
	_model = Node3D.new()
	add_child(_model)
	var skin := MeshFactory.material(Color(0.85, 0.68, 0.55).lerp(Color(0.55, 0.4, 0.3), randf()), 0.9)
	var shirt := MeshFactory.material(Color(randf_range(0.15, 0.9), randf_range(0.15, 0.9), randf_range(0.2, 0.9)), 0.85)
	var pants := MeshFactory.material(Color(0.16, 0.18, 0.24).lerp(Color(0.3, 0.28, 0.25), randf()), 0.9)
	var shoe := MeshFactory.material(Color(0.09, 0.09, 0.11), 0.8)
	MeshFactory.box(_model, Vector3(0.42, 0.55, 0.24), Vector3(0.0, 1.15, 0.0), shirt)
	MeshFactory.box(_model, Vector3(0.32, 0.22, 0.24), Vector3(0.0, 0.86, 0.0), pants)
	MeshFactory.sphere(_model, 0.155, Vector3(0.0, 1.55, 0.0), skin, 10)
	MeshFactory.cylinder(_model, 0.07, 0.12, Vector3(0.0, 1.43, 0.0), skin, 8)
	_arm_l = _limb(_model, Vector3(0.11, 0.5, 0.12), Vector3(-0.28, 1.35, 0.0), Vector3(0.0, -0.25, 0.0), shirt)
	_arm_r = _limb(_model, Vector3(0.11, 0.5, 0.12), Vector3(0.28, 1.35, 0.0), Vector3(0.0, -0.25, 0.0), shirt)
	_leg_l = _limb(_model, Vector3(0.15, 0.72, 0.17), Vector3(-0.11, 0.82, 0.0), Vector3(0.0, -0.36, 0.0), pants)
	_leg_r = _limb(_model, Vector3(0.15, 0.72, 0.17), Vector3(0.11, 0.82, 0.0), Vector3(0.0, -0.36, 0.0), pants)
	MeshFactory.box(_model, Vector3(0.17, 0.08, 0.28), Vector3(-0.11, 0.08, 0.04), shoe)
	MeshFactory.box(_model, Vector3(0.17, 0.08, 0.28), Vector3(0.11, 0.08, 0.04), shoe)

func _limb(parent: Node3D, size: Vector3, pivot: Vector3, offset: Vector3, mat: Material) -> Node3D:
	var node := Node3D.new()
	node.position = pivot
	parent.add_child(node)
	MeshFactory.box(node, size, offset, mat)
	return node
