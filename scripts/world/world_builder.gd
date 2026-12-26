class_name WorldBuilder
extends Node3D
## Aşama 1 dünyası: küçük spor salonu + yakın çevre (kaldırım, yol, komşu binalar).
## Tüm geometri prosedüreldir (geçici/placeholder varlık), harici dosya yok.

const C_ASPHALT := Color(0.17, 0.18, 0.2)
const C_SIDEWALK := Color(0.33, 0.34, 0.35)
const C_WALL := Color(0.72, 0.73, 0.75)
const C_WALL_DARK := Color(0.16, 0.18, 0.22)
const C_FLOOR := Color(0.36, 0.36, 0.38)
const C_METAL := Color(0.66, 0.69, 0.72)
const C_WOOD := Color(0.42, 0.3, 0.19)
const C_ACCENT := Color(0.93, 0.32, 0.24)

var gym_area: Area3D
var sun: DirectionalLight3D
var environment_node: WorldEnvironment
var interior_lights: Array[OmniLight3D] = []
var city: CityBuilder

var merge_stats: Dictionary = {}
var _wall_mat: StandardMaterial3D
var _floor_mat: StandardMaterial3D

func build() -> void:
	_wall_mat = MeshFactory.patterned(C_WALL, "concrete", 6.0, 0.9)
	_floor_mat = MeshFactory.patterned(C_FLOOR, "tiles", 5.0, 0.62)
	_setup_environment()
	_build_ground()
	_build_gym()
	_build_street()
	_build_neighbours()
	_build_gym_zone()
	_build_city()
	merge_stats = MeshMerger.merge_static(self)
	print("MERGE | kaynak=%d grup=%d kalan=%d" % [merge_stats["source"], merge_stats["groups"], merge_stats["remaining"]])

## Aşama 4: bölgeler, girilebilir binalar, benzinlik, trafik ışıkları.
func _build_city() -> void:
	city = CityBuilder.new()
	city.name = "City"
	add_child(city)
	city.build()

# ---------------------------------------------------------------- çevre / ışık

func _setup_environment() -> void:
	environment_node = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.42, 0.72)
	sky_mat.sky_horizon_color = Color(0.74, 0.83, 0.9)
	sky_mat.ground_bottom_color = Color(0.18, 0.19, 0.2)
	sky_mat.ground_horizon_color = Color(0.62, 0.66, 0.7)
	sky_mat.sun_angle_max = 20.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.92
	env.tonemap_white = 6.0
	env.background_energy_multiplier = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.7, 0.77, 0.87)
	env.fog_light_energy = 0.85
	env.fog_density = 0.0055
	env.fog_sky_affect = 0.32
	env.fog_aerial_perspective = 0.45
	env.glow_enabled = true
	env.glow_intensity = 0.32
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	environment_node.environment = env
	add_child(environment_node)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_energy = 1.1
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 32.0
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 1.1
	add_child(sun)
	Events.time_changed.connect(_on_time_changed)
	_on_time_changed(Clock.day, Clock.hour_float())

# ---------------------------------------------------------------- zemin / sokak

func _build_ground() -> void:
	MeshFactory.static_box(self, Vector3(150.0, 0.2, 84.0), Vector3(0.0, -0.1, 4.0), MeshFactory.patterned(C_ASPHALT, "asphalt", 18.0, 0.95))
	# Salon zemini (görsel katman; çarpışma zemin kutusundan gelir)
	MeshFactory.plane(self, Vector2(11.7, 9.7), Vector3(0.0, 0.012, 0.0), MeshFactory.patterned(Color(0.11, 0.12, 0.14), "checker", 3.0, 0.85))
	# Kırmızı kauçuk şerit
	MeshFactory.plane(self, Vector2(11.7, 1.2), Vector3(0.0, 0.016, -3.9), MeshFactory.material(Color(0.35, 0.12, 0.11), 0.95))

func _build_street() -> void:
	var sidewalk_mat := MeshFactory.patterned(C_SIDEWALK, "concrete", 10.0, 0.95)
	MeshFactory.plane(self, Vector2(34.0, WorldLayout.SIDEWALK_DEPTH), Vector3(0.0, 0.01, WorldLayout.SIDEWALK_Z), sidewalk_mat)
	for i in range(-8, 9):
		MeshFactory.box(self, Vector3(0.05, 0.012, WorldLayout.SIDEWALK_DEPTH), Vector3(float(i) * 2.0, 0.014, WorldLayout.SIDEWALK_Z), MeshFactory.material(Color(0.4, 0.4, 0.41), 0.95))
	# Yol
	MeshFactory.plane(self, Vector2(90.0, WorldLayout.ROAD_WIDTH), Vector3(0.0, 0.008, WorldLayout.ROAD_Z), MeshFactory.material(Color(0.16, 0.17, 0.18), 0.97))
	# Şerit çizgileri
	for i in range(-7, 8):
		MeshFactory.box(self, Vector3(2.2, 0.012, 0.16), Vector3(float(i) * 6.0, 0.02, WorldLayout.ROAD_Z), MeshFactory.material(Color(0.9, 0.9, 0.85), 0.9))
	# Yaya geçidi
	for i in range(6):
		MeshFactory.box(self, Vector3(0.55, 0.012, 2.8), Vector3(-11.0 + float(i) * 1.1, 0.021, WorldLayout.ROAD_Z - 2.0), MeshFactory.material(Color(0.92, 0.92, 0.9), 0.9))
	# Bordür
	MeshFactory.box(self, Vector3(34.0, 0.18, 0.3), Vector3(0.0, 0.09, WorldLayout.SIDEWALK_Z - WorldLayout.SIDEWALK_DEPTH * 0.5), MeshFactory.material(Color(0.68, 0.68, 0.67), 0.9))
	MeshFactory.box(self, Vector3(34.0, 0.18, 0.3), Vector3(0.0, 0.09, WorldLayout.SIDEWALK_Z + WorldLayout.SIDEWALK_DEPTH * 0.5), MeshFactory.material(Color(0.68, 0.68, 0.67), 0.9))
	# Park halindeki araçlar
	_build_car(Vector3(8.4, 0.0, 11.4), Color(0.16, 0.35, 0.62), 0.0)
	_build_car(Vector3(-6.5, 0.0, 17.4), Color(0.62, 0.16, 0.16), 180.0)
	# Sokak lambaları
	_build_streetlight(Vector3(-9.5, 0.0, 7.4))
	_build_streetlight(Vector3(9.5, 0.0, 7.4))
	# Ağaçlar
	for pos in [Vector3(-13.0, 0.0, 7.6), Vector3(-15.5, 0.0, 11.0), Vector3(13.0, 0.0, 7.6), Vector3(15.5, 0.0, 11.0)]:
		_build_tree(pos)
	# Çöp kutusu ve bank
	MeshFactory.cylinder(self, 0.28, 0.9, Vector3(5.2, 0.45, 7.2), MeshFactory.material(Color(0.22, 0.3, 0.24), 0.8))
	MeshFactory.box(self, Vector3(1.8, 0.08, 0.5), Vector3(-5.6, 0.45, 7.3), MeshFactory.material(C_WOOD, 0.85))
	MeshFactory.box(self, Vector3(1.8, 0.45, 0.08), Vector3(-5.6, 0.68, 7.55), MeshFactory.material(C_WOOD, 0.85))
	# Bahçe çiti (görsel)
	var hedge_mat := MeshFactory.material(Color(0.2, 0.38, 0.22), 0.95)
	MeshFactory.box(self, Vector3(6.0, 0.9, 0.6), Vector3(-10.0, 0.45, 6.9), hedge_mat)
	MeshFactory.box(self, Vector3(6.0, 0.9, 0.6), Vector3(10.0, 0.45, 6.9), hedge_mat)

func _build_car(pos: Vector3, color: Color, rot_y: float) -> void:
	var car := Node3D.new()
	car.position = pos
	car.rotation_degrees.y = rot_y
	add_child(car)
	var body_mat := MeshFactory.material(color, 0.35, 0.55)
	MeshFactory.box(car, Vector3(1.85, 0.62, 4.2), Vector3(0.0, 0.62, 0.0), body_mat)
	MeshFactory.box(car, Vector3(1.7, 0.5, 2.1), Vector3(0.0, 1.15, -0.15), body_mat)
	MeshFactory.box(car, Vector3(1.72, 0.42, 1.9), Vector3(0.0, 1.2, -0.15), MeshFactory.glass(Color(0.1, 0.15, 0.2, 0.55)))
	var wheel_mat := MeshFactory.material(Color(0.08, 0.08, 0.09), 0.9)
	for x in [-0.95, 0.95]:
		for z in [-1.35, 1.35]:
			var wheel := MeshFactory.cylinder(car, 0.34, 0.22, Vector3(x, 0.34, z), wheel_mat, 12)
			wheel.rotation_degrees.z = 90.0
	MeshFactory.box(car, Vector3(0.42, 0.14, 0.06), Vector3(-0.6, 0.72, 2.12), MeshFactory.emissive(Color(1.0, 0.95, 0.8), 1.2))
	MeshFactory.box(car, Vector3(0.42, 0.14, 0.06), Vector3(0.6, 0.72, 2.12), MeshFactory.emissive(Color(1.0, 0.95, 0.8), 1.2))
	MeshFactory.box(car, Vector3(0.42, 0.14, 0.06), Vector3(-0.6, 0.72, -2.12), MeshFactory.emissive(Color(0.9, 0.15, 0.15), 0.8))
	MeshFactory.box(car, Vector3(0.42, 0.14, 0.06), Vector3(0.6, 0.72, -2.12), MeshFactory.emissive(Color(0.9, 0.15, 0.15), 0.8))

func _build_streetlight(pos: Vector3) -> void:
	var pole_mat := MeshFactory.material(Color(0.3, 0.32, 0.34), 0.6, 0.5)
	MeshFactory.cylinder(self, 0.09, 5.4, pos + Vector3(0.0, 2.7, 0.0), pole_mat, 8)
	MeshFactory.box(self, Vector3(1.3, 0.12, 0.12), pos + Vector3(0.55, 5.3, 0.0), pole_mat)
	MeshFactory.box(self, Vector3(0.5, 0.16, 0.28), pos + Vector3(1.1, 5.18, 0.0), MeshFactory.emissive(Color(1.0, 0.9, 0.7), 1.0))
	var light := OmniLight3D.new()
	light.position = pos + Vector3(1.1, 5.0, 0.0)
	light.light_energy = 1.1
	light.omni_range = 9.0
	light.light_color = Color(1.0, 0.9, 0.75)
	add_child(light)

func _build_tree(pos: Vector3) -> void:
	var trunk := MeshFactory.material(Color(0.32, 0.24, 0.16), 0.95)
	var leaf := MeshFactory.material(Color(0.19, 0.42, 0.24), 0.95)
	MeshFactory.cylinder(self, 0.16, 2.2, pos + Vector3(0.0, 1.1, 0.0), trunk, 8)
	MeshFactory.sphere(self, 1.15, pos + Vector3(0.0, 2.7, 0.0), leaf, 10)
	MeshFactory.sphere(self, 0.8, pos + Vector3(0.35, 3.4, 0.2), leaf, 8)

# ---------------------------------------------------------------- salon

func _build_gym() -> void:
	var half_w := WorldLayout.GYM_SIZE.x * 0.5
	var half_d := WorldLayout.GYM_SIZE.y * 0.5
	var h := WorldLayout.WALL_HEIGHT
	var t := WorldLayout.WALL_THICKNESS
	# Arka duvar
	MeshFactory.static_box(self, Vector3(WorldLayout.GYM_SIZE.x + t * 2.0, h, t), Vector3(0.0, h * 0.5, -half_d), _wall_mat)
	# Yan duvarlar
	MeshFactory.static_box(self, Vector3(t, h, WorldLayout.GYM_SIZE.y), Vector3(-half_w, h * 0.5, 0.0), _wall_mat)
	MeshFactory.static_box(self, Vector3(t, h, WorldLayout.GYM_SIZE.y), Vector3(half_w, h * 0.5, 0.0), _wall_mat)
	# Ön duvar: kapı boşluğu iki yanda
	var door_half := WorldLayout.DOOR_WIDTH * 0.5
	var side_width := (WorldLayout.GYM_SIZE.x - WorldLayout.DOOR_WIDTH) * 0.5
	MeshFactory.static_box(self, Vector3(side_width, h, t), Vector3(-(door_half + side_width * 0.5), h * 0.5, half_d), _wall_mat)
	MeshFactory.static_box(self, Vector3(side_width, h, t), Vector3(door_half + side_width * 0.5, h * 0.5, half_d), _wall_mat)
	# Kapı üstü kiriş
	MeshFactory.static_box(self, Vector3(WorldLayout.DOOR_WIDTH, h - WorldLayout.DOOR_HEIGHT, t), Vector3(0.0, (h + WorldLayout.DOOR_HEIGHT) * 0.5, half_d), _wall_mat)
	# Çatı
	MeshFactory.static_box(self, Vector3(WorldLayout.GYM_SIZE.x + t * 2.0, 0.24, WorldLayout.GYM_SIZE.y + t * 2.0), Vector3(0.0, h + 0.12, 0.0), MeshFactory.material(Color(0.32, 0.33, 0.35), 0.9))
	# Salon zemini: dokulu karo (asfalt zeminin üstünü kaplar)
	MeshFactory.box(self, Vector3(WorldLayout.GYM_SIZE.x - t, 0.05, WorldLayout.GYM_SIZE.y - t),
		Vector3(0.0, 0.025, 0.0), _floor_mat)
	# Süpürgelik (iç duvar dibi)
	var skirting := MeshFactory.material(Color(0.19, 0.2, 0.24), 0.7)
	MeshFactory.box(self, Vector3(WorldLayout.GYM_SIZE.x - t, 0.14, 0.06), Vector3(0.0, 0.09, -half_d + t * 0.5), skirting)
	MeshFactory.box(self, Vector3(0.06, 0.14, WorldLayout.GYM_SIZE.y - t), Vector3(-half_w + t * 0.5, 0.09, 0.0), skirting)
	MeshFactory.box(self, Vector3(0.06, 0.14, WorldLayout.GYM_SIZE.y - t), Vector3(half_w - t * 0.5, 0.09, 0.0), skirting)
	# İç tavan yüzeyi (salonun içini aydınlık ve kapalı gösterir)
	MeshFactory.box(self, Vector3(WorldLayout.GYM_SIZE.x - t, 0.06, WorldLayout.GYM_SIZE.y - t), Vector3(0.0, h - 0.04, 0.0), MeshFactory.material(Color(0.8, 0.82, 0.85), 0.95))
	# Cam vitrinler (dekoratif)
	var glass := MeshFactory.glass()
	MeshFactory.box(self, Vector3(side_width - 0.4, 2.2, 0.06), Vector3(-(door_half + side_width * 0.5), 1.7, half_d + 0.22), glass)
	MeshFactory.box(self, Vector3(side_width - 0.4, 2.2, 0.06), Vector3(door_half + side_width * 0.5, 1.7, half_d + 0.22), glass)
	# Kapı çerçevesi
	var frame := MeshFactory.material(Color(0.15, 0.16, 0.18), 0.5, 0.6)
	MeshFactory.box(self, Vector3(0.1, WorldLayout.DOOR_HEIGHT, 0.14), Vector3(-door_half, WorldLayout.DOOR_HEIGHT * 0.5, half_d), frame)
	MeshFactory.box(self, Vector3(0.1, WorldLayout.DOOR_HEIGHT, 0.14), Vector3(door_half, WorldLayout.DOOR_HEIGHT * 0.5, half_d), frame)
	# Tabela
	MeshFactory.box(self, Vector3(4.4, 0.8, 0.14), Vector3(0.0, 3.02, half_d + 0.18), MeshFactory.material(C_WALL_DARK, 0.6))
	var sign_label := MeshFactory.label3d(self, Loc.t("gym_sign"), Vector3(0.0, 3.08, half_d + 0.3), 60, Color(1.0, 0.42, 0.34))
	sign_label.outline_size = 10
	sign_label.outline_modulate = Color(0.12, 0.05, 0.05)
	var sub_label := MeshFactory.label3d(self, Loc.t("gym_sign_sub"), Vector3(0.0, 2.8, half_d + 0.3), 24, Color(0.95, 0.96, 1.0))
	sub_label.outline_size = 8
	sub_label.outline_modulate = Color(0.08, 0.08, 0.1)
	# İç mekân tabelası
	MeshFactory.label3d(self, Loc.t("gym_sign"), Vector3(0.0, 2.9, -half_d + 0.2), 96, Color(1.0, 0.4, 0.3))
	# Cephe detayları: süpürgelik, neon şerit, posterler
	var trim := MeshFactory.material(Color(0.14, 0.15, 0.18), 0.6)
	MeshFactory.box(self, Vector3(WorldLayout.GYM_SIZE.x, 0.22, 0.1), Vector3(0.0, 0.11, half_d + 0.13), trim)
	MeshFactory.box(self, Vector3(4.6, 0.08, 0.08), Vector3(0.0, 2.62, half_d + 0.2),
		MeshFactory.emissive(Color(1.0, 0.35, 0.25), 2.2))
	for side in [-1.0, 1.0]:
		MeshFactory.box(self, Vector3(1.1, 1.5, 0.06), Vector3(side * 3.1, 1.7, half_d + 0.15),
			MeshFactory.material(Color(0.1, 0.12, 0.16), 0.7))
		MeshFactory.box(self, Vector3(0.9, 1.3, 0.03), Vector3(side * 3.1, 1.7, half_d + 0.19),
			MeshFactory.emissive(Color(0.35, 0.6, 0.9) if side > 0.0 else Color(0.9, 0.55, 0.2), 0.7))
	# Giriş saksıları
	for side in [-1.0, 1.0]:
		MeshFactory.cylinder(self, 0.3, 0.5, Vector3(side * 1.9, 0.25, half_d + 0.9),
			MeshFactory.material(Color(0.42, 0.28, 0.2), 0.9), 10)
		MeshFactory.sphere(self, 0.42, Vector3(side * 1.9, 0.9, half_d + 0.9),
			MeshFactory.material(Color(0.2, 0.46, 0.26), 0.9), 10)
	_build_gym_interior()
	_build_ceiling_lights()

func _build_gym_interior() -> void:
	var half_d := WorldLayout.GYM_SIZE.y * 0.5
	# Resepsiyon
	var reception := WorldLayout.RECEPTION_POS
	MeshFactory.static_box(self, Vector3(2.6, 1.02, 0.9), reception + Vector3(0.0, 0.51, 0.0), MeshFactory.material(Color(0.24, 0.26, 0.3), 0.7))
	MeshFactory.box(self, Vector3(2.75, 0.07, 1.0), reception + Vector3(0.0, 1.06, 0.0), MeshFactory.material(C_WOOD, 0.6))
	MeshFactory.box(self, Vector3(2.6, 0.35, 0.05), reception + Vector3(0.0, 0.45, 0.48), MeshFactory.material(C_ACCENT, 0.7))
	# Monitör
	MeshFactory.box(self, Vector3(0.5, 0.34, 0.04), reception + Vector3(-0.4, 1.28, -0.1), MeshFactory.material(Color(0.08, 0.08, 0.1), 0.4))
	MeshFactory.box(self, Vector3(0.46, 0.3, 0.01), reception + Vector3(-0.4, 1.28, -0.07), MeshFactory.emissive(Color(0.35, 0.6, 0.85), 0.9))
	MeshFactory.box(self, Vector3(0.1, 0.1, 0.1), reception + Vector3(-0.4, 1.12, -0.1), MeshFactory.material(C_METAL, 0.4, 0.6))
	# Sandalye
	MeshFactory.box(self, Vector3(0.5, 0.08, 0.5), reception + Vector3(0.0, 0.45, -0.9), MeshFactory.material(Color(0.1, 0.1, 0.12), 0.9))
	MeshFactory.box(self, Vector3(0.5, 0.55, 0.08), reception + Vector3(0.0, 0.72, -1.12), MeshFactory.material(Color(0.1, 0.1, 0.12), 0.9))
	# Dolaplar (sol duvar)
	for i in range(4):
		var z := -3.4 + float(i) * 0.68
		MeshFactory.box(self, Vector3(0.55, 2.0, 0.62), Vector3(-5.6, 1.0, z), MeshFactory.material(Color(0.3, 0.34, 0.4), 0.55, 0.4))
		MeshFactory.box(self, Vector3(0.03, 0.04, 0.5), Vector3(-5.32, 1.0, z), MeshFactory.material(Color(0.7, 0.72, 0.75), 0.4, 0.7))
	# Ayna duvarı (sağ)
	MeshFactory.box(self, Vector3(0.05, 2.1, 6.2), Vector3(5.85, 1.45, -0.6), MeshFactory.material(Color(0.72, 0.8, 0.86), 0.06, 0.95))
	# Televizyon (arka duvar)
	MeshFactory.box(self, Vector3(1.7, 0.95, 0.07), Vector3(3.2, 2.45, -half_d + 0.1), MeshFactory.material(Color(0.06, 0.06, 0.08), 0.4))
	MeshFactory.box(self, Vector3(1.6, 0.86, 0.01), Vector3(3.2, 2.45, -half_d + 0.15), MeshFactory.emissive(Color(0.25, 0.45, 0.7), 0.8))
	# Su sebili
	MeshFactory.box(self, Vector3(0.45, 1.1, 0.45), Vector3(5.2, 0.55, 4.1), MeshFactory.material(Color(0.85, 0.86, 0.87), 0.6))
	MeshFactory.cylinder(self, 0.16, 0.45, Vector3(5.2, 1.35, 4.1), MeshFactory.glass(Color(0.5, 0.7, 0.95, 0.5)), 10)
	# Bitkiler
	for pos in [Vector3(-5.3, 0.0, -4.3), Vector3(5.3, 0.0, -4.3), Vector3(5.3, 0.0, 4.4)]:
		MeshFactory.cylinder(self, 0.26, 0.42, pos + Vector3(0.0, 0.21, 0.0), MeshFactory.material(Color(0.55, 0.4, 0.3), 0.9), 10)
		MeshFactory.sphere(self, 0.42, pos + Vector3(0.0, 0.75, 0.0), MeshFactory.material(Color(0.18, 0.4, 0.22), 0.95), 8)
	# Yoga matları
	var mat_colors := [Color(0.2, 0.45, 0.7), Color(0.75, 0.35, 0.3), Color(0.35, 0.6, 0.4)]
	for i in range(3):
		MeshFactory.box(self, Vector3(0.65, 0.02, 1.8), Vector3(-3.2 + float(i) * 0.9, 0.03, -2.2), MeshFactory.material(mat_colors[i], 0.95))
	# Havlu rafı
	MeshFactory.box(self, Vector3(1.2, 0.06, 0.4), Vector3(-5.4, 1.2, 2.0), MeshFactory.material(C_METAL, 0.4, 0.6))
	MeshFactory.box(self, Vector3(0.3, 0.18, 0.3), Vector3(-5.6, 1.32, 1.9), MeshFactory.material(Color(0.9, 0.9, 0.88), 0.95))
	MeshFactory.box(self, Vector3(0.3, 0.18, 0.3), Vector3(-5.2, 1.32, 2.1), MeshFactory.material(Color(0.9, 0.9, 0.88), 0.95))
	# Klima
	MeshFactory.box(self, Vector3(1.4, 0.4, 0.32), Vector3(0.0, 3.05, -4.5), MeshFactory.material(Color(0.9, 0.91, 0.92), 0.7))

func _build_ceiling_lights() -> void:
	var panel := MeshFactory.emissive(Color(0.95, 0.97, 1.0), 1.4)
	for x in [-3.4, 0.0, 3.4]:
		MeshFactory.box(self, Vector3(2.2, 0.08, 0.55), Vector3(x, 3.28, -1.6), panel)
		MeshFactory.box(self, Vector3(2.2, 0.08, 0.55), Vector3(x, 3.28, 1.8), panel)
	for pos in [Vector3(-2.6, 2.95, 0.0), Vector3(2.6, 2.95, 0.0), Vector3(0.0, 2.9, 3.6)]:
		var light := OmniLight3D.new()
		light.position = pos
		light.light_energy = 1.15
		light.omni_range = 10.0
		light.light_color = Color(0.98, 0.97, 0.94)
		light.shadow_enabled = false
		add_child(light)
		interior_lights.append(light)

# ---------------------------------------------------------------- komşular

func _build_neighbours() -> void:
	# Sol bina
	var left := MeshFactory.static_box(self, Vector3(9.0, 7.5, 14.0), Vector3(-16.5, 3.75, 0.0), MeshFactory.material(Color(0.72, 0.68, 0.6), 0.92))
	_window_grid(left, Vector3(4.55, 0.0, 0.0), 3, 3, Vector3(0.06, 1.1, 2.2), true)
	# Sağ bina
	var right := MeshFactory.static_box(self, Vector3(9.0, 9.5, 14.0), Vector3(16.5, 4.75, 0.0), MeshFactory.material(Color(0.6, 0.66, 0.72), 0.9))
	_window_grid(right, Vector3(-4.55, 0.0, 0.0), 3, 4, Vector3(0.06, 1.2, 2.2), true)
	# Yolun karşısındaki binalar
	var specs := [
		{"pos": Vector3(-16.0, 0.0, WorldLayout.OPPOSITE_BUILDING_Z), "size": Vector3(13.0, 11.0, 9.0), "color": Color(0.66, 0.62, 0.58)},
		{"pos": Vector3(0.0, 0.0, WorldLayout.OPPOSITE_BUILDING_Z + 1.5), "size": Vector3(11.0, 15.0, 9.0), "color": Color(0.55, 0.6, 0.66)},
		{"pos": Vector3(15.5, 0.0, WorldLayout.OPPOSITE_BUILDING_Z), "size": Vector3(12.0, 9.0, 9.0), "color": Color(0.7, 0.66, 0.62)},
	]
	for spec in specs:
		var size: Vector3 = spec["size"]
		var pos: Vector3 = spec["pos"]
		var body := MeshFactory.static_box(self, size, pos + Vector3(0.0, size.y * 0.5, 0.0),
			MeshFactory.patterned(spec["color"], "concrete", 4.0, 0.92))
		_window_grid(body, Vector3(0.0, 0.0, -size.z * 0.5), 4, maxi(2, int(size.y / 3.0)), Vector3(2.2, 1.2, 0.06), false)
		# Zemin kat vitrini + tente
		MeshFactory.box(body, Vector3(size.x * 0.92, 2.4, 0.12), Vector3(0.0, -size.y * 0.5 + 1.3, -size.z * 0.5 - 0.05),
			MeshFactory.material(Color(0.16, 0.18, 0.22), 0.4, 0.2))
		MeshFactory.box(body, Vector3(size.x * 0.96, 0.16, 0.9), Vector3(0.0, -size.y * 0.5 + 2.65, -size.z * 0.5 - 0.42),
			MeshFactory.material(Color(0.62, 0.24, 0.2), 0.8))
		MeshFactory.box(body, Vector3(size.x, 0.3, 0.2), Vector3(0.0, size.y * 0.5 - 0.2, -size.z * 0.5 - 0.08),
			MeshFactory.material(Color(0.35, 0.37, 0.4), 0.85))

func _window_grid(body: StaticBody3D, offset: Vector3, cols: int, rows: int, spacing: Vector3, on_x_axis: bool) -> void:
	var glass := MeshFactory.emissive(Color(0.35, 0.5, 0.65), 0.55)
	var start_x := -float(cols - 1) * spacing.x * 0.5
	var start_y := -float(rows - 1) * spacing.y * 0.5
	for c in range(cols):
		for r in range(rows):
			var local := Vector3(start_x + float(c) * spacing.x, start_y + float(r) * spacing.y + 1.2, 0.0)
			var size := Vector3(1.1, 1.0, spacing.z)
			if on_x_axis:
				size = Vector3(spacing.z, 1.0, 1.1)
				local = Vector3(0.0, local.y, start_x + float(c) * spacing.x)
			MeshFactory.box(body, size, offset + local, glass)

# ---------------------------------------------------------------- bölge

func _build_gym_zone() -> void:
	gym_area = Area3D.new()
	gym_area.name = "GymZone"
	gym_area.position = Vector3(0.0, 1.5, 0.0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(WorldLayout.GYM_SIZE.x - 0.6, 3.0, WorldLayout.GYM_SIZE.y - 0.6)
	shape.shape = box
	gym_area.add_child(shape)
	gym_area.monitoring = true
	add_child(gym_area)

## Gün içi aydınlatma: sabah/akşam sıcak ve loş, öğlen parlak.
func _on_time_changed(_day: int, hour: float) -> void:
	if sun == null or environment_node == null:
		return
	var span := maxf(0.01, float(Balance.CLOSE_HOUR) - float(Balance.OPEN_HOUR))
	var t := clampf((hour - float(Balance.OPEN_HOUR)) / span, 0.0, 1.0)
	var noon := sin(t * PI)
	sun.light_energy = lerpf(0.4, 1.15, noon)
	sun.light_color = Color(1.0, 0.7, 0.46).lerp(Color(1.0, 0.97, 0.92), noon)
	sun.rotation_degrees.x = lerpf(-18.0, -72.0, t)
	sun.rotation_degrees.y = lerpf(-70.0, -25.0, t)
	var env := environment_node.environment
	env.ambient_light_energy = lerpf(0.26, 0.52, noon)
	env.fog_light_color = Color(0.86, 0.66, 0.52).lerp(Color(0.72, 0.79, 0.9), noon)
	env.fog_density = lerpf(0.008, 0.005, noon)
