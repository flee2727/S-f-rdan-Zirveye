class_name VehicleManager
extends Node3D
## Araç sahipliği: satın alma, satma, park alanında doğurma, yakıt/tamir ve kayıt.
## Aşama 4: garaj inşa edilince kapalı park noktaları ve servis imkânı açılır.

var vehicles: Array[Vehicle] = []

func count() -> int:
	return vehicles.size()

## Sokak park alanı her zaman açık; garaj inşa edilirse 6 kapalı yer eklenir.
func park_spots() -> Array:
	var spots: Array = []
	for spot in Balance.VEHICLE_PARK_OFFSETS:
		spots.append(spot)
	if Construction.garage_built():
		for spot in Balance.GARAGE_PARK_OFFSETS:
			spots.append(spot)
	return spots

func capacity() -> int:
	return park_spots().size()

func garage_spots() -> int:
	return Balance.GARAGE_PARK_OFFSETS.size() if Construction.garage_built() else 0

func purchase(type: String) -> bool:
	if not Balance.VEHICLES.has(type):
		return false
	if GameState.garage.size() >= capacity():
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

## Yakıtı eksik araçları doldurur (panel düğmesi).
func refuel_all() -> int:
	var serviced := 0
	for vehicle in vehicles:
		if vehicle.fuel < Balance.FUEL_MAX - 0.5 and vehicle.refuel():
			serviced += 1
	return serviced

## Hasarı olan araçları onarır (panel düğmesi).
func repair_all() -> int:
	var serviced := 0
	for vehicle in vehicles:
		if vehicle.condition < Balance.CONDITION_MAX - 0.5 and vehicle.repair():
			serviced += 1
	return serviced

func clear() -> void:
	for vehicle in vehicles:
		vehicle.queue_free()
	vehicles.clear()

func restore(data: Array) -> void:
	clear()
	GameState.garage.clear()
	var spots := park_spots()
	var index := 0
	for entry in data:
		var type := String(entry.get("type", ""))
		if not Balance.VEHICLES.has(type):
			continue
		var spot: Vector3 = spots[index % spots.size()]
		var vehicle := _spawn(type, spot)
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
	var spots := park_spots()
	var index := 0
	for id in GameState.garage:
		_spawn(String(id), spots[index % spots.size()])
		index += 1

func _free_park_spot() -> Vector3:
	var used := {}
	for vehicle in vehicles:
		used[vehicle.global_position.round()] = true
	for spot in park_spots():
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
