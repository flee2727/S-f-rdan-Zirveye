class_name TrafficFlow
extends Node3D
## Cadde trafiği (Aşama 4.5): iki şeritte NPC araçlar üretir, kırmızı ışıkta ve
## önünde araç varsa durdurur, harita dışına çıkanı geri döndürür.
## Mobil için araç sayısı düşük tutulur (Balance.TRAFFIC_CAR_COUNT).

const MAP_LIMIT := 72.0
const LANE_OFFSET := 1.75

var cars: Array[TrafficVehicle] = []
var lights: Array = []
var player: PlayerController = null
var spawn_enabled := true
var target_count := Balance.TRAFFIC_CAR_COUNT

const COLORS := [
	Color(0.72, 0.74, 0.78), Color(0.35, 0.42, 0.55), Color(0.78, 0.32, 0.28),
	Color(0.28, 0.3, 0.34), Color(0.85, 0.85, 0.82), Color(0.35, 0.55, 0.45),
]

func _ready() -> void:
	if spawn_enabled:
		spawn_all()

func setup(p_lights: Array, p_player: PlayerController) -> void:
	lights = p_lights
	player = p_player
	for car in cars:
		car.lights = lights

func spawn_all() -> void:
	while cars.size() < target_count:
		spawn_one()

func spawn_one() -> TrafficVehicle:
	var car := TrafficVehicle.new()
	var eastbound := cars.size() % 2 == 0
	var dir := 1.0 if eastbound else -1.0
	var lane_z := WorldLayout.ROAD_Z - LANE_OFFSET if eastbound else WorldLayout.ROAD_Z + LANE_OFFSET
	var spread := float(cars.size()) * 26.0
	var start_x := -MAP_LIMIT + fmod(spread, MAP_LIMIT * 2.0)
	if not eastbound:
		start_x = MAP_LIMIT - fmod(spread, MAP_LIMIT * 2.0)
	car.setup(dir, lane_z, COLORS[cars.size() % COLORS.size()], randf_range(8.0, 11.5))
	car.position = Vector3(start_x, 0.0, lane_z)
	car.rotation.y = 0.0 if eastbound else PI
	car.lights = lights
	car.flow = self
	add_child(car)
	cars.append(car)
	return car

func clear() -> void:
	for car in cars:
		if is_instance_valid(car):
			car.queue_free()
	cars.clear()

## Aynı şeritte önde giden en yakın aracın mesafesi (yoksa büyük değer).
func blocker_distance(car: TrafficVehicle) -> float:
	var best := 999.0
	for other in cars:
		if other == car or not is_instance_valid(other):
			continue
		if absf(other.lane_z - car.lane_z) > 0.6:
			continue
		var ahead := (other.global_position.x - car.global_position.x) * car.direction
		if ahead > 0.0 and ahead < best:
			best = ahead
	var driven := _player_vehicle()
	if driven != null:
		if absf(driven.global_position.z - car.lane_z) < 2.6:
			var ahead_player := (driven.global_position.x - car.global_position.x) * car.direction
			if ahead_player > 0.0 and ahead_player < best:
				best = ahead_player
	return best

func _player_vehicle() -> Vehicle:
	if player == null or not player.driving:
		return null
	return player.vehicle

func recycle_if_off_map(car: TrafficVehicle) -> void:
	if car.global_position.x > MAP_LIMIT:
		car.global_position.x = -MAP_LIMIT
	elif car.global_position.x < -MAP_LIMIT:
		car.global_position.x = MAP_LIMIT

func average_speed() -> float:
	if cars.is_empty():
		return 0.0
	var total := 0.0
	for car in cars:
		total += car.speed
	return total / float(cars.size())
