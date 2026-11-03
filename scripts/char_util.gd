class_name CharUtil
## Helpers for the rigged characters: their clips differ by prefix
## ("Adult_Walk" vs "Plus-sizeAdult_Walk"), so clips are looked up by suffix.


## One capsule of the character's height casts his shadow instead of his body parts:
## each part would be drawn again for the sun's shadow, which is what crowds cost most.
static var _shadow_mesh: CapsuleMesh


static func simple_shadow(model: Node3D) -> void:
	for mi: Node in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _shadow_mesh == null:
		_shadow_mesh = CapsuleMesh.new()
		_shadow_mesh.radius = 0.22
		_shadow_mesh.height = 1.7
		_shadow_mesh.radial_segments = 8
		_shadow_mesh.rings = 1
	var shadow := MeshInstance3D.new()
	shadow.mesh = _shadow_mesh
	shadow.position.y = 0.85
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	model.add_child(shadow)


static func get_player(model: Node) -> AnimationPlayer:
	var found := model.find_children("*", "AnimationPlayer", true, false)
	return found[0] as AnimationPlayer if found.size() > 0 else null


## Clip names by suffix, per animation library: looked up on every change of animation.
static var _clips := {}


static func find_anim(ap: AnimationPlayer, suffix: String) -> StringName:
	var lib := ap.get_animation_library(ap.get_animation_library_list()[0]).get_instance_id()
	var key := "%d|%s" % [lib, suffix]
	if _clips.has(key):
		return _clips[key]
	var found := &""
	for anim_name in ap.get_animation_list():
		if String(anim_name).ends_with(suffix):
			found = anim_name
			break
	_clips[key] = found
	return found


static func play(ap: AnimationPlayer, suffix: String, blend := 0.25, loop := true, random_start := false) -> void:
	if ap == null:
		return
	var anim_name := find_anim(ap, suffix)
	if anim_name == &"":
		return
	var anim := ap.get_animation(anim_name)
	if loop:
		anim.loop_mode = Animation.LOOP_LINEAR
	ap.play(anim_name, blend)
	if random_start:
		ap.seek(randf() * anim.length, true)
