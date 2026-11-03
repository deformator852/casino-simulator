class_name GuestBodies
extends RefCounted
## What guests look like, kept apart from what they do. A Visitor is logic only; while
## he is in view he borrows a body from here: a skeleton, an animation player and one
## mesh, handed back when he leaves the view, so a crowd costs only what can be seen.
##
## Each look's parts are merged into a single mesh with its detail levels, once. Clothes
## are colored per guest by instance uniforms, so everyone shares that mesh and material.
## Guests of a kind pick from a small wardrobe of such meshes, baked a few per frame.

## How many guests are drawn at once; the others in view just aren't shown.
const MAX_BODIES := 220
## Different meshes per kind and model (the colors vary per guest on top of them).
const WARDROBE := 5
## Work per frame on baking meshes and making bodies, so it never shows as a freeze.
const WORK_MS := 4
## Bodies made ahead of time per model, so guests coming into view don't wait.
const PREPARE := {"cc": 80, "36": 30, "75": 30}
## Seconds between pose updates; a big crowd on screen is small and can take fewer.
const ANIM_STEP := 1.0 / 30.0
const ANIM_STEP_CROWD := 1.0 / 15.0
const CROWD := 120
## Below 1 the simpler detail levels come sooner. People are drawn small here: nobody
## sees the difference, and each still has thousands of triangles to spare.
const LOD_BIAS := 0.2
## Slots of the shader's tints: a vertex's part is index / PART_SCALE in COLOR.r.
const SLOTS := ["top", "bottom", "shoes", "hair", "hat"]
const PART_SCALE := 8.0

const SHADER := """
shader_type spatial;
render_mode cull_back;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float own_roughness = 0.75;
instance uniform vec4 tint_top : source_color = vec4(0.0);
instance uniform vec4 tint_bottom : source_color = vec4(0.0);
instance uniform vec4 tint_shoes : source_color = vec4(0.0);
instance uniform vec4 tint_hair : source_color = vec4(0.0);
instance uniform vec4 tint_hat : source_color = vec4(0.0);
varying vec4 v_tint;
void vertex() {
	int part = int(round(COLOR.r * 8.0));
	v_tint = part == 1 ? tint_top : part == 2 ? tint_bottom : part == 3 ? tint_shoes
		: part == 4 ? tint_hair : part == 5 ? tint_hat : vec4(0.0);
}
void fragment() {
	vec3 t = texture(tex, UV).rgb;
	if (v_tint.a > 0.5) {
		// Mid grey keeps the tint as it is; lighter and darker texels shade it.
		ALBEDO = v_tint.rgb * clamp(0.45 + dot(t, vec3(0.299, 0.587, 0.114)) * 1.1, 0.35, 1.35);
		ROUGHNESS = 0.85;
	} else {
		ALBEDO = t;
		ROUGHNESS = own_roughness;
	}
}
"""


## A body lent to a guest.
class Body:
	var model_id := ""
	var root: Node3D
	var ap: AnimationPlayer
	var mesh: MeshInstance3D
	var face: MeshInstance3D  # null for models with the face in the mesh


var _rng := RandomNumberGenerator.new()
var _shader: Shader
var _materials := {}  # texture path -> material
var _models := {}  # model id -> model data, see _model()
var _meshes := {}  # model id + parts -> merged mesh
var _wardrobes := {}  # kind + model id -> [parts, ...]
var _free := {}  # model id -> [Body, ...]
var _bake_queue: Array = []  # [model id, parts], baked by work()
var _prepare_queue: Array[String] = []  # models to make a body of ahead of time
var in_use := 0


func _init() -> void:
	_rng.randomize()
	for kind: String in Visitor.KINDS:
		for id: String in _wardrobe_models(kind):
			for i in WARDROBE:
				_wardrobe_add(kind, id)
	for id: String in PREPARE:
		for i in int(PREPARE[id]):
			_prepare_queue.append(id)


func _wardrobe_models(kind: String) -> Dictionary:
	var ids := {}
	for id: String in Visitor.KINDS[kind].models:
		ids[id] = true
	return ids


## A new look for a guest of `kind` wearing model `model_id`: {parts, colors}.
func roll_look(model_id: String, kind: String) -> Dictionary:
	var list: Array = _wardrobes.get(kind + "|" + model_id, [])
	if list.is_empty():
		list = [_wardrobe_add(kind, model_id)]
	return {"model": model_id, "parts": list[_rng.randi_range(0, list.size() - 1)],
		"colors": Outfits.colors_for(kind, _rng)}


func _wardrobe_add(kind: String, model_id: String) -> Array:
	var key := kind + "|" + model_id
	if not _wardrobes.has(key):
		_wardrobes[key] = []
	var parts := _roll_parts(model_id, kind)
	var list: Array = _wardrobes[key]
	if parts not in list:
		list.append(parts)
		_bake_queue.append([model_id, parts])
	return parts


func _roll_parts(model_id: String, kind: String) -> Array:
	if model_id == CreativeGuest.ID:
		return CreativeGuest.pick_parts(kind, _rng)
	var hat := Outfits.wears_hat(kind, _rng)
	var parts: Array = []
	for part: String in _model(model_id).parts:
		if hat or Outfits.part_of(part) != "hat":
			parts.append(part)
	parts.sort()
	return parts


## Spends a few milliseconds on what is waiting: meshes first, then bodies ahead of time.
func work() -> void:
	var until := Time.get_ticks_msec() + WORK_MS
	while Time.get_ticks_msec() < until:
		if not _bake_queue.is_empty():
			var job: Array = _bake_queue.pop_back()
			_mesh(job[0], job[1])
		elif not _prepare_queue.is_empty():
			var id: String = _prepare_queue.pop_back()
			if not _free.has(id):
				_free[id] = []
			(_free[id] as Array).append(_make_body(id))
		else:
			return


## A body showing `look`, or null: all are in use, or it isn't baked yet and comes up
## next (asked again a moment later).
func acquire(look: Dictionary) -> Body:
	if in_use >= MAX_BODIES:
		return null
	var key := _mesh_key(look.model, look.parts)
	if not _meshes.has(key):
		_bake_queue.append([look.model, look.parts])
		return null
	var list: Array = _free.get(look.model, [])
	var body: Body = list.pop_back() if not list.is_empty() else _make_body(look.model)
	in_use += 1
	body.mesh.mesh = _meshes[key]
	for slot: String in SLOTS:
		body.mesh.set_instance_shader_parameter("tint_" + slot, look.colors.get(slot, Color(0, 0, 0, 0)))
	set_face(body, "usual")
	return body


func release(body: Body) -> void:
	in_use -= 1
	body.ap.stop()
	if not _free.has(body.model_id):
		_free[body.model_id] = []
	(_free[body.model_id] as Array).append(body)


func anim_step() -> float:
	return ANIM_STEP_CROWD if in_use > CROWD else ANIM_STEP


func set_face(body: Body, mood: String) -> void:
	if body.face:
		var want: String = {"usual": CreativeGuest.FACES[0], "happy": CreativeGuest.FACES[1], "angry": CreativeGuest.FACES[2]}.get(mood, CreativeGuest.FACES[0])
		body.face.mesh = _mesh(body.model_id, [want])


## Frees what isn't handed out; the game is closing.
func free_all() -> void:
	for id: String in _free:
		for b: Body in _free[id]:
			b.root.free()
	_free.clear()
	for id: String in _models:
		(_models[id].template as Node).free()
	_models.clear()


# --- models ---------------------------------------------------------------------

static func _path(model_id: String) -> String:
	return CreativeGuest.MODEL if model_id == CreativeGuest.ID else Catalog.CHAR_DIR + model_id + ".glb"


## Model data: `parts` (name -> surfaces with their arrays, ready to merge), `skin` (one
## for all parts), `eight` (8 weights per vertex), `template` (the bare body).
func _model(model_id: String) -> Dictionary:
	if _models.has(model_id):
		return _models[model_id]
	var root := (load(_path(model_id)) as PackedScene).instantiate() as Node3D
	if model_id == CreativeGuest.ID:
		var ap := CharUtil.get_player(root)
		for lib in ap.get_animation_library_list():
			ap.remove_animation_library(lib)
		ap.add_animation_library(&"", CreativeGuest.library())
	var skeleton := root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var parts_meshes := root.find_children("*", "MeshInstance3D", true, false)
	var eight := false
	for mi: MeshInstance3D in parts_meshes:
		for s in mi.mesh.get_surface_count():
			eight = eight or (mi.mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) != 0
	# Parts may bind the same bone differently: one skin with every distinct bind.
	var skin := Skin.new()
	var binds := {}
	var parts := {}
	for mi: MeshInstance3D in parts_meshes:
		var remap := PackedInt32Array()
		for i in mi.skin.get_bind_count():
			var bone: StringName = mi.skin.get_bind_name(i)
			var pose := mi.skin.get_bind_pose(i)
			var key := "%s|%s" % [bone, pose]
			if not binds.has(key):
				binds[key] = skin.get_bind_count()
				skin.add_named_bind(bone, pose)
			remap.append(binds[key])
		var surfaces := []
		for s in mi.mesh.get_surface_count():
			surfaces.append(_prepared_surface(mi, s, remap, eight))
		parts[String(mi.name)] = surfaces
	for mi: MeshInstance3D in parts_meshes:
		mi.free()
	_new_mesh_node(skeleton, skin, "Merged")
	if model_id == CreativeGuest.ID:
		_new_mesh_node(skeleton, skin, "Face")  # three faces to swap; see set_face()
	CharUtil.simple_shadow(root)
	# Copied as it is now, not as a new instance of the scene with all its parts.
	root.scene_file_path = ""
	for n: Node in root.find_children("*", "", true, false):
		n.owner = root
	_models[model_id] = {"template": root, "parts": parts, "skin": skin, "eight": eight}
	return _models[model_id]


func _new_mesh_node(skeleton: Skeleton3D, skin: Skin, node_name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.skin = skin
	mi.lod_bias = LOD_BIAS
	mi.skeleton = NodePath("..")
	skeleton.add_child(mi)
	return mi


## A surface's arrays with bones in the shared skin's order, widened to `eight` weights.
func _prepared_surface(mi: MeshInstance3D, s: int, remap: PackedInt32Array, eight: bool) -> Dictionary:
	var a: Array = mi.mesh.surface_get_arrays(s)
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var have := bones.size() / maxi(verts.size(), 1)
	var want := 8 if eight else 4
	var out_bones := PackedInt32Array()
	var out_weights := PackedFloat32Array()
	out_bones.resize(verts.size() * want)
	out_weights.resize(verts.size() * want)
	for v in verts.size():
		for k in have:
			out_bones[v * want + k] = remap[bones[v * have + k]]
			out_weights[v * want + k] = weights[v * have + k]
	var part := SLOTS.find(Outfits.part_of(mi.name)) + 1
	var colors := PackedColorArray()
	colors.resize(verts.size())
	colors.fill(Color(part / PART_SCALE, 0, 0, 1))
	var mat := _material_for(mi.get_active_material(s))
	return {"material": mat, "key": mat.get_instance_id(), "verts": verts, "normals": a[Mesh.ARRAY_NORMAL], "uvs": a[Mesh.ARRAY_TEX_UV],
		"colors": colors, "bones": out_bones, "weights": out_weights, "indices": a[Mesh.ARRAY_INDEX]}


## The shared material for a part's textured material; anything special (a metal chain)
## keeps its own.
func _material_for(source: Material) -> Material:
	var base := source as BaseMaterial3D
	if base == null or base.albedo_texture == null or base.metallic > 0.0 or base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return source
	var key := base.albedo_texture.resource_path
	if not _materials.has(key):
		if _shader == null:
			_shader = Shader.new()
			_shader.code = SHADER
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("tex", base.albedo_texture)
		m.set_shader_parameter("own_roughness", base.roughness)
		_materials[key] = m
	return _materials[key]


static func _mesh_key(model_id: String, parts: Array) -> String:
	return model_id + "|" + ",".join(parts)


## The merged mesh of these parts, with its detail levels.
func _mesh(model_id: String, parts: Array) -> ArrayMesh:
	var key := _mesh_key(model_id, parts)
	if _meshes.has(key):
		return _meshes[key]
	var model := _model(model_id)
	var groups := {}
	for part: String in parts:
		for s: Dictionary in model.parts[part]:
			if not groups.has(s.key):
				groups[s.key] = {"material": s.material, "verts": PackedVector3Array(), "normals": PackedVector3Array(),
					"uvs": PackedVector2Array(), "colors": PackedColorArray(), "bones": PackedInt32Array(),
					"weights": PackedFloat32Array(), "indices": PackedInt32Array()}
			var g: Dictionary = groups[s.key]
			var base: int = (g.verts as PackedVector3Array).size()
			var indices: PackedInt32Array = (s.indices as PackedInt32Array).duplicate()
			for i in indices.size():
				indices[i] += base
			g.indices.append_array(indices)
			g.verts.append_array(s.verts)
			g.normals.append_array(s.normals)
			g.uvs.append_array(s.uvs)
			g.colors.append_array(s.colors)
			g.bones.append_array(s.bones)
			g.weights.append_array(s.weights)
	var flags: int = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if model.eight else 0
	var importer := ImporterMesh.new()
	for k: int in groups:
		var g: Dictionary = groups[k]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = g.verts
		arrays[Mesh.ARRAY_NORMAL] = g.normals
		arrays[Mesh.ARRAY_TEX_UV] = g.uvs
		arrays[Mesh.ARRAY_COLOR] = g.colors
		arrays[Mesh.ARRAY_BONES] = g.bones
		arrays[Mesh.ARRAY_WEIGHTS] = g.weights
		arrays[Mesh.ARRAY_INDEX] = g.indices
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, g.material, "", flags)
	importer.generate_lods(25.0, 60.0, [])
	var mesh := importer.get_mesh()
	_meshes[key] = mesh
	return mesh


func _make_body(model_id: String) -> Body:
	var model := _model(model_id)
	var b := Body.new()
	b.model_id = model_id
	b.root = (model.template as Node3D).duplicate(Node.DUPLICATE_SCRIPTS) as Node3D
	b.ap = CharUtil.get_player(b.root)
	b.ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	b.mesh = b.root.find_child("Merged", true, false) as MeshInstance3D
	b.face = b.root.find_child("Face", true, false) as MeshInstance3D
	return b
