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

static func box(parent: Node, size: Vector3, pos: Vector3, mat: Material, rot_y_deg: float = 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return add_mesh(parent, mesh, pos, mat, rot_y_deg)

static func cylinder(parent: Node, radius: float, height: float, pos: Vector3, mat: Material, segments: int = 12) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	return add_mesh(parent, mesh, pos, mat)

static func cone(parent: Node, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.02
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	return add_mesh(parent, mesh, pos, mat)

static func sphere(parent: Node, radius: float, pos: Vector3, mat: Material, segments: int = 12) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = maxi(4, segments / 2)
	return add_mesh(parent, mesh, pos, mat)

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
