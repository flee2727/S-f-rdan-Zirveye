class_name MeshMerger
extends RefCounted
## Statik geometriyi malzemeye göre birleştirir: çok sayıda küçük mesh yerine
## malzeme başına tek mesh kalır, çizim çağrısı sayısı düşer (mobil performans).
## Güvenlik kuralları: script'li düğümlerin altındaki mesh'ler, iskelet parçaları ve
## "no_merge" etiketli düğümler birleştirilmez; çarpışma gövdeleri (StaticBody3D) korunur.

const NO_MERGE := "no_merge"

## root altındaki statik mesh'leri birleştirir. Dönen sözlük: kaynak/çıkan mesh sayıları.
static func merge_static(root: Node) -> Dictionary:
	var groups: Dictionary = {}
	var originals: Array[MeshInstance3D] = []
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if not _is_mergeable(mi, root):
			continue
		var mat := _material_of(mi)
		if mat == null:
			continue
		var key := mat.get_instance_id()
		if not groups.has(key):
			groups[key] = {"material": mat, "items": []}
		groups[key]["items"].append(mi)
		originals.append(mi)

	var created := 0
	for key in groups.keys():
		var group: Dictionary = groups[key]
		var items: Array = group["items"]
		if items.size() < 2:
			continue
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var cast_shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for mi in items:
			var xform := _relative_xform(mi, root)
			tool.append_from(mi.mesh, 0, xform)
			cast_shadow = mi.cast_shadow
		var mesh := tool.commit()
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		var merged := MeshInstance3D.new()
		merged.name = "Merged_%d" % created
		merged.mesh = mesh
		merged.material_override = group["material"]
		merged.cast_shadow = cast_shadow
		merged.set_meta("merged", items.size())
		root.add_child(merged)
		created += 1
		for mi in items:
			mi.get_parent().remove_child(mi)
			mi.queue_free()

	var remaining := root.find_children("*", "MeshInstance3D", true, false).size()
	return {
		"source": originals.size(),
		"groups": created,
		"remaining": remaining,
	}

static func _is_mergeable(mi: MeshInstance3D, root: Node) -> bool:
	if mi.mesh == null or not (mi.mesh is PrimitiveMesh):
		return false
	if mi.has_meta(NO_MERGE) or mi.material_override == null:
		return false
	if mi.get_child_count() > 0:
		return false
	var node: Node = mi
	while node != null and node != root:
		if node is Skeleton3D or node is BoneAttachment3D:
			return false
		if node.has_meta(NO_MERGE):
			return false
		if node.get_script() != null:
			return false
		node = node.get_parent()
	return node == root

static func _material_of(mi: MeshInstance3D) -> Material:
	return mi.material_override

static func _relative_xform(node: Node3D, root: Node) -> Transform3D:
	var xform := Transform3D()
	var current: Node = node
	while current != null and current != root:
		if current is Node3D:
			xform = (current as Node3D).transform * xform
		current = current.get_parent()
	return xform
