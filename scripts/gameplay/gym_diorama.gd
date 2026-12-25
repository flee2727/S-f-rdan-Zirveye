extends Node3D
## Yönetim modu dioraması: salonun sabit izometrik görünümü. İnsan yoktur; ekipmanlar,
## bakım durumları ve doluluk göstergeleri çizilir. Tüm geometri kodla üretilir (geçici varlık).

const ROOM_SIZE := Vector2(12.0, 9.5)
const SLOT_COLUMNS := 4
const SLOT_SPACING := Vector2(2.35, 2.15)
const SLOT_ORIGIN := Vector3(-3.5, 0.0, -2.35)

var _equipment_root: Node3D
var _camera: Camera3D
var _board: Label3D
var _time := 0.0

func _ready() -> void:
	_build_room()
	_equipment_root = Node3D.new()
	_equipment_root.name = "Ekipman"
	add_child(_equipment_root)
	_build_lights()
	_build_camera()
	refresh()

func refresh() -> void:
	if _equipment_root == null:
		return
	for child in _equipment_root.get_children():
		child.queue_free()
	var index := 0
	for item in Gym.installed:
		_equipment_root.add_child(_build_equipment(String(item["type"]), float(item["condition"]), index))
		index += 1
	if _board != null:
		_board.text = "GÜN %d\nÜYE %d / %d\nMEMNUNİYET %d" % [
			Clock.day, Members.active_count(), Members.capacity(), int(round(Members.satisfaction())),
		]

func _slot_position(index: int) -> Vector3:
	var column := index % SLOT_COLUMNS
	var row := index / SLOT_COLUMNS
	return SLOT_ORIGIN + Vector3(column * SLOT_SPACING.x, 0.0, row * SLOT_SPACING.y)

func _build_room() -> void:
	var half := ROOM_SIZE * 0.5

	var floor_node := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = ROOM_SIZE
	floor_node.mesh = floor_mesh
	floor_node.material_override = _mat(Color(0.18, 0.19, 0.21), 0.85)
	add_child(floor_node)

	var line_mat := _mat(Color(0.95, 0.36, 0.26), 0.6)
	for i in range(3):
		var line := MeshInstance3D.new()
		var line_mesh := BoxMesh.new()
		line_mesh.size = Vector3(ROOM_SIZE.x - 0.6, 0.01, 0.06)
		line.mesh = line_mesh
		line.material_override = line_mat
		line.position = Vector3(0.0, 0.006, -1.9 + i * 2.6)
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(line)

	var wall_mat := _mat(Color(0.86, 0.87, 0.88), 0.9)
	_add_box(Vector3(ROOM_SIZE.x, 3.6, 0.2), Vector3(0.0, 1.8, -half.y), wall_mat)
	_add_box(Vector3(0.2, 3.6, ROOM_SIZE.y), Vector3(-half.x, 1.8, 0.0), wall_mat)

	var accent_mat := _mat(Color(0.95, 0.36, 0.26), 0.55)
	_add_box(Vector3(ROOM_SIZE.x, 0.14, 0.22), Vector3(0.0, 2.75, -half.y + 0.02), accent_mat)
	_add_box(Vector3(0.22, 0.14, ROOM_SIZE.y), Vector3(-half.x + 0.02, 2.75, 0.0), accent_mat)

	var logo := Label3D.new()
	logo.text = "SIFIRDAN ZİRVEYE"
	logo.font_size = 96
	logo.pixel_size = 0.0055
	logo.modulate = Color(0.22, 0.24, 0.28)
	logo.outline_size = 0
	logo.position = Vector3(0.0, 3.05, -half.y + 0.12)
	add_child(logo)

	var window_mat := _mat(Color(0.62, 0.78, 0.92), 0.15, true)
	for i in range(2):
		_add_box(Vector3(2.6, 1.7, 0.08), Vector3(-4.2 + i * 2.85, 1.75, -half.y + 0.14), window_mat)

	_board = Label3D.new()
	_board.font_size = 64
	_board.pixel_size = 0.004
	_board.modulate = Color(0.16, 0.18, 0.22)
	_board.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_board.position = Vector3(2.1, 1.95, -half.y + 0.14)
	add_child(_board)

	var mirror := _mat(Color(0.78, 0.84, 0.9), 0.1, true)
	_add_box(Vector3(0.06, 2.0, 4.4), Vector3(-half.x + 0.12, 1.55, 1.3), mirror)

	var desk_mat := _mat(Color(0.24, 0.26, 0.3), 0.65)
	_add_box(Vector3(2.6, 1.0, 0.75), Vector3(3.9, 0.5, -half.y + 1.3), desk_mat)
	_add_box(Vector3(2.7, 0.07, 0.85), Vector3(3.9, 1.03, -half.y + 1.3), accent_mat)
	_add_box(Vector3(0.8, 0.5, 0.05), Vector3(3.5, 1.35, -half.y + 1.05), _mat(Color(0.1, 0.12, 0.15), 0.4))

	var bench_mat := _mat(Color(0.34, 0.36, 0.4), 0.7)
	_add_box(Vector3(0.55, 0.42, 2.0), Vector3(half.x - 0.6, 0.21, half.y - 2.2), bench_mat)
	_add_box(Vector3(0.6, 0.08, 2.1), Vector3(half.x - 0.6, 0.45, half.y - 2.2), accent_mat)

	var pot_mat := _mat(Color(0.42, 0.3, 0.22), 0.85)
	var leaf_mat := _mat(Color(0.26, 0.52, 0.33), 0.85)
	for pos in [Vector3(-half.x + 0.7, 0.0, -half.y + 0.9), Vector3(half.x - 0.8, 0.0, -half.y + 0.9),
			Vector3(half.x - 0.8, 0.0, half.y - 0.8)]:
		_add_cylinder(0.3, 0.45, pos + Vector3(0.0, 0.22, 0.0), pot_mat)
		var leaves := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.48
		sphere.height = 1.15
		leaves.mesh = sphere
		leaves.material_override = leaf_mat
		leaves.position = pos + Vector3(0.0, 0.95, 0.0)
		add_child(leaves)

func _build_lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.35
	sun.light_color = Color(1.0, 0.97, 0.92)
	sun.rotation_degrees = Vector3(-74.0, -22.0, 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)

	var lamp_mat := _mat(Color(1.0, 0.97, 0.9), 0.2)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.95, 0.85)
	lamp_mat.emission_energy_multiplier = 1.6
	for i in range(2):
		for j in range(2):
			var panel := MeshInstance3D.new()
			var panel_mesh := BoxMesh.new()
			panel_mesh.size = Vector3(1.8, 0.06, 0.5)
			panel.mesh = panel_mesh
			panel.material_override = lamp_mat
			panel.position = Vector3(-2.6 + i * 5.2, 3.5, -1.6 + j * 3.2)
			panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(panel)
			var lamp := OmniLight3D.new()
			lamp.light_energy = 0.7
			lamp.omni_range = 8.0
			lamp.light_color = Color(1.0, 0.95, 0.88)
			lamp.position = panel.position - Vector3(0.0, 0.15, 0.0)
			add_child(lamp)

func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.fov = 46.0
	_camera.position = Vector3(0.5, 3.9, 6.6)
	add_child(_camera)
	_update_camera()

func _update_camera() -> void:
	if _camera == null:
		return
	_camera.look_at(Vector3(0.1, 0.95, -2.1), Vector3.UP)

func _process(delta: float) -> void:
	_time += delta
	if _camera == null:
		return
	var sway := sin(_time * 0.18) * 0.5
	_camera.position = Vector3(0.5 + sway, 3.9 + sin(_time * 0.26) * 0.07, 6.6)
	_update_camera()

func _build_equipment(type: String, condition: float, index: int) -> Node3D:
	var root := Node3D.new()
	var data := Balance.equipment_data(type)
	var base_color: Color = data.get("color", Color(0.2, 0.22, 0.26))
	var accent: Color = data.get("accent", Color(0.95, 0.36, 0.26))
	var size: Vector2 = data.get("size", Vector2(1.0, 1.6))
	var condition_ratio := clampf(condition / Balance.CONDITION_MAX, 0.0, 1.0)
	var worn := base_color.lerp(Color(0.45, 0.33, 0.26), (1.0 - condition_ratio) * 0.8)

	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	var body_size := Vector3(size.x * 0.85, 0.8, size.y * 0.72)
	if type == "dumbbell_rack":
		body_size = Vector3(size.x * 0.8, 0.16, 0.55)
	elif type == "bench":
		body_size = Vector3(size.x * 0.7, 0.22, 0.6)
	box.size = body_size
	body.mesh = box
	body.material_override = _mat(worn, 0.5)
	body.position = Vector3(0.0, 0.42 if type != "dumbbell_rack" else 0.12, 0.0)
	root.add_child(body)

	var trim := MeshInstance3D.new()
	var trim_mesh := BoxMesh.new()
	trim_mesh.size = Vector3(size.x * 0.9, 0.1, size.y * 0.78)
	trim.mesh = trim_mesh
	trim.material_override = _mat(accent, 0.35)
	trim.position = Vector3(0.0, 0.86 if type != "dumbbell_rack" else 0.2, 0.0)
	root.add_child(trim)

	var steel := _mat(Color(0.78, 0.81, 0.85), 0.28)
	if type == "treadmill" or type == "bike":
		_add_part(root, Vector3(0.07, 1.0, 0.07), Vector3(0.0, 1.3, -size.y * 0.3), steel)
		_add_part(root, Vector3(0.52, 0.28, 0.07), Vector3(0.0, 1.82, -size.y * 0.3), _mat(Color(0.1, 0.12, 0.15), 0.3))
		_add_part(root, Vector3(size.x * 0.7, 0.05, size.y * 0.5), Vector3(0.0, 0.84, 0.0), _mat(Color(0.12, 0.13, 0.16), 0.4))
	elif type == "bench":
		_add_part(root, Vector3(size.x * 0.8, 0.16, 0.42), Vector3(0.0, 0.95, 0.0), _mat(Color(0.12, 0.13, 0.16), 0.45))
		for side in [-1.0, 1.0]:
			_add_part(root, Vector3(0.09, 1.5, 0.09), Vector3(side * size.x * 0.35, 0.75, 0.0), steel)
		_add_part(root, Vector3(size.x * 0.85, 0.05, 0.05), Vector3(0.0, 1.5, 0.0), steel)
		for side in [-1.0, 1.0]:
			var plate := MeshInstance3D.new()
			var plate_mesh := CylinderMesh.new()
			plate_mesh.top_radius = 0.26
			plate_mesh.bottom_radius = 0.26
			plate_mesh.height = 0.07
			plate.mesh = plate_mesh
			plate.material_override = _mat(Color(0.18, 0.19, 0.22), 0.45)
			plate.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			plate.position = Vector3(side * size.x * 0.33, 1.5, 0.0)
			root.add_child(plate)
	elif type == "dumbbell_rack":
		for i in range(3):
			_add_part(root, Vector3(0.62, 0.1, 0.1), Vector3(0.0, 0.4 + i * 0.24, 0.0), _mat(Color(0.2, 0.21, 0.24), 0.4))
			_add_part(root, Vector3(0.1, 0.16, 0.16), Vector3(-0.3, 0.4 + i * 0.24, 0.0), steel)
			_add_part(root, Vector3(0.1, 0.16, 0.16), Vector3(0.3, 0.4 + i * 0.24, 0.0), steel)
	elif type == "cable" or type == "smith":
		for side in [-1.0, 1.0]:
			_add_part(root, Vector3(0.12, 2.1, 0.12), Vector3(side * size.x * 0.38, 1.05, 0.0), steel)
		_add_part(root, Vector3(size.x * 0.9, 0.1, 0.12), Vector3(0.0, 2.1, 0.0), steel)
		_add_part(root, Vector3(size.x * 0.55, 0.06, 0.06), Vector3(0.0, 1.55, 0.0), _mat(Color(0.2, 0.21, 0.24), 0.4))

	var label := Label3D.new()
	label.text = "%s\n%d%%" % [_short_name(String(data.get("name", type))), int(round(condition))]
	label.font_size = 44
	label.pixel_size = 0.0058
	label.line_spacing = -8.0
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.outline_size = 12
	label.no_depth_test = true
	label.render_priority = 2
	label.modulate = UITheme.OK if condition > 50.0 else (UITheme.ACCENT if condition > 20.0 else UITheme.BAD)
	label.position = Vector3(0.0, 1.7, size.y * 0.5 + 0.45)
	root.add_child(label)

	root.position = _slot_position(index)
	root.scale = Vector3.ONE * 1.22
	return root

func _short_name(name: String) -> String:
	var words := name.split(" ", false)
	if words.size() >= 2:
		return String(words[0])
	return name

func _add_part(root: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	node.mesh = box
	node.material_override = material
	node.position = pos
	root.add_child(node)
	return node

func _add_box(size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	node.mesh = box
	node.material_override = material
	node.position = pos
	add_child(node)
	return node

func _add_cylinder(radius: float, height: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius * 0.78
	cyl.height = height
	node.mesh = cyl
	node.material_override = material
	node.position = pos
	add_child(node)
	return node

func _mat(color: Color, roughness: float = 0.8, transparent: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	if transparent:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color.a = 0.5
		material.metallic = 0.5
	return material
