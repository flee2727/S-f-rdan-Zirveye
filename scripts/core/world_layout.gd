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

## --- Aşama 4: şehir binaları, benzin istasyonu, trafik ışıkları ---

## Girilebilir binalar. Hepsi salonla aynı tarafta, kapıları caddeye bakar.
const BUILDINGS := {
	"insaat": {
		"name": "İnşaat Firması",
		"center": Vector3(-34.0, 0.0, 0.0),
		"size": Vector2(12.0, 10.0),
		"door_width": 3.0,
		"wall_color": Color(0.72, 0.66, 0.55),
		"accent": Color(0.95, 0.62, 0.2),
		"panel": "construction",
	},
	"garaj": {
		"name": "Garaj ve Atölye",
		"center": Vector3(-64.0, 0.0, 0.0),
		"size": Vector2(14.0, 10.0),
		"door_width": 8.0,
		"wall_color": Color(0.55, 0.58, 0.62),
		"accent": Color(0.35, 0.72, 0.85),
		"panel": "garage",
	},
	"galeri": {
		"name": "Galeri",
		"center": Vector3(34.0, 0.0, 0.0),
		"size": Vector2(12.0, 10.0),
		"door_width": 3.0,
		"wall_color": Color(0.86, 0.84, 0.8),
		"accent": Color(0.62, 0.35, 0.85),
		"panel": "gallery",
	},
	"emlak": {
		"name": "Emlak Ofisi",
		"center": Vector3(62.0, 0.0, 0.0),
		"size": Vector2(12.0, 10.0),
		"door_width": 3.0,
		"wall_color": Color(0.7, 0.76, 0.8),
		"accent": Color(0.25, 0.7, 0.5),
		"panel": "real_estate",
	},
}

const GAS_STATION := {
	"center": Vector3(-26.0, 0.0, 6.6),
	"size": Vector2(10.0, 4.6),
}

const TRAFFIC_LIGHT_X := [-22.0, 22.0]
const TRAFFIC_LIGHT_Z := 18.4
const CONSTRUCTION_SITE := Rect2(-52.0, -6.0, 10.0, 8.0)

static func building_ids() -> Array:
	return BUILDINGS.keys()

static func building_data(id: String) -> Dictionary:
	return BUILDINGS.get(id, {})

static func building_rect(id: String) -> Rect2:
	var data: Dictionary = BUILDINGS.get(id, {})
	if data.is_empty():
		return Rect2()
	var center: Vector3 = data.get("center", Vector3.ZERO)
	var size: Vector2 = data.get("size", Vector2.ZERO)
	return Rect2(center.x - size.x * 0.5, center.z - size.y * 0.5, size.x, size.y)

static func building_center(id: String) -> Vector3:
	var data: Dictionary = BUILDINGS.get(id, {})
	return data.get("center", Vector3.ZERO)

static func building_front_z(id: String) -> float:
	var rect := building_rect(id)
	return rect.position.y + rect.size.y

static func building_door_outside(id: String) -> Vector3:
	var center := building_center(id)
	return Vector3(center.x, 0.0, building_front_z(id) + 1.4)

static func building_door_inside(id: String) -> Vector3:
	var center := building_center(id)
	return Vector3(center.x, 0.0, building_front_z(id) - 1.4)

static func building_desk(id: String) -> Vector3:
	var rect := building_rect(id)
	return Vector3(rect.position.x + 2.2, 0.0, rect.position.y + 2.0)

## Oyuncu hangi binanın içindeyse onun kimliğini döndürür.
static func building_at(pos: Vector3) -> String:
	for id in BUILDINGS.keys():
		var rect := building_rect(id).grow(-0.6)
		if rect.has_point(Vector2(pos.x, pos.z)):
			return String(id)
	return ""

## Oyuncunun en yakın masa (etkileşim) noktası.
static func nearest_desk(pos: Vector3, max_distance: float) -> String:
	var best := ""
	var best_distance := max_distance
	for id in BUILDINGS.keys():
		var desk := building_desk(id)
		var d := Vector2(pos.x - desk.x, pos.z - desk.z).length()
		if d < best_distance:
			best_distance = d
			best = String(id)
	return best

## Resepsiyon önündeki kuyruk yerleşimi (kapı koridorunu boş bırakır).
static func reception_queue_slot(index: int) -> Vector3:
	var safe_index := clampi(index, 0, 5)
	var column := safe_index % 3
	var row := safe_index / 3
	return Vector3(RECEPTION_POS.x - 1.0 + float(column) * 1.1, 0.0, RECEPTION_POS.z + 1.25 - float(row) * 0.9)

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
