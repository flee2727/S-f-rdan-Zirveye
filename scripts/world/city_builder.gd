class_name CityBuilder
extends Node3D
## Aşama 4 şehri: ana cadde boyunca bölgeler, girilebilir binalar (inşaat firması,
## garaj, galeri, emlak ofisi), benzin istasyonu, inşaat sahası ve trafik ışıkları.
## Tüm geometri prosedüreldir (geçici/placeholder varlık); harici dosya yok.

const C_ROAD := Color(0.16, 0.17, 0.18)
const C_SIDEWALK := Color(0.42, 0.42, 0.43)
const C_CURB := Color(0.68, 0.68, 0.67)
const C_METAL := Color(0.62, 0.65, 0.68)
const C_WOOD := Color(0.42, 0.3, 0.19)
const C_WHITE := Color(0.92, 0.92, 0.9)

var traffic_lights: Array[TrafficLight] = []
var service_zones: Array[ServiceZone] = []
var district_signs: Array[Label3D] = []

var _site_label: Label3D
var _site_frame: Node3D
var _garage_zone: ServiceZone
var _garage_label: Label3D

var merge_stats: Dictionary = {}

func build() -> void:
	_build_road()
	_build_sidewalks()
	_build_crossings()
	for id in WorldLayout.building_ids():
		_build_building(String(id))
	_build_gas_station()
	_build_construction_site()
	_build_traffic_lights()
	_build_district_signs()
	_build_street_props()
	_build_street_lamps()
	merge_stats = MeshMerger.merge_static(self)
	print("MERGE_CITY | kaynak=%d grup=%d kalan=%d" % [merge_stats["source"], merge_stats["groups"], merge_stats["remaining"]])

func _process(_delta: float) -> void:
	if _site_label != null:
		if Construction.is_busy():
			_site_label.text = Loc.tf("city_site_active", {"name": Construction.active_name()})
			_site_label.modulate = Color(1.0, 0.72, 0.25)
		else:
			_site_label.text = Loc.t("city_site_idle")
			_site_label.modulate = Color(0.78, 0.82, 0.86)
	if _garage_zone != null:
		var built := Construction.garage_built()
		_garage_zone.service_enabled = built
		if _garage_label != null:
			_garage_label.text = Loc.t("city_garage_open") if built else Loc.t("city_garage_locked")
			_garage_label.modulate = Color(0.45, 0.9, 0.6) if built else Color(1.0, 0.55, 0.45)

# ---------------------------------------------------------------- yol / kaldırım

func _build_road() -> void:
	var road_mat := MeshFactory.patterned(C_ROAD, "asphalt", 12.0, 0.97)
	for segment in [Vector3(-70.0, 0.0, 0.0), Vector3(70.0, 0.0, 0.0)]:
		MeshFactory.plane(self, Vector2(50.0, WorldLayout.ROAD_WIDTH), segment + Vector3(0.0, 0.008, WorldLayout.ROAD_Z), road_mat)
	# Şerit çizgileri
	var line_mat := MeshFactory.material(Color(0.9, 0.9, 0.85), 0.9)
	for i in range(-18, 19):
		var x := float(i) * 6.0
		if absf(x) < 16.0:
			continue
		MeshFactory.box(self, Vector3(2.2, 0.012, 0.16), Vector3(x, 0.02, WorldLayout.ROAD_Z), line_mat)
	# Yol kenarı bariyerleri (görsel)
	var guard_mat := MeshFactory.material(Color(0.55, 0.57, 0.6), 0.7, 0.3)
	for x in [-90.0, -80.0, -70.0, -60.0, 60.0, 70.0, 80.0, 90.0]:
		MeshFactory.box(self, Vector3(0.12, 0.9, 0.12), Vector3(x, 0.45, WorldLayout.ROAD_Z + 3.7), guard_mat)

func _build_sidewalks() -> void:
	var sidewalk_mat := MeshFactory.patterned(C_SIDEWALK, "concrete", 6.0, 0.95)
	var curb_mat := MeshFactory.material(C_CURB, 0.9)
	for center_x in [-56.0, 56.0]:
		MeshFactory.plane(self, Vector2(78.0, WorldLayout.SIDEWALK_DEPTH),
			Vector3(center_x, 0.011, WorldLayout.SIDEWALK_Z), sidewalk_mat)
		MeshFactory.box(self, Vector3(78.0, 0.18, 0.3),
			Vector3(center_x, 0.09, WorldLayout.SIDEWALK_Z - WorldLayout.SIDEWALK_DEPTH * 0.5), curb_mat)
		MeshFactory.box(self, Vector3(78.0, 0.18, 0.3),
			Vector3(center_x, 0.09, WorldLayout.SIDEWALK_Z + WorldLayout.SIDEWALK_DEPTH * 0.5), curb_mat)
	# Karşı kaldırım (tüm cadde boyunca)
	MeshFactory.plane(self, Vector2(190.0, 3.0),
		Vector3(0.0, 0.011, WorldLayout.SIDEWALK_Z + WorldLayout.SIDEWALK_DEPTH + 0.9), sidewalk_mat)
	MeshFactory.box(self, Vector3(190.0, 0.18, 0.3),
		Vector3(0.0, 0.09, WorldLayout.SIDEWALK_Z + WorldLayout.SIDEWALK_DEPTH + 0.9 - 1.5), curb_mat)

func _build_crossings() -> void:
	var paint := MeshFactory.material(C_WHITE, 0.9)
	for x in WorldLayout.TRAFFIC_LIGHT_X:
		for i in range(7):
			MeshFactory.box(self, Vector3(0.6, 0.012, 3.0),
				Vector3(x + 1.6 + float(i) * 1.1, 0.022, WorldLayout.ROAD_Z), paint)
		MeshFactory.box(self, Vector3(0.35, 0.012, WorldLayout.ROAD_WIDTH),
			Vector3(x, 0.023, WorldLayout.ROAD_Z), paint)

# ---------------------------------------------------------------- binalar

func _build_building(id: String) -> void:
	var data := WorldLayout.building_data(id)
	if data.is_empty():
		return
	var rect := WorldLayout.building_rect(id)
	var center := WorldLayout.building_center(id)
	var size: Vector2 = data.get("size", Vector2(12.0, 10.0))
	var door_width := float(data.get("door_width", 3.0))
	var wall_mat := MeshFactory.material(data.get("wall_color", Color(0.8, 0.8, 0.8)), 0.92)
	var accent: Color = data.get("accent", Color(0.9, 0.4, 0.3))
	var h := WorldLayout.WALL_HEIGHT
	var t := WorldLayout.WALL_THICKNESS
	var half_w := size.x * 0.5
	var half_d := size.y * 0.5
	var front_z := center.z + half_d

	# Zemin ve tavan
	MeshFactory.plane(self, size - Vector2(0.2, 0.2), Vector3(center.x, 0.014, center.z),
		MeshFactory.patterned(Color(0.2, 0.21, 0.24), "tiles", 4.0, 0.9))
	MeshFactory.static_box(self, Vector3(size.x + t * 2.0, 0.24, size.y + t * 2.0),
		Vector3(center.x, h + 0.12, center.z), MeshFactory.material(Color(0.3, 0.31, 0.33), 0.9))
	MeshFactory.box(self, Vector3(size.x - t, 0.06, size.y - t), Vector3(center.x, h - 0.05, center.z),
		MeshFactory.material(Color(0.82, 0.84, 0.86), 0.95))
	# Arka ve yan duvarlar
	MeshFactory.static_box(self, Vector3(size.x + t * 2.0, h, t),
		Vector3(center.x, h * 0.5, center.z - half_d), wall_mat)
	MeshFactory.static_box(self, Vector3(t, h, size.y), Vector3(center.x - half_w, h * 0.5, center.z), wall_mat)
	MeshFactory.static_box(self, Vector3(t, h, size.y), Vector3(center.x + half_w, h * 0.5, center.z), wall_mat)
	# Ön duvar: kapı boşluğu
	var door_half := door_width * 0.5
	var side_width := (size.x - door_width) * 0.5
	if side_width > 0.05:
		MeshFactory.static_box(self, Vector3(side_width, h, t),
			Vector3(center.x - (door_half + side_width * 0.5), h * 0.5, front_z), wall_mat)
		MeshFactory.static_box(self, Vector3(side_width, h, t),
			Vector3(center.x + door_half + side_width * 0.5, h * 0.5, front_z), wall_mat)
		MeshFactory.box(self, Vector3(side_width - 0.4, 2.0, 0.06),
			Vector3(center.x - (door_half + side_width * 0.5), 1.7, front_z + 0.2), MeshFactory.glass())
		MeshFactory.box(self, Vector3(side_width - 0.4, 2.0, 0.06),
			Vector3(center.x + door_half + side_width * 0.5, 1.7, front_z + 0.2), MeshFactory.glass())
	MeshFactory.static_box(self, Vector3(door_width, h - WorldLayout.DOOR_HEIGHT, t),
		Vector3(center.x, (h + WorldLayout.DOOR_HEIGHT) * 0.5, front_z), wall_mat)
	# Tabela
	MeshFactory.box(self, Vector3(minf(size.x * 0.7, 6.4), 0.8, 0.16),
		Vector3(center.x, h + 0.62, front_z + 0.1), MeshFactory.material(Color(0.12, 0.14, 0.18), 0.7))
	MeshFactory.label3d(self, String(data.get("name", id)).to_upper(),
		Vector3(center.x, h + 0.7, front_z + 0.22), 52, accent)
	MeshFactory.label3d(self, Loc.t("city_open_sign"),
		Vector3(center.x, 2.95, front_z + 0.18), 26, Color(0.85, 0.9, 0.95))
	# Işık
	var light := OmniLight3D.new()
	light.position = Vector3(center.x, h - 0.6, center.z)
	light.light_energy = 1.15
	light.omni_range = 11.0
	light.light_color = Color(0.98, 0.97, 0.93)
	light.shadow_enabled = false
	add_child(light)

	_build_desk(id, center, half_d)
	_build_interior_props(id, center, half_w, half_d)
	InteriorDecorator.decorate(self, id, center, half_w, half_d, accent)
	_build_forecourt(id, rect, accent)
	if id == "garaj":
		_build_garage_service(center)
	# Bölge bilgisi: binanın içini işaretleyen alan (test ve teşhis için)
	var marker := Area3D.new()
	marker.name = "Building_%s" % id
	marker.position = Vector3(center.x, 1.5, center.z)
	marker.collision_layer = 0
	marker.collision_mask = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x - 0.4, 3.0, size.y - 0.4)
	shape.shape = box
	marker.add_child(shape)
	add_child(marker)

func _build_desk(id: String, center: Vector3, half_d: float) -> void:
	var desk_pos := WorldLayout.building_desk(id)
	MeshFactory.static_box(self, Vector3(2.4, 1.0, 0.9), desk_pos + Vector3(0.0, 0.5, 0.0),
		MeshFactory.material(Color(0.24, 0.26, 0.3), 0.7))
	MeshFactory.box(self, Vector3(2.55, 0.07, 1.0), desk_pos + Vector3(0.0, 1.03, 0.0),
		MeshFactory.material(C_WOOD, 0.6))
	MeshFactory.box(self, Vector3(0.5, 0.34, 0.04), desk_pos + Vector3(-0.35, 1.26, -0.12),
		MeshFactory.material(Color(0.08, 0.08, 0.1), 0.4))
	MeshFactory.box(self, Vector3(0.46, 0.3, 0.01), desk_pos + Vector3(-0.35, 1.26, -0.09),
		MeshFactory.emissive(Color(0.35, 0.62, 0.85), 0.9))
	MeshFactory.label3d(self, Loc.t("city_desk_hint"), desk_pos + Vector3(0.0, 1.55, 0.0), 24,
		Color(0.9, 0.94, 1.0), true)

func _build_interior_props(id: String, center: Vector3, half_w: float, half_d: float) -> void:
	match id:
		"insaat":
			MeshFactory.box(self, Vector3(2.2, 1.3, 0.1), center + Vector3(0.0, 1.8, -half_d + 0.2),
				MeshFactory.material(Color(0.95, 0.95, 0.9), 0.9))
			for i in range(3):
				MeshFactory.box(self, Vector3(1.8, 0.02, 0.02), center + Vector3(0.0, 2.1 - float(i) * 0.3, -half_d + 0.28),
					MeshFactory.material(Color(0.2, 0.4, 0.7), 0.9))
			for i in range(3):
				MeshFactory.cone(self, 0.18, 0.55, center + Vector3(-2.0 + float(i) * 1.4, 0.28, 1.6),
					MeshFactory.material(Color(0.95, 0.45, 0.15), 0.9))
			MeshFactory.box(self, Vector3(0.9, 0.75, 0.6), center + Vector3(2.6, 0.38, -1.4),
				MeshFactory.material(Color(0.75, 0.55, 0.25), 0.9))
			MeshFactory.label3d(self, Loc.t("city_props_insaat"), center + Vector3(0.0, 2.6, -half_d + 0.3), 28,
				Color(1.0, 0.8, 0.35))
		"garaj":
			# Araç lifti
			var lift_mat := MeshFactory.material(Color(0.55, 0.58, 0.62), 0.5, 0.6)
			for side in [-1.0, 1.0]:
				MeshFactory.box(self, Vector3(0.3, 2.4, 0.3), center + Vector3(side * 2.4, 1.2, -1.2), lift_mat)
			MeshFactory.box(self, Vector3(5.0, 0.16, 0.5), center + Vector3(0.0, 2.4, -1.2), lift_mat)
			for i in range(3):
				MeshFactory.box(self, Vector3(0.9, 0.28, 0.9), center + Vector3(-3.2 + float(i) * 1.1, 0.14, 2.6),
					MeshFactory.material(Color(0.1, 0.1, 0.12), 0.9))
			MeshFactory.box(self, Vector3(0.7, 1.2, 0.5), center + Vector3(half_w - 1.0, 0.6, 1.6),
				MeshFactory.material(Color(0.6, 0.2, 0.18), 0.6))
			MeshFactory.box(self, Vector3(2.6, 0.08, 0.7), center + Vector3(half_w - 1.6, 1.1, -2.2),
				MeshFactory.material(C_METAL, 0.5, 0.4))
			MeshFactory.label3d(self, Loc.t("city_props_garaj"), center + Vector3(0.0, 2.7, -half_d + 0.3), 30,
				Color(0.45, 0.85, 0.95))
		"galeri":
			var art_colors := [Color(0.85, 0.35, 0.3), Color(0.3, 0.55, 0.8), Color(0.9, 0.75, 0.3), Color(0.45, 0.75, 0.55)]
			for i in range(4):
				MeshFactory.box(self, Vector3(0.08, 1.5, 1.1), center + Vector3(-half_w + 0.2, 1.7, -2.4 + float(i) * 1.6),
					MeshFactory.material(art_colors[i], 0.85))
			for i in range(3):
				MeshFactory.box(self, Vector3(0.5, 0.9, 0.5), center + Vector3(-2.4 + float(i) * 2.2, 0.45, -1.0),
					MeshFactory.material(Color(0.9, 0.9, 0.88), 0.8))
				MeshFactory.box(self, Vector3(0.42, 0.55, 0.06), center + Vector3(-2.4 + float(i) * 2.2, 1.15, -1.0),
					MeshFactory.material(art_colors[i], 0.7))
			MeshFactory.label3d(self, Loc.t("city_props_galeri"), center + Vector3(0.0, 2.7, -half_d + 0.3), 28,
				Color(0.8, 0.6, 1.0))
		"emlak":
			for i in range(4):
				MeshFactory.box(self, Vector3(0.5, 0.4, 0.5), center + Vector3(-1.6 + float(i) * 1.1, 1.05, -0.4),
					MeshFactory.material(Color(0.92, 0.92, 0.9), 0.9))
				MeshFactory.box(self, Vector3(0.6, 0.05, 0.6), center + Vector3(-1.6 + float(i) * 1.1, 0.86, -0.4),
					MeshFactory.material(Color(0.4, 0.45, 0.5), 0.9))
			MeshFactory.box(self, Vector3(2.4, 1.4, 0.08), center + Vector3(half_w - 0.2, 1.8, -1.2),
				MeshFactory.material(Color(0.95, 0.95, 0.92), 0.9))
			for i in range(3):
				MeshFactory.box(self, Vector3(0.6, 0.5, 0.02), center + Vector3(half_w - 0.26, 2.1 - float(i) * 0.5, -1.2),
					MeshFactory.material(Color(0.35, 0.65, 0.5), 0.9))
			MeshFactory.label3d(self, Loc.t("city_props_emlak"), center + Vector3(0.0, 2.7, -half_d + 0.3), 28,
				Color(0.4, 0.9, 0.7))

## Garaj servis alanı: proje tamamlanana kadar kapalıdır.
func _build_garage_service(center: Vector3) -> void:
	_garage_zone = ServiceZone.new()
	_garage_zone.name = "GarageServiceZone"
	_garage_zone.position = center
	_garage_zone.setup("both", Vector3(11.0, 3.0, 8.0))
	_garage_zone.service_enabled = false
	add_child(_garage_zone)
	service_zones.append(_garage_zone)
	_garage_label = MeshFactory.label3d(self, Loc.t("city_garage_locked"),
		center + Vector3(0.0, 3.0, 4.9), 30, Color(1.0, 0.55, 0.45), true)

## Bina önündeki parke alan (görsel).
func _build_forecourt(id: String, rect: Rect2, accent: Color) -> void:
	var center_x := rect.position.x + rect.size.x * 0.5
	MeshFactory.plane(self, Vector2(rect.size.x + 4.0, 2.2),
		Vector3(center_x, 0.0125, rect.position.y + rect.size.y + 1.1),
		MeshFactory.material(accent.darkened(0.55), 0.95))

# ---------------------------------------------------------------- benzinlik

func _build_gas_station() -> void:
	var center: Vector3 = WorldLayout.GAS_STATION.get("center", Vector3(-26.0, 0.0, 6.6))
	var size: Vector2 = WorldLayout.GAS_STATION.get("size", Vector2(10.0, 4.6))
	MeshFactory.plane(self, size + Vector2(1.0, 1.0), center + Vector3(0.0, 0.013, 0.0),
		MeshFactory.material(Color(0.32, 0.33, 0.35), 0.95))
	var pole_mat := MeshFactory.material(Color(0.85, 0.86, 0.88), 0.5, 0.3)
	for corner in [Vector3(-3.6, 0.0, -1.6), Vector3(3.6, 0.0, -1.6), Vector3(-3.6, 0.0, 1.6), Vector3(3.6, 0.0, 1.6)]:
		MeshFactory.cylinder(self, 0.16, 4.2, center + corner + Vector3(0.0, 2.1, 0.0), pole_mat, 8)
	MeshFactory.box(self, Vector3(8.6, 0.3, 4.2), center + Vector3(0.0, 4.3, 0.0),
		MeshFactory.material(Color(0.9, 0.91, 0.92), 0.8))
	MeshFactory.box(self, Vector3(8.4, 0.08, 4.0), center + Vector3(0.0, 4.12, 0.0),
		MeshFactory.emissive(Color(1.0, 0.97, 0.85), 0.9))
	# Pompalar
	for i in range(2):
		var pump_pos := center + Vector3(-1.8 + float(i) * 3.6, 0.0, 0.0)
		MeshFactory.box(self, Vector3(0.7, 1.5, 0.5), pump_pos + Vector3(0.0, 0.75, 0.0),
			MeshFactory.material(Color(0.85, 0.86, 0.88), 0.6))
		MeshFactory.box(self, Vector3(0.6, 0.4, 0.05), pump_pos + Vector3(0.0, 1.2, 0.26),
			MeshFactory.emissive(Color(0.35, 0.7, 0.95), 0.8))
		MeshFactory.box(self, Vector3(0.5, 0.7, 0.4), pump_pos + Vector3(0.0, 1.85, 0.0),
			MeshFactory.material(Color(0.9, 0.3, 0.25), 0.7))
	MeshFactory.label3d(self, Loc.t("city_gas_sign"), center + Vector3(0.0, 4.6, 2.0), 46, Color(1.0, 0.85, 0.3))
	MeshFactory.label3d(self, Loc.t("city_gas_price"), center + Vector3(0.0, 3.9, 2.0), 24, Color(0.9, 0.94, 1.0))
	var zone := ServiceZone.new()
	zone.name = "FuelZone"
	zone.position = center
	zone.setup("fuel", Vector3(size.x, 3.0, size.y))
	add_child(zone)
	service_zones.append(zone)

# ---------------------------------------------------------------- inşaat sahası

func _build_construction_site() -> void:
	var rect := WorldLayout.CONSTRUCTION_SITE
	var center := Vector3(rect.position.x + rect.size.x * 0.5, 0.0, rect.position.y + rect.size.y * 0.5)
	MeshFactory.plane(self, rect.size, center + Vector3(0.0, 0.014, 0.0),
		MeshFactory.material(Color(0.35, 0.3, 0.24), 0.98))
	# Çit
	var fence_mat := MeshFactory.material(Color(0.55, 0.57, 0.6), 0.8, 0.2)
	for i in range(5):
		MeshFactory.box(self, Vector3(0.1, 1.6, 0.1),
			Vector3(rect.position.x + float(i) * rect.size.x * 0.25, 0.8, rect.position.y + rect.size.y), fence_mat)
		MeshFactory.box(self, Vector3(0.1, 1.6, 0.1),
			Vector3(rect.position.x + float(i) * rect.size.x * 0.25, 0.8, rect.position.y), fence_mat)
	MeshFactory.box(self, Vector3(rect.size.x, 0.08, 0.06), Vector3(center.x, 1.55, rect.position.y + rect.size.y), fence_mat)
	# Vinç
	var crane_mat := MeshFactory.material(Color(0.95, 0.75, 0.2), 0.7)
	MeshFactory.box(self, Vector3(0.4, 9.0, 0.4), center + Vector3(-2.6, 4.5, -1.0), crane_mat)
	MeshFactory.box(self, Vector3(7.0, 0.3, 0.3), center + Vector3(-0.4, 9.0, -1.0), crane_mat)
	MeshFactory.box(self, Vector3(0.06, 3.2, 0.06), center + Vector3(2.4, 7.3, -1.0),
		MeshFactory.material(Color(0.2, 0.2, 0.22), 0.8))
	# Yarı tamamlanmış iskelet
	var frame_mat := MeshFactory.material(Color(0.72, 0.72, 0.7), 0.9)
	_site_frame = Node3D.new()
	_site_frame.position = center + Vector3(1.2, 0.0, 0.6)
	add_child(_site_frame)
	for i in range(3):
		for j in range(2):
			MeshFactory.box(_site_frame, Vector3(0.25, 3.0, 0.25),
				Vector3(float(i) * 2.2 - 2.2, 1.5, float(j) * 2.4 - 1.2), frame_mat)
	MeshFactory.box(_site_frame, Vector3(6.0, 0.2, 0.2), Vector3(0.0, 3.0, -1.2), frame_mat)
	MeshFactory.box(_site_frame, Vector3(6.0, 0.2, 0.2), Vector3(0.0, 3.0, 1.2), frame_mat)
	MeshFactory.box(self, Vector3(1.6, 0.9, 0.9), center + Vector3(-3.4, 0.45, 2.4),
		MeshFactory.material(Color(0.8, 0.7, 0.3), 0.9))
	_site_label = MeshFactory.label3d(self, Loc.t("city_site_idle"), center + Vector3(0.0, 4.4, 2.6), 30,
		Color(0.8, 0.84, 0.88), true)

# ---------------------------------------------------------------- trafik / tabela

func _build_traffic_lights() -> void:
	for x in WorldLayout.TRAFFIC_LIGHT_X:
		var light := TrafficLight.new()
		light.name = "TrafficLight_%d" % int(x)
		light.position = Vector3(float(x), 0.0, WorldLayout.TRAFFIC_LIGHT_Z)
		light.setup(float(x), absf(float(x)) * 0.3)
		add_child(light)
		traffic_lights.append(light)

func _build_district_signs() -> void:
	var entries := [
		{"x": -22.0, "id": "sanayi"},
		{"x": 7.0, "id": "merkez"},
		{"x": 22.0, "id": "carsi"},
		{"x": 58.0, "id": "konut"},
	]
	for entry in entries:
		var x := float(entry["x"])
		var id := String(entry["id"])
		var z := WorldLayout.SIDEWALK_Z - 1.0
		MeshFactory.cylinder(self, 0.07, 2.6, Vector3(x, 1.3, z), MeshFactory.material(C_METAL, 0.5, 0.4), 8)
		MeshFactory.box(self, Vector3(2.4, 0.6, 0.08), Vector3(x, 2.5, z), MeshFactory.material(Color(0.1, 0.12, 0.16), 0.7))
		var label := MeshFactory.label3d(self, Balance.district_name(id).to_upper(), Vector3(x, 2.55, z + 0.1), 40,
			Color(0.95, 0.97, 1.0))
		district_signs.append(label)

func _build_street_props() -> void:
	var trunk := MeshFactory.material(Color(0.32, 0.24, 0.16), 0.95)
	var leaf := MeshFactory.material(Color(0.19, 0.42, 0.24), 0.95)
	var pole_mat := MeshFactory.material(Color(0.3, 0.32, 0.34), 0.6, 0.5)
	for i in range(-4, 5):
		var x := float(i) * 18.0
		if absf(x) < 14.0:
			continue
		MeshFactory.cylinder(self, 0.16, 2.2, Vector3(x, 1.1, WorldLayout.SIDEWALK_Z - 1.2), trunk, 8)
		MeshFactory.sphere(self, 1.1, Vector3(x, 2.6, WorldLayout.SIDEWALK_Z - 1.2), leaf, 10)
		MeshFactory.sphere(self, 0.75, Vector3(x + 0.3, 3.3, WorldLayout.SIDEWALK_Z - 1.0), leaf, 8)
		MeshFactory.cylinder(self, 0.09, 5.4, Vector3(x + 6.0, 2.7, WorldLayout.SIDEWALK_Z - 1.6), pole_mat, 8)
		MeshFactory.box(self, Vector3(1.2, 0.12, 0.12), Vector3(x + 6.6, 5.3, WorldLayout.SIDEWALK_Z - 1.6), pole_mat)
		MeshFactory.box(self, Vector3(0.5, 0.16, 0.28), Vector3(x + 7.1, 5.18, WorldLayout.SIDEWALK_Z - 1.6),
			MeshFactory.emissive(Color(1.0, 0.9, 0.7), 1.0))
	# Banklar ve çöp kutuları
	for x in [-48.0, -12.0, 12.0, 46.0, 70.0]:
		MeshFactory.box(self, Vector3(1.8, 0.08, 0.5), Vector3(x, 0.45, WorldLayout.SIDEWALK_Z + 1.2),
			MeshFactory.material(C_WOOD, 0.85))
		MeshFactory.box(self, Vector3(1.8, 0.45, 0.08), Vector3(x, 0.68, WorldLayout.SIDEWALK_Z + 1.45),
			MeshFactory.material(C_WOOD, 0.85))
		MeshFactory.cylinder(self, 0.28, 0.9, Vector3(x + 2.0, 0.45, WorldLayout.SIDEWALK_Z + 1.2),
			MeshFactory.material(Color(0.22, 0.3, 0.24), 0.8))

## Sokak lambaları: direk + emissive başlık; gece için 3 tanesi gerçek ışık verir.
func _build_street_lamps() -> void:
	var pole_mat := MeshFactory.material(Color(0.28, 0.3, 0.33), 0.6, 0.5)
	var head_mat := MeshFactory.emissive(Color(1.0, 0.86, 0.6), 1.6)
	for i in range(6):
		var x := -52.0 + float(i) * 21.0
		var z := WorldLayout.ROAD_Z - WorldLayout.ROAD_WIDTH * 0.5 - 0.9
		MeshFactory.cylinder(self, 0.09, 4.2, Vector3(x, 2.1, z), pole_mat, 8)
		MeshFactory.box(self, Vector3(0.55, 0.16, 0.4), Vector3(x, 4.25, z), head_mat)
		if i % 2 == 0:
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(x, 4.05, z)
			lamp.light_energy = 0.55
			lamp.omni_range = 9.0
			lamp.light_color = Color(1.0, 0.88, 0.66)
			lamp.shadow_enabled = false
			add_child(lamp)
