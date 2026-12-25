extends Node
## Basit gün döngüsü. Oyun saat 08:00'de açılır, 20:00'de kapanır.
## Gerçek süre: bir oyun günü Balance.DAY_LENGTH saniye.

var day: int = 1
var day_time: float = 0.0
var running: bool = true

var _last_emitted_hour: int = -1

func _process(delta: float) -> void:
	if running:
		advance(delta)

func advance(delta: float) -> void:
	if Balance.DAY_LENGTH <= 0.0:
		return
	day_time += delta / Balance.DAY_LENGTH
	while day_time >= 1.0:
		day_time -= 1.0
		day += 1
		GameState.stats["days_played"] = int(GameState.stats.get("days_played", 1)) + 1
		Events.day_changed.emit(day)
		Events.toast.emit(Loc.tf("toast_day_start", {"day": day}))
	var hour := int(hour_float())
	if hour != _last_emitted_hour:
		_last_emitted_hour = hour
		Events.time_changed.emit(day, hour_float())

func hour_float() -> float:
	return lerpf(float(Balance.OPEN_HOUR), float(Balance.CLOSE_HOUR), clampf(day_time, 0.0, 1.0))

func is_open() -> bool:
	return day_time < 0.97

func is_night() -> bool:
	return day_time > 0.9

func time_string() -> String:
	var h := hour_float()
	var hour := int(h)
	var minute := int((h - float(hour)) * 60.0)
	return Loc.tf("hud_time", {"hour": "%02d" % hour, "minute": "%02d" % minute})

func day_label() -> String:
	return Loc.tf("hud_day", {"day": day})

func reset() -> void:
	day = 1
	day_time = 0.0
	_last_emitted_hour = -1

func to_dict() -> Dictionary:
	return {"day": day, "day_time": day_time}

func from_dict(data: Dictionary) -> void:
	day = int(data.get("day", 1))
	day_time = clampf(float(data.get("day_time", 0.0)), 0.0, 0.999)
	_last_emitted_hour = -1
