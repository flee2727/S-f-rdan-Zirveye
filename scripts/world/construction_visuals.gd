class_name ConstructionVisuals
extends Node3D
## İnşaat projelerinin dünyadaki görsel karşılığı (Aşama 4.5).
## Proje bitince sahne değişir; kayıt yüklenince yeniden uygulanır.
## Tüm modeller prosedüreldir (geçici varlık).

var city: CityBuilder = null
var world: WorldBuilder = null

var _garage_walls: Node3D
var _garage_lot: Node3D
var _gym_extension: Node3D
var _gym_banner: Node3D
var _storefront: Node3D
var _storefront_old: Node3D
var _garage_lights: Array[OmniLight3D] = []

func setup(p_city: CityBuilder, p_world: WorldBuilder) -> void:
	city = p_city
	world = p_world
	_build_nodes()
	refresh()

func _ready() -> void:
	Events.construction_completed.connect(func(_id: String) -> void: refresh())
	Events.game_loaded.connect(refresh)

func _build_nodes() -> void:
	var garage_rect := WorldLayout.building_rect("garaj")
	var garage_center := WorldLayout.building_center("garaj")
	var garage_front := garage_rect.position.y + garage_rect.size.y * 0.5

	_garage_lot = Node3D.new()
	_garage_lot.name = "GarageLot"
	add_child(_garage_lot)
	for i in range(4):
		MeshFactory.box(_garage_lot, Vector3(0.14, 1.5, 0.14),
			Vector3(garage_center.x - 4.0 + float(i) * 2.6, 0.75, garage_front + 3.4),
			MeshFactory.material(Color(0.55, 0.35, 0.2), 0.9))
	MeshFactory.box(_garage_lot, Vector3(8.6, 0.08, 0.08),
		Vector3(garage_center.x, 1.35, garage_front + 3.4), MeshFactory.material(Color(0.72, 0.55, 0.3), 0.9))
	MeshFactory.label3d(_garage_lot, Loc.t("city_garage_locked"),
		Vector3(garage_center.x, 1.85, garage_front + 3.4), 40, Color(1.0, 0.6, 0.45))

	_garage_walls = Node3D.new()
	_garage_walls.name = "GarageDoors"
	add_child(_garage_walls)
	var door_mat := MeshFactory.material(Color(0.32, 0.36, 0.4), 0.45, 0.5)
	for i in range(3):
		var x := garage_center.x - 3.2 + float(i) * 3.2
		MeshFactory.box(_garage_walls, Vector3(2.7, 2.6, 0.12), Vector3(x, 1.3, garage_front + 0.06), door_mat)
		MeshFactory.box(_garage_walls, Vector3(2.5, 0.06, 0.14), Vector3(x, 2.55, garage_front + 0.12),
			MeshFactory.emissive(Color(0.35, 0.85, 0.6), 1.1))
	MeshFactory.label3d(_garage_walls, Loc.t("city_garage_open"),
		Vector3(garage_center.x, 3.1, garage_front + 0.2), 38, Color(0.5, 0.95, 0.7))
	for i in range(2):
		var light := OmniLight3D.new()
		light.position = Vector3(garage_center.x - 2.0 + float(i) * 4.0, 2.6, garage_front + 1.6)
		light.light_energy = 0.0
		light.omni_range = 6.0
		light.light_color = Color(0.85, 0.95, 1.0)
		add_child(light)
		_garage_lights.append(light)

	var gym := Rect2(-WorldLayout.GYM_SIZE.x * 0.5, -WorldLayout.GYM_SIZE.y * 0.5,
		WorldLayout.GYM_SIZE.x, WorldLayout.GYM_SIZE.y)
	_gym_extension = Node3D.new()
	_gym_extension.name = "GymExtension"
	add_child(_gym_extension)
	var ext_x := gym.position.x - 1.9
	MeshFactory.box(_gym_extension, Vector3(3.6, WorldLayout.WALL_HEIGHT, gym.size.y * 0.72),
		Vector3(ext_x, WorldLayout.WALL_HEIGHT * 0.5, gym.position.y + gym.size.y * 0.5),
		MeshFactory.material(Color(0.3, 0.33, 0.38), 0.85))
	MeshFactory.box(_gym_extension, Vector3(3.4, 0.1, gym.size.y * 0.7),
		Vector3(ext_x, WorldLayout.WALL_HEIGHT + 0.06, gym.position.y + gym.size.y * 0.5),
		MeshFactory.material(Color(0.22, 0.24, 0.28), 0.9))
	for i in range(3):
		MeshFactory.box(_gym_extension, Vector3(0.08, 1.5, 1.6),
			Vector3(ext_x - 1.82, 1.9, gym.position.y + 2.2 + float(i) * 2.4), MeshFactory.glass())
	_gym_banner = Node3D.new()
	_gym_banner.name = "GymBanner"
	add_child(_gym_banner)
	MeshFactory.box(_gym_banner, Vector3(0.12, 1.1, 4.4),
		Vector3(ext_x - 1.9, WorldLayout.WALL_HEIGHT + 0.75, gym.position.y + gym.size.y * 0.5),
		MeshFactory.emissive(Color(0.25, 0.75, 1.0), 1.3))
	var banner_label := MeshFactory.label3d(_gym_banner, Loc.t("visual_gym_extended"),
		Vector3(ext_x - 2.05, WorldLayout.WALL_HEIGHT + 0.78, gym.position.y + gym.size.y * 0.5),
		34, Color(1.0, 1.0, 1.0))
	banner_label.rotation_degrees.y = -90.0

	_storefront_old = Node3D.new()
	_storefront_old.name = "StorefrontOld"
	add_child(_storefront_old)
	MeshFactory.box(_storefront_old, Vector3(9.0, 0.9, 0.2),
		Vector3(0.0, 3.4, gym.position.y + gym.size.y + 0.12), MeshFactory.material(Color(0.5, 0.45, 0.4), 0.9))
	_storefront = Node3D.new()
	_storefront.name = "StorefrontNew"
	add_child(_storefront)
	MeshFactory.box(_storefront, Vector3(9.2, 1.0, 0.26),
		Vector3(0.0, 3.4, gym.position.y + gym.size.y + 0.14), MeshFactory.material(Color(0.1, 0.12, 0.16), 0.4, 0.4))
	MeshFactory.box(_storefront, Vector3(8.6, 0.14, 0.3),
		Vector3(0.0, 3.4, gym.position.y + gym.size.y + 0.2), MeshFactory.emissive(Color(1.0, 0.45, 0.2), 1.5))
	MeshFactory.box(_storefront, Vector3(8.6, 0.14, 0.3),
		Vector3(0.0, 3.05, gym.position.y + gym.size.y + 0.2), MeshFactory.emissive(Color(0.35, 0.7, 1.0), 1.3))

func refresh() -> void:
	if _garage_walls == null:
		return
	var garage_built := Construction.garage_built()
	_garage_walls.visible = garage_built
	_garage_lot.visible = not garage_built
	for light in _garage_lights:
		light.light_energy = 0.9 if garage_built else 0.0
	_gym_extension.visible = Construction.is_built("salon_genisletme")
	_gym_banner.visible = Construction.is_built("salon_genisletme")
	var storefront_done := Construction.is_built("vitrin_yenileme")
	_storefront.visible = storefront_done
	_storefront_old.visible = not storefront_done
