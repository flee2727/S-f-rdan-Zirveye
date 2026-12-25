class_name LightCuller
extends Node3D
## Mobil için ışık ayıklama: oyuncudan uzak omni/spot ışıkları kapatır.
## gl_compatibility oluşturucusunda her ek ışık gölgelendirici maliyetini artırdığı için
## yalnızca yakın ışıklar açık tutulur. Yönlü ışık (güneş) her zaman açıktır.

const RANGE := 26.0
const INTERVAL := 0.4

var player: Node3D = null
var _lights: Array[Light3D] = []
var _timer := 0.0

## Sahnedeki tüm omni/spot ışıkları toplar (yönlü ışıklar hariç).
func collect(root: Node) -> void:
	_lights.clear()
	_gather(root)
	update_now()

func _gather(node: Node) -> void:
	if node is OmniLight3D or node is SpotLight3D:
		_lights.append(node as Light3D)
	for child in node.get_children():
		_gather(child)

func active_count() -> int:
	var count := 0
	for light in _lights:
		if is_instance_valid(light) and light.visible:
			count += 1
	return count

func update_now() -> void:
	if player == null:
		return
	var origin := player.global_position
	for light in _lights:
		if not is_instance_valid(light):
			continue
		light.visible = light.global_position.distance_to(origin) <= RANGE

func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = INTERVAL
	update_now()
