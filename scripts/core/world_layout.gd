class_name WorldLayout
extends RefCounted
## Dünya yerleşimi için tek kaynak: salon ölçüleri, kapı, sokak, müşteri yolları.
## Dünya kurucu, yerleştirme sistemi ve müşteri yapay zekâsı bu sabitleri paylaşır.

const GYM_SIZE := Vector2(12.0, 10.0)
const WALL_HEIGHT := 3.4
const WALL_THICKNESS := 0.24
const DOOR_WIDTH := 2.6
const DOOR_HEIGHT := 2.7

const DOOR_OUTSIDE := Vector3(0.0, 0.0, 6.6)
const DOOR_INSIDE := Vector3(0.0, 0.0, 3.8)
const LOBBY := Vector3(0.0, 0.0, 2.2)
const PLAYER_SPAWN := Vector3(0.0, 0.05, 7.6)

const SIDEWALK_Z := 8.6
const CUSTOMER_SPAWN_Z := 10.2
const ROAD_Z := 14.0
const ROAD_WIDTH := 7.0
const SIDEWALK_DEPTH := 3.2
const OPPOSITE_BUILDING_Z := 22.0

const RECEPTION_POS := Vector3(-4.0, 0.0, 3.2)

static func customer_route_in(spawn_x: float) -> Array:
	return [
		Vector3(spawn_x, 0.0, CUSTOMER_SPAWN_Z),
		Vector3(clampf(spawn_x, -2.2, 2.2), 0.0, SIDEWALK_Z),
		DOOR_OUTSIDE,
		DOOR_INSIDE,
		LOBBY,
	]

static func customer_route_out(from_pos: Vector3) -> Array:
	var sidewalk_x := clampf(from_pos.x + randf_range(-1.5, 1.5), -7.0, 7.0)
	return [
		DOOR_INSIDE,
		DOOR_OUTSIDE,
		Vector3(sidewalk_x, 0.0, SIDEWALK_Z),
		Vector3(sidewalk_x + (6.0 if sidewalk_x > 0.0 else -6.0), 0.0, CUSTOMER_SPAWN_Z),
	]
