class_name ItemMeshes
extends RefCounted
## Items are put together from many small models (a roulette table from over a hundred
## parts), each one drawn on its own. Here the parts that never move become one mesh per
## material, built once per kind of item and shared by all of them. What moves or changes
## (a wheel, reels, a character) stays as it was.

const LOD_MIN_TRIANGLES := 400

## what was merged -> [[mesh, cast_shadow], ...]
static var _built := {}


## Merges the still parts under `root` (a freshly built object, or a part of it that
## turns as a whole, like a wheel). `key` names what is built; `moving`: nodes that must
## stay, with everything below them.
static func merge(root: Node3D, key: String, moving: Array[Node]) -> void:
	var still: Array[MeshInstance3D] = []
	_collect(root, moving, still)
	if still.size() < 2:
		return
	if not _built.has(key):
		_built[key] = _build(root, still)
	for mi in still:
		mi.free()
	_prune(root, moving)
	for entry: Array in _built[key]:
		var merged := MeshInstance3D.new()
		merged.mesh = entry[0]
		merged.cast_shadow = entry[1]
		root.add_child(merged)


static func _collect(node: Node, moving: Array[Node], out: Array[MeshInstance3D]) -> void:
	for child in node.get_children():
		if child in moving or (child is Node3D and not (child as Node3D).visible):
			continue
		if child is MeshInstance3D and _can_merge(child as MeshInstance3D):
			out.append(child)
		_collect(child, moving, out)


## Skinned parts move, and a part with a material of its own for each copy changes (reels).
static func _can_merge(mi: MeshInstance3D) -> bool:
	if mi.mesh == null or mi.skin != null or mi.get_child_count() > 0:
		return false
	for s in mi.mesh.get_surface_count():
		if mi.get_surface_override_material(s) != null:
			return false
	return true


## Takes away the groups left empty.
static func _prune(node: Node, moving: Array[Node]) -> void:
	for child in node.get_children():
		if child in moving:
			continue
		_prune(child, moving)
		if child.get_child_count() == 0 and child.get_class() == "Node3D":
			child.free()


## SurfaceTool drops a surface without indices when others have them: gives it some first.
static func _append(st: SurfaceTool, mesh: Mesh, s: int, xform: Transform3D) -> void:
	if (mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_INDEX) != 0:
		st.append_from(mesh, s, xform)
		return
	var indexed := SurfaceTool.new()
	indexed.create_from(mesh, s)
	indexed.index()
	st.append_from(indexed.commit(), 0, xform)


static func _build(root: Node3D, still: Array[MeshInstance3D]) -> Array:
	# cast_shadow -> material -> SurfaceTool
	var by_shadow := {}
	for mi in still:
		var to_root := Transform3D.IDENTITY
		var n: Node = mi
		while n != root:
			to_root = (n as Node3D).transform * to_root
			n = n.get_parent()
		var tools: Dictionary = by_shadow.get_or_add(int(mi.cast_shadow), {})
		for s in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var mat := mi.get_active_material(s)
			if not tools.has(mat):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[mat] = st
			_append(tools[mat], mi.mesh, s, to_root)
	var out := []
	for shadow: int in by_shadow:
		var importer := ImporterMesh.new()
		var triangles := 0
		var tools: Dictionary = by_shadow[shadow]
		for mat: Variant in tools:
			var arrays: Array = (tools[mat] as SurfaceTool).commit_to_arrays()
			var indices: Variant = arrays[Mesh.ARRAY_INDEX]
			triangles += (indices as PackedInt32Array).size() / 3 if indices != null else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
			importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, mat)
		if triangles >= LOD_MIN_TRIANGLES:
			importer.generate_lods(25.0, 60.0, [])
		out.append([importer.get_mesh(), shadow])
	return out
