class_name CharUtil
## Helpers for the rigged characters: their clips differ by prefix
## ("Adult_Walk" vs "Plus-sizeAdult_Walk"), so clips are looked up by suffix.


static func get_player(model: Node) -> AnimationPlayer:
	var found := model.find_children("*", "AnimationPlayer", true, false)
	return found[0] as AnimationPlayer if found.size() > 0 else null


static func find_anim(ap: AnimationPlayer, suffix: String) -> StringName:
	for anim_name in ap.get_animation_list():
		if String(anim_name).ends_with(suffix):
			return anim_name
	return &""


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
