class_name CustomerManager
extends Node3D
## Müşteri üretimi ve takibi (Aşama 1 + 4).
## Yoğunluk ekipman kapasitesi, inşaat yatırımları ve itibara göre artar.
## Kuyruk uzunluğu arttıkça üretim yavaşlar; sabırsız müşteri salonu kaybettirir.

var customers: Array[Customer] = []
var equipment_manager: EquipmentManager = null
var spawn_timer := 3.0
var spawn_enabled := true
var auto_tick := true
var _next_ticket := 0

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
	if not Clock.is_open():
		return null
	if customers.size() >= max_customers():
		return null
	if equipment_manager.available_equipment() == null:
		return null
	var customer := Customer.new()
	customer.setup(equipment_manager, self)
	add_child(customer)
	var spawn_x := randf_range(-4.5, 4.5)
	customer.start_route(WorldLayout.customer_route_in(spawn_x))
	customer.finished.connect(_on_customer_finished)
	customers.append(customer)
	Events.customer_spawned.emit(customer)
	return customer

## Kapasite: ekipman kapasitesi + inşaat bonusu + itibar etkisi.
func max_customers() -> int:
	if equipment_manager == null:
		return 3
	var equipment_capacity := 0
	for item in equipment_manager.equipment_list:
		if is_instance_valid(item) and not item.is_broken():
			equipment_capacity += item.capacity()
	var bonus := Construction.customer_capacity_bonus()
	var reputation_bonus := int(GameState.reputation / 25.0)
	return clampi(3 + equipment_capacity + bonus + reputation_bonus, 3, 12)

func _interval() -> float:
	if equipment_manager == null:
		return 9.0
	var base := 9.0 - float(equipment_manager.count()) * 0.8 - GameState.reputation * 0.03
	var queue_pressure := float(queue_length()) * 0.9
	return clampf(base + queue_pressure, 3.0, 14.0)

## Resepsiyon kuyruğunda bekleyen müşteri sayısı.
func queue_length() -> int:
	var count := 0
	for customer in customers:
		if is_instance_valid(customer) and customer.state == Customer.State.WAITING:
			count += 1
	return count

## Kuyruk sırası: geliş sırasına göre bekleyen müşteriler arasındaki yer.
func assign_queue_slot(customer: Customer) -> int:
	if customer.queue_ticket < 0:
		customer.queue_ticket = _next_ticket
		_next_ticket += 1
	var index := 0
	for other in customers:
		if other == customer or not is_instance_valid(other):
			continue
		if other.state == Customer.State.WAITING and other.queue_ticket < customer.queue_ticket:
			index += 1
	return index

## Oyuncuya en yakın boş ekipman (kuyruk adaleti ve daha kısa yürüyüş).
func available_equipment_nearest(pos: Vector3) -> Equipment:
	if equipment_manager == null:
		return null
	var best: Equipment = null
	var best_distance := INF
	for item in equipment_manager.equipment_list:
		if not is_instance_valid(item) or not item.is_available():
			continue
		var d := item.global_position.distance_to(pos)
		if d < best_distance:
			best_distance = d
			best = item
	return best

func _on_customer_finished(customer: Customer) -> void:
	customers.erase(customer)
	Events.customer_left.emit(customer)

func served_count() -> int:
	return int(GameState.stats.get("customers_served", 0))

func lost_count() -> int:
	return int(GameState.stats.get("customers_lost", 0))

func clear_all() -> void:
	for c in customers:
		c.queue_free()
	customers.clear()
