class_name InteriorDecorator
extends RefCounted
## Bina içlerini zenginleştirir (Aşama 4.5): tezgâh, raf, bitki, halı, saat,
## tablo, sandalye ve binaya özel eşyalar. Tüm geometri prosedüreldir.

static func decorate(parent: Node3D, id: String, center: Vector3, half_w: float, half_d: float, accent: Color) -> void:
	_ceiling_lights(parent, center, half_w, half_d)
	_counter(parent, center, half_w, half_d, accent)
	_shelving(parent, center, half_w, half_d)
	_rug_and_chairs(parent, center, half_w, half_d)
	_plants(parent, center, half_w, half_d)
	_wall_decor(parent, center, half_w, half_d, accent)
	match id:
		"insaat": _insaat_extras(parent, center, half_w, half_d)
		"garaj": _garaj_extras(parent, center, half_w, half_d)
		"galeri": _galeri_extras(parent, center, half_w, half_d)
		"emlak": _emlak_extras(parent, center, half_w, half_d)

static func _ceiling_lights(parent: Node3D, center: Vector3, half_w: float, half_d: float) -> void:
	var panel_mat := MeshFactory.emissive(Color(1.0, 0.98, 0.9), 1.1)
	for i in range(2):
		var x := center.x - half_w * 0.45 + float(i) * half_w * 0.9
		MeshFactory.box(parent, Vector3(1.8, 0.06, 0.5), Vector3(x, WorldLayout.WALL_HEIGHT - 0.12, center.z), panel_mat)
	# Mobilde ucuz kalsın diye iki gölgesiz omni ışık: tavan ve giriş tarafı.
	for z_off in [-half_d * 0.45, half_d * 0.45]:
		var light := OmniLight3D.new()
		light.position = Vector3(center.x, WorldLayout.WALL_HEIGHT - 0.45, center.z + z_off)
		light.light_energy = 1.7
		light.omni_range = maxf(half_w, half_d) * 2.2
		light.omni_attenuation = 1.0
		light.light_color = Color(1.0, 0.97, 0.9)
		light.shadow_enabled = false
		parent.add_child(light)

static func _counter(parent: Node3D, center: Vector3, half_w: float, half_d: float, accent: Color) -> void:
	var body := MeshFactory.material(Color(0.28, 0.3, 0.34), 0.75)
	var top := MeshFactory.material(Color(0.86, 0.84, 0.78), 0.45)
	var counter_pos := center + Vector3(half_w - 1.6, 0.0, half_d - 2.4)
	MeshFactory.box(parent, Vector3(3.0, 1.0, 0.75), counter_pos + Vector3(0.0, 0.5, 0.0), body)
	MeshFactory.box(parent, Vector3(3.15, 0.08, 0.9), counter_pos + Vector3(0.0, 1.04, 0.0), top)
	MeshFactory.box(parent, Vector3(0.55, 0.42, 0.05), counter_pos + Vector3(0.0, 1.55, -0.35),
		MeshFactory.emissive(accent, 1.0))
	MeshFactory.box(parent, Vector3(0.4, 0.06, 0.28), counter_pos + Vector3(-0.7, 1.1, 0.0),
		MeshFactory.material(Color(0.12, 0.13, 0.16), 0.4))

static func _shelving(parent: Node3D, center: Vector3, half_w: float, half_d: float) -> void:
	var wood := MeshFactory.material(Color(0.45, 0.33, 0.22), 0.85)
	var shelf_x := center.x - half_w + 0.55
	for i in range(3):
		var y := 0.7 + float(i) * 0.65
		MeshFactory.box(parent, Vector3(0.5, 0.06, half_d * 1.1), Vector3(shelf_x, y, center.z), wood)
		for j in range(3):
			var color := Color.from_hsv(fmod(0.1 + float(i) * 0.22 + float(j) * 0.07, 1.0), 0.5, 0.85)
			MeshFactory.box(parent, Vector3(0.34, 0.34, 0.3),
				Vector3(shelf_x, y + 0.2, center.z - half_d * 0.35 + float(j) * half_d * 0.35),
				MeshFactory.material(color, 0.6))

static func _rug_and_chairs(parent: Node3D, center: Vector3, half_w: float, half_d: float) -> void:
	MeshFactory.box(parent, Vector3(half_w * 0.9, 0.02, half_d * 0.5), center + Vector3(-half_w * 0.15, 0.03, half_d * 0.1),
		MeshFactory.material(Color(0.2, 0.24, 0.3), 0.95))
	var seat := MeshFactory.material(Color(0.16, 0.18, 0.22), 0.8)
	for i in range(3):
		var chair := center + Vector3(-1.8 + float(i) * 1.8, 0.0, half_d * 0.25)
		MeshFactory.box(parent, Vector3(0.6, 0.1, 0.6), chair + Vector3(0.0, 0.46, 0.0), seat)
		MeshFactory.box(parent, Vector3(0.6, 0.6, 0.1), chair + Vector3(0.0, 0.78, -0.25), seat)
		for side in [-1.0, 1.0]:
			MeshFactory.box(parent, Vector3(0.06, 0.44, 0.06), chair + Vector3(side * 0.24, 0.22, 0.0), seat)

static func _plants(parent: Node3D, center: Vector3, half_w: float, half_d: float) -> void:
	var pot := MeshFactory.material(Color(0.5, 0.32, 0.24), 0.9)
	var leaf := MeshFactory.material(Color(0.22, 0.5, 0.28), 0.85)
	for corner in [Vector3(-1.0, 0.0, -1.0), Vector3(1.0, 0.0, -1.0)]:
		var base := center + Vector3(corner.x * (half_w - 0.8), 0.0, corner.z * (half_d - 0.8))
		MeshFactory.cylinder(parent, 0.28, 0.45, base + Vector3(0.0, 0.22, 0.0), pot, 10)
		MeshFactory.sphere(parent, 0.42, base + Vector3(0.0, 0.85, 0.0), leaf, 10)
		MeshFactory.sphere(parent, 0.28, base + Vector3(0.1, 1.15, 0.05), leaf, 8)

static func _wall_decor(parent: Node3D, center: Vector3, half_w: float, half_d: float, accent: Color) -> void:
	var back_z := center.z - half_d + 0.08
	MeshFactory.cylinder(parent, 0.32, 0.06, Vector3(center.x, 2.5, back_z), MeshFactory.material(Color(0.95, 0.95, 0.92), 0.5), 14).rotation_degrees.x = 90.0
	MeshFactory.box(parent, Vector3(0.03, 0.22, 0.02), Vector3(center.x, 2.56, back_z + 0.04),
		MeshFactory.material(Color(0.15, 0.15, 0.18), 0.6))
	for i in range(2):
		var x := center.x + 1.6 + float(i) * 1.1
		MeshFactory.box(parent, Vector3(0.9, 0.7, 0.05), Vector3(x, 2.1, back_z),
			MeshFactory.material(Color(0.12, 0.13, 0.16), 0.6))
		MeshFactory.box(parent, Vector3(0.74, 0.54, 0.03), Vector3(x, 2.1, back_z + 0.05),
			MeshFactory.material(accent.lerp(Color(0.9, 0.9, 0.9), 0.45), 0.8))

static func _insaat_extras(parent: Node3D, center: Vector3, half_w: float, half_d: float) -> void:
	var table := MeshFactory.material(Color(0.55, 0.42, 0.28), 0.8)
	var table_pos := center + Vector3(-half_w * 0.4, 0.0, half_d * 0.15)
	MeshFactory.box(parent, Vector3(2.4, 0.08, 1.3), table_pos + Vector3(0.0, 0.82, 0.0), table)
	for side in [-1.0, 1.0]:
		MeshFactory.box(parent, Vector3(0.1, 0.8, 0.1), table_pos + Vector3(side * 1.05, 0.4, 0.5), table)
		MeshFactory.box(parent, Vector3(0.1, 0.8, 0.1), table_pos + Vector3(side * 1.05, 0.4, -0.5), table)
	MeshFactory.box(parent, Vector3(0.9, 0.02, 0.6), table_pos + Vector3(-0.4, 0.87, 0.0),
		MeshFactory.material(Color(0.3, 0.5, 0.8), 0.9))
	MeshFactory.box(parent, Vector3(0.5, 0.3, 0.4), table_pos + Vector3(0.6, 1.02, 0.0),
		MeshFactory.material(Color(0.9, 0.75, 0.2), 0.7))
	for i in range(2):
		var helmet := center + Vector3(half_w * 0.5, 0.0, -half_d * 0.55 + float(i) * 0.7)
		MeshFactory.sphere(parent, 0.22, helmet + Vector3(0.0, 0.24, 0.0),
			MeshFactory.material(Color(0.95, 0.72, 0.15), 0.5), 10)

static func _garaj_extras(parent: Node3D, center: Vector3, half_w: float, half_d: float) -> void:
	var rubber := MeshFactory.material(Color(0.1, 0.1, 0.11), 0.9)
	for i in range(4):
		var tyre := MeshFactory.cylinder(parent, 0.42, 0.22,
			center + Vector3(-half_w + 1.1, 0.12 + float(i) * 0.22, -half_d + 1.0), rubber, 12)
		tyre.rotation_degrees.z = 0.0
	var tool_wall := MeshFactory.material(Color(0.55, 0.2, 0.18), 0.7)
	MeshFactory.box(parent, Vector3(2.2, 1.1, 0.06), center + Vector3(half_w - 1.5, 1.7, -half_d + 0.12), tool_wall)
	for i in range(5):
		MeshFactory.box(parent, Vector3(0.07, 0.45, 0.04),
			center + Vector3(half_w - 2.4 + float(i) * 0.45, 1.75, -half_d + 0.18),
			MeshFactory.material(Color(0.8, 0.82, 0.85), 0.4, 0.7))

static func _galeri_extras(parent: Node3D, center: Vector3, half_w: float, half_d: float) -> void:
	var colors := [Color(0.9, 0.4, 0.35), Color(0.35, 0.6, 0.85), Color(0.95, 0.8, 0.35)]
	for i in range(3):
		var spot := OmniLight3D.new()
		spot.position = center + Vector3(-2.2 + float(i) * 2.2, 3.0, -half_d * 0.4)
		spot.light_energy = 1.6
		spot.omni_range = 4.5
		spot.light_color = Color(1.0, 0.95, 0.85)
		parent.add_child(spot)
		MeshFactory.box(parent, Vector3(0.7, 1.1, 0.04),
			center + Vector3(-2.2 + float(i) * 2.2, 1.7, -half_d + 0.1), MeshFactory.material(colors[i], 0.7))
	MeshFactory.box(parent, Vector3(4.0, 0.1, 1.2), center + Vector3(0.0, 0.9, 0.6),
		MeshFactory.material(Color(0.9, 0.9, 0.88), 0.3, 0.2))

static func _emlak_extras(parent: Node3D, center: Vector3, half_w: float, half_d: float) -> void:
	var sofa := MeshFactory.material(Color(0.35, 0.22, 0.2), 0.85)
	var sofa_pos := center + Vector3(-half_w * 0.45, 0.0, half_d * 0.2)
	MeshFactory.box(parent, Vector3(2.0, 0.45, 0.85), sofa_pos + Vector3(0.0, 0.28, 0.0), sofa)
	MeshFactory.box(parent, Vector3(2.0, 0.55, 0.2), sofa_pos + Vector3(0.0, 0.62, -0.33), sofa)
	for side in [-1.0, 1.0]:
		MeshFactory.box(parent, Vector3(0.2, 0.5, 0.85), sofa_pos + Vector3(side * 0.9, 0.55, 0.0), sofa)
	MeshFactory.box(parent, Vector3(1.0, 0.06, 0.6), sofa_pos + Vector3(0.0, 0.44, 1.0),
		MeshFactory.material(Color(0.85, 0.83, 0.78), 0.4))
	MeshFactory.box(parent, Vector3(2.4, 1.2, 0.06), center + Vector3(0.0, 1.9, -half_d + 0.1),
		MeshFactory.material(Color(0.92, 0.92, 0.9), 0.6))
	for i in range(3):
		MeshFactory.box(parent, Vector3(0.5, 0.4, 0.03),
			center + Vector3(-0.7 + float(i) * 0.7, 2.0, -half_d + 0.16),
			MeshFactory.material(Color.from_hsv(0.55 - float(i) * 0.12, 0.4, 0.8), 0.7))

static func _garaj_spot(parent: Node3D, center: Vector3, half_w: float, half_d: float) -> void:
	MeshFactory.box(parent, Vector3(0.2, 0.2, 0.2), center, MeshFactory.material(Color(0.5, 0.5, 0.5), 0.5))
