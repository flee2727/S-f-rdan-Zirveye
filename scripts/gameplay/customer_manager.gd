class_name CustomerManager
extends Node3D
## Müşteri üretimi ve takibi. Yoğunluk ekipman sayısı ve itibara göre artar.

var customers: Array[Customer] = []
var equipment_manager: EquipmentManager = null
var spawn_timer := 3.0
var spawn_enabled := true
var auto_tick := true

func _process(delta: float) -> void:
	if not auto_tick:
		return
	tick(delta)

func tick(delta: float) -> void:
	if not spawn_enabled or equipment_manager == null:
		return
	if not Clock.is_open():
		return
	spawn_timer -= delta
	if spawn_timer > 0.0:
		return
	var customer := try_spawn()
	spawn_timer = _interval() if customer != null else 1.5

func try_spawn() -> Customer:
	if equipment_manager == null:
		return null
	if customers.size() >= max_customers():
		return null
	if equipment_manager.available_equipment() == null:
		return null
	var customer := Customer.new()
	customer.setup(equipment_manager)
	add_child(customer)
	var spawn_x := randf_range(-4.5, 4.5)
	customer.start_route(WorldLayout.customer_route_in(spawn_x))
	customer.finished.connect(_on_customer_finished)
	customers.append(customer)
	Events.customer_spawned.emit(customer)
	return customer

func max_customers() -> int:
	if equipment_manager == null:
		return 3
	return mini(8, 3 + equipment_manager.count())

func _interval() -> float:
	if equipment_manager == null:
		return 9.0
	var base := 9.0 - float(equipment_manager.count()) * 0.8 - GameState.reputation * 0.03
	return clampf(base, 3.0, 12.0)

func _on_customer_finished(customer: Customer) -> void:
	customers.erase(customer)
	Events.customer_left.emit(customer)

func served_count() -> int:
	return int(GameState.stats.get("customers_served", 0))

func clear_all() -> void:
	for c in customers:
		c.queue_free()
	customers.clear()
