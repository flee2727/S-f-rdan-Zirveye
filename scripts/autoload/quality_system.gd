extends Node
## Grafik kalitesi (mobil performans): Düşük / Orta / Yüksek ön ayarları.
## Gölge, glow, sis ve gölge çözünürlüğünü tek noktadan yönetir; kayıtta saklanır.

enum Level { LOW, MEDIUM, HIGH }

const NAMES := {
	Level.LOW: "settings_quality_low",
	Level.MEDIUM: "settings_quality_medium",
	Level.HIGH: "settings_quality_high",
}

var level: int = Level.MEDIUM

var _sun: DirectionalLight3D
var _env: Environment

## Sahne kurulduktan sonra dünya düğümleri buraya bağlanır.
func bind(sun: DirectionalLight3D, env: Environment) -> void:
	_sun = sun
	_env = env
	apply(level)

func apply(new_level: int) -> void:
	level = clampi(new_level, Level.LOW, Level.HIGH)
	if _sun != null:
		_sun.shadow_enabled = level != Level.LOW
		_sun.directional_shadow_max_distance = 45.0 if level == Level.LOW else (85.0 if level == Level.MEDIUM else 130.0)
	if _env != null:
		_env.glow_enabled = level == Level.HIGH
		_env.fog_enabled = level != Level.LOW
		_env.ssao_enabled = false
	Events.quality_changed.emit(level)

func cycle() -> int:
	apply((level + 1) % 3)
	return level

func label() -> String:
	return Loc.t(String(NAMES.get(level, "settings_quality_medium")))

func to_dict() -> Dictionary:
	return {"quality": level}

func from_dict(data: Dictionary) -> void:
	apply(int(data.get("quality", Level.MEDIUM)))
