class_name PedestrianManager
extends Node3D
## Yaya yönetimi (Aşama 4). Kaldırımlarda yaya üretir, çarpışma cezalarını uygular.

var pedestrians: Array[Pedestrian] = []
var spawn_enabled := true
var target_count := Balance.PEDESTRIAN_COUNT

func _ready() -> void:
	if spawn_enabled:
		spawn_all()

func spawn_all() -> void:
	while pedestrians.size() < target_count:
		spawn_one()

func spawn_one() -> Pedestrian:
	var pedestrian := Pedestrian.new()
	add_child(pedestrian)
	var use_front_sidewalk := randf() > 0.35
	var z := WorldLayout.SIDEWALK_Z if use_front_sidewalk else WorldLayout.SIDEWALK_Z + WorldLayout.SIDEWALK_DEPTH + 0.8
	pedestrian.setup(z, -78.0, 78.0)
	pedestrian.hit.connect(_on_pedestrian_hit)
	pedestrians.append(pedestrian)
	return pedestrian

func _on_pedestrian_hit(pedestrian: Pedestrian) -> void:
	pedestrians.erase(pedestrian)
	_apply_penalty()
	Events.pedestrian_hit.emit(null)
	Events.toast.emit(Loc.t("toast_pedestrian_hit"))
	await get_tree().create_timer(2.0).timeout
	if is_inside_tree() and spawn_enabled:
		spawn_one()

func _apply_penalty() -> void:
	if not GameState.spend(Balance.PEDESTRIAN_FINE):
		GameState.add_reputation(-Balance.PEDESTRIAN_REP_PENALTY * 2.0)
		return
	GameState.add_reputation(-Balance.PEDESTRIAN_REP_PENALTY)
	Events.traffic_fine.emit(Balance.PEDESTRIAN_FINE, "pedestrian")

func clear_all() -> void:
	for pedestrian in pedestrians:
		pedestrian.queue_free()
	pedestrians.clear()

func alive_count() -> int:
	var count := 0
	for pedestrian in pedestrians:
		if is_instance_valid(pedestrian) and not pedestrian.is_hit:
			count += 1
	return count
