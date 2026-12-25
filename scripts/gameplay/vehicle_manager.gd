class_name VehicleManager
extends Node3D
## Araç sahipliği: satın alma, satma, park alanında doğurma ve kayıt/geri yükleme.

var vehicles: Array[Vehicle] = []

func count() -> int:
	return vehicles.size()

func purchase(type: String) -> bool:
	if not Balance.VEHICLES.has(type):
		return false
	if GameState.garage.size() >= Balance.VEHICLE_PARK_OFFSETS.size():
		Events.toast.emit(Loc.t("toast_no_parking"))
		return false
	var price := int(Balance.vehicle_data(type).get("price", 0))
	if not GameState.spend(price):
		Events.toast.emit(Loc.t("toast_no_money"))
		return false
	GameState.garage.append(type)
	_spawn(type, _free_park_spot())
	Events.vehicle_purchased.emit(type)
	Events.toast.emit(Loc.tf("toast_vehicle_bought", {"name": Balance.vehicle_data(type).get("name", type)}))
	return true

func sell(vehicle: Vehicle) -> bool:
	if vehicle == null:
		return false
	var index := GameState.garage.find(vehicle.type)
	if index == -1:
		return false
	GameState.garage.remove_at(index)
	var refund := Balance.vehicle_resale_value(vehicle.type)
	GameState.earn(refund, false)
	vehicles.erase(vehicle)
	if vehicle.driver != null:
		vehicle.leave()
	vehicle.queue_free()
	Events.vehicle_sold.emit(vehicle.type)
	Events.toast.emit(Loc.tf("toast_vehicle_sold", {
		"name": vehicle.vehicle_name(), "value": refund,
	}))
	return true

func owned_vehicle_of_type(type: String) -> Vehicle:
	for vehicle in vehicles:
		if vehicle.type == type:
			return vehicle
	return null

func nearest_vehicle(pos: Vector3, max_distance: float) -> Vehicle:
	var best: Vehicle = null
	var best_distance := max_distance
	for vehicle in vehicles:
		var d := vehicle.global_position.distance_to(pos)
		if d < best_distance:
			best_distance = d
			best = vehicle
	return best

func clear() -> void:
	for vehicle in vehicles:
		vehicle.queue_free()
	vehicles.clear()

func restore(data: Array) -> void:
	clear()
	GameState.garage.clear()
	var index := 0
	for entry in data:
		var type := String(entry.get("type", ""))
		if not Balance.VEHICLES.has(type):
			continue
		var vehicle := _spawn(type, Balance.VEHICLE_PARK_OFFSETS[index % Balance.VEHICLE_PARK_OFFSETS.size()])
		vehicle.from_dict(entry)
		GameState.garage.append(type)
		index += 1

func snapshot() -> Array:
	var out: Array = []
	for vehicle in vehicles:
		out.append(vehicle.to_dict())
	return out

func spawn_owned() -> void:
	clear()
	var index := 0
	for id in GameState.garage:
		_spawn(String(id), Balance.VEHICLE_PARK_OFFSETS[index % Balance.VEHICLE_PARK_OFFSETS.size()])
		index += 1

func _free_park_spot() -> Vector3:
	var used := {}
	for vehicle in vehicles:
		used[vehicle.global_position.round()] = true
	for spot in Balance.VEHICLE_PARK_OFFSETS:
		if not used.has(spot.round()):
			return spot
	return Balance.VEHICLE_PARK_OFFSETS[0]

func _spawn(type: String, spot: Vector3) -> Vehicle:
	var vehicle := Vehicle.new()
	add_child(vehicle)
	vehicle.setup(type)
	vehicle.position = spot
	vehicle.rotation.y = PI
	vehicles.append(vehicle)
	return vehicle
