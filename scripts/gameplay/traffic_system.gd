class_name TrafficSystem
extends Node
## Trafik kuralları (Aşama 4): kırmızı ışıkta geçiş ve hız limiti ihlali cezalandırılır.
## Yalnızca oyuncunun kullandığı araç denetlenir; yaya cezaları PedestrianManager'da.

var player: PlayerController = null
var lights: Array[TrafficLight] = []
var speed_limit_kmh := Balance.SPEED_LIMIT_KMH
var auto_tick := true

var _last_x := 0.0
var _speeding_time := 0.0
var _fine_cooldown := 0.0
var _tracking := false

func setup(p_player: PlayerController, p_lights: Array) -> void:
	player = p_player
	lights = []
	for light in p_lights:
		if light is TrafficLight:
			lights.append(light)

func _process(delta: float) -> void:
	if auto_tick:
		tick(delta)

func tick(delta: float) -> void:
	_fine_cooldown = maxf(0.0, _fine_cooldown - delta)
	if player == null or player.vehicle == null:
		_tracking = false
		_speeding_time = 0.0
		return
	var vehicle: Vehicle = player.vehicle
	if not _tracking:
		_tracking = true
		_last_x = vehicle.global_position.x
	_check_red_light(vehicle)
	_check_speed(vehicle, delta)
	_last_x = vehicle.global_position.x

func _on_road(vehicle: Vehicle) -> bool:
	var z := vehicle.global_position.z
	return z > WorldLayout.ROAD_Z - 4.5 and z < WorldLayout.ROAD_Z + 4.5

func _check_red_light(vehicle: Vehicle) -> void:
	if not _on_road(vehicle) or _fine_cooldown > 0.0:
		return
	if absf(vehicle.forward_speed()) < 1.5:
		return
	var x := vehicle.global_position.x
	for light in lights:
		if not light.is_red():
			continue
		var before := _last_x - light.stop_x
		var after := x - light.stop_x
		if before * after < 0.0:
			_apply_fine(Balance.RED_LIGHT_FINE, "red_light")
			return

func _check_speed(vehicle: Vehicle, delta: float) -> void:
	if vehicle.speed_kmh() > speed_limit_kmh + Balance.SPEEDING_TOLERANCE_KMH:
		_speeding_time += delta
		if _speeding_time >= 2.0 and _fine_cooldown <= 0.0:
			_apply_fine(Balance.SPEED_FINE, "speeding")
	else:
		_speeding_time = 0.0

func _apply_fine(amount: int, reason: String) -> void:
	_fine_cooldown = 6.0
	_speeding_time = 0.0
	if GameState.spend(amount):
		Events.traffic_fine.emit(amount, reason)
		Events.toast.emit(Loc.tf("toast_traffic_fine", {"amount": amount, "reason": _reason_text(reason)}))
		return
	GameState.add_reputation(-1.0)
	Events.toast.emit(Loc.t("toast_traffic_fine_unpaid"))

func _reason_text(reason: String) -> String:
	match reason:
		"red_light":
			return Loc.t("fine_red_light")
		"speeding":
			return Loc.t("fine_speeding")
		"pedestrian":
			return Loc.t("fine_pedestrian")
		_:
			return Loc.t("fine_other")
