class_name TrafficLight
extends Node3D
## Trafik ışığı (Aşama 4). Yeşil → sarı → kırmızı döngüsü ile çalışır.
## Kırmızıda geçen araç için ceza mantığı TrafficSystem tarafından uygulanır.

const STATE_GREEN := "green"
const STATE_YELLOW := "yellow"
const STATE_RED := "red"

var stop_x := 0.0
var state := STATE_GREEN

var _elapsed := 0.0
var _lamps: Array[MeshInstance3D] = []
var _lamp_materials: Array[Material] = []

func setup(x: float, initial_elapsed: float = 0.0) -> void:
	stop_x = x
	_elapsed = initial_elapsed
	_build()
	_apply_state(_state_for_time(_elapsed))

func _process(delta: float) -> void:
	_elapsed = fmod(_elapsed + delta, _cycle_length())
	_apply_state(_state_for_time(_elapsed))

func _cycle_length() -> float:
	return Balance.TRAFFIC_GREEN_TIME + Balance.TRAFFIC_YELLOW_TIME + Balance.TRAFFIC_RED_TIME

func _state_for_time(t: float) -> String:
	if t < Balance.TRAFFIC_GREEN_TIME:
		return STATE_GREEN
	if t < Balance.TRAFFIC_GREEN_TIME + Balance.TRAFFIC_YELLOW_TIME:
		return STATE_YELLOW
	return STATE_RED

func is_red() -> bool:
	return state == STATE_RED

func is_green() -> bool:
	return state == STATE_GREEN

## Testler ve hata ayıklama için doğrudan durum atama.
func set_state(new_state: String) -> void:
	match new_state:
		STATE_GREEN:
			_elapsed = 0.0
		STATE_YELLOW:
			_elapsed = Balance.TRAFFIC_GREEN_TIME
		STATE_RED:
			_elapsed = Balance.TRAFFIC_GREEN_TIME + Balance.TRAFFIC_YELLOW_TIME
		_:
			return
	_apply_state(new_state)

func _apply_state(new_state: String) -> void:
	if state == new_state and not _lamps.is_empty():
		return
	state = new_state
	_refresh_lamps()

func _refresh_lamps() -> void:
	var colors := [Color(0.95, 0.25, 0.2), Color(0.98, 0.8, 0.2), Color(0.3, 0.9, 0.45)]
	var active_index := 2
	match state:
		STATE_YELLOW:
			active_index = 1
		STATE_RED:
			active_index = 0
	for i in range(_lamps.size()):
		var on := i == active_index
		var color: Color = colors[i]
		_lamps[i].material_override = MeshFactory.emissive(color, 1.6) if on else MeshFactory.material(color.darkened(0.65), 0.8)

func _build() -> void:
	var pole_mat := MeshFactory.material(Color(0.24, 0.26, 0.28), 0.6, 0.4)
	var housing_mat := MeshFactory.material(Color(0.12, 0.13, 0.15), 0.7)
	MeshFactory.cylinder(self, 0.1, 4.6, Vector3(0.0, 2.3, 0.0), pole_mat, 8)
	MeshFactory.box(self, Vector3(0.5, 1.5, 0.4), Vector3(0.0, 4.4, 0.0), housing_mat)
	MeshFactory.box(self, Vector3(0.34, 0.06, 0.34), Vector3(0.0, 3.72, 0.0), MeshFactory.material(Color(0.9, 0.6, 0.2), 0.8))
	var colors := [Color(0.95, 0.25, 0.2), Color(0.98, 0.8, 0.2), Color(0.3, 0.9, 0.45)]
	for i in range(3):
		var lamp := MeshFactory.sphere(self, 0.14, Vector3(0.0, 4.86 - float(i) * 0.42, 0.22), MeshFactory.material(colors[i], 0.5), 10)
		_lamps.append(lamp)
		_lamp_materials.append(lamp.material_override)
