class_name MeshFactory
extends RefCounted
## Prosedürel 3D varlık üreticisi. Tüm modeller ilkel (primitive) mesh'lerden
## kodla üretilir; harici dosya/ağ gerekmez, bu yüzden çevrimdışı ve hafiftir.
## NOT: Bunlar geçici (placeholder) varlıklardır; nihai sanat varlıkları sonradan eklenir.

static var _material_cache: Dictionary = {}

static func material(color: Color, roughness: float = 0.75, metallic: float = 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f" % [color.to_html(), roughness, metallic]
	if _material_cache.has(key):
		return _material_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = clampf(roughness, 0.0, 1.0)
	mat.metallic = clampf(metallic, 0.0, 1.0)
	_material_cache[key] = mat
	return mat

static func emissive(color: Color, energy: float = 1.6) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.9
	return mat

static func glass(color: Color = Color(0.55, 0.72, 0.85, 0.28)) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.05
	mat.metallic = 0.35
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

static func ghost_material(valid: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.25, 1.0, 0.45, 0.45) if valid else Color(1.0, 0.25, 0.25, 0.45)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

static func add_mesh(parent: Node, mesh: Mesh, pos: Vector3, mat: Material, rot_y_deg: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	if rot_y_deg != 0.0:
		mi.rotation_degrees.y = rot_y_deg
	if mat != null:
		mi.material_override = mat
	parent.add_child(mi)
	return mi

static var _mesh_cache: Dictionary = {}

static func box(parent: Node, size: Vector3, pos: Vector3, mat: Material, rot_y_deg: float = 0.0) -> MeshInstance3D:
	var key := "box|%.3f|%.3f|%.3f" % [size.x, size.y, size.z]
	if not _mesh_cache.has(key):
		var mesh := BoxMesh.new()
		mesh.size = size
		_mesh_cache[key] = mesh
	return add_mesh(parent, _mesh_cache[key], pos, mat, rot_y_deg)

static func cylinder(parent: Node, radius: float, height: float, pos: Vector3, mat: Material, segments: int = 12) -> MeshInstance3D:
	var key := "cyl|%.3f|%.3f|%d" % [radius, height, segments]
	if not _mesh_cache.has(key):
		var mesh := CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = radius
		mesh.height = height
		mesh.radial_segments = segments
		mesh.rings = 1
		_mesh_cache[key] = mesh
	return add_mesh(parent, _mesh_cache[key], pos, mat)

static func cone(parent: Node, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.02
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	return add_mesh(parent, mesh, pos, mat)

static func sphere(parent: Node, radius: float, pos: Vector3, mat: Material, segments: int = 12) -> MeshInstance3D:
	var key := "sph|%.3f|%d" % [radius, segments]
	if not _mesh_cache.has(key):
		var mesh := SphereMesh.new()
		mesh.radius = radius
		mesh.height = radius * 2.0
		mesh.radial_segments = segments
		mesh.rings = maxi(4, segments / 2)
		_mesh_cache[key] = mesh
	return add_mesh(parent, _mesh_cache[key], pos, mat)

static func capsule(parent: Node, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 4
	return add_mesh(parent, mesh, pos, mat)

static func plane(parent: Node, size: Vector2, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = size
	var mi := add_mesh(parent, mesh, pos, mat)
	mi.rotation_degrees = rot_deg
	return mi

static func torus(parent: Node, inner: float, outer: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	var mi := add_mesh(parent, mesh, pos, mat)
	mi.rotation_degrees = rot_deg
	return mi

## Görsel + çarpışma birlikte: statik gövde döndürür.
static func static_box(parent: Node, size: Vector3, pos: Vector3, mat: Material, rot_y_deg: float = 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	if rot_y_deg != 0.0:
		body.rotation_degrees.y = rot_y_deg
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	body.add_child(shape)
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if mat != null:
		mi.material_override = mat
	body.add_child(mi)
	parent.add_child(body)
	return body

static func collision_only(parent: Node, size: Vector3, pos: Vector3, rot_y_deg: float = 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	if rot_y_deg != 0.0:
		body.rotation_degrees.y = rot_y_deg
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	body.add_child(shape)
	parent.add_child(body)
	return body

static func label3d(parent: Node, text: String, pos: Vector3, font_size: int = 48, color: Color = Color.WHITE, billboard: bool = false) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.pixel_size = 0.004
	label.modulate = color
	label.outline_size = 8
	label.outline_modulate = Color(0.05, 0.05, 0.08, 0.9)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED if billboard else BaseMaterial3D.BILLBOARD_DISABLED
	label.position = pos
	parent.add_child(label)
	return label

static var _texture_cache: Dictionary = {}

## Prosedürel doku üretir (harici dosya yok). Türler: "checker", "asphalt", "tiles", "wood", "concrete".
static func pattern_texture(kind: String, size: int = 64) -> ImageTexture:
	var key := "%s|%d" % [kind, size]
	if _texture_cache.has(key):
		return _texture_cache[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in range(size):
		for x in range(size):
			var c := _pattern_color(kind, x, y, size)
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	_texture_cache[key] = tex
	return tex

static func _pattern_color(kind: String, x: int, y: int, size: int) -> Color:
	var noise := 0.94 + 0.06 * float((x * 31 + y * 17) % 11) / 10.0
	match kind:
		"checker":
			var cell := size / 4
			var odd := ((x / cell) + (y / cell)) % 2 == 0
			var base := 0.13 if odd else 0.17
			return Color(base * noise, base * noise, (base + 0.015) * noise)
		"asphalt":
			var v := 0.145 * noise + 0.02 * float((x * 7 + y * 13) % 5) / 5.0
			return Color(v, v * 1.02, v * 1.06)
		"tiles":
			var tile := size / 2
			var line := (x % tile < 2) or (y % tile < 2)
			var b := 0.62 if line else 0.78
			return Color(b * noise, b * noise, (b + 0.01) * noise)
		"wood":
			var grain := 0.42 + 0.05 * sin(float(x) * 0.5 + float(y) * 0.08)
			return Color(grain * noise, grain * 0.72 * noise, grain * 0.48 * noise)
		"concrete":
			var v := 0.52 * noise
			return Color(v, v * 1.01, v * 1.03)
	return Color(0.5, 0.5, 0.5)

## Dokulu yüzey malzemesi (zemin/duvar). uv_scale döşeme sıklığını belirler.
static func patterned(color: Color, kind: String, uv_scale: float = 4.0, roughness: float = 0.85) -> StandardMaterial3D:
	var key := "%s|%s|%.2f|%.2f" % [color.to_html(), kind, uv_scale, roughness]
	if _material_cache.has(key):
		return _material_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.albedo_texture = pattern_texture(kind)
	mat.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	mat.roughness = clampf(roughness, 0.0, 1.0)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_material_cache[key] = mat
	return mat
