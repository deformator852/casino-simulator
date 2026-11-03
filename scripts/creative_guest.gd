class_name CreativeGuest
extends RefCounted
## Guests put together from ithappy's Creative Characters Free: one model with every
## part on one skeleton, of which a guest shows one face, hair, top, bottom and shoes,
## maybe glasses, a moustache or headphones. The skeleton is the casino characters'
## (same 44 bones), so the guests play the casino's animations (slot sitting, wins...),
## copied over from a casino model (see library()).

const MODEL := "res://assets/creative_characters/Creative_Character_free.fbx"
## The casino model whose animations everyone plays.
const ANIM_SOURCE := "res://assets/Casino_Free_glb/Casino_Free_Characters_glb/36.glb"
## Model id in Visitor.KINDS.
const ID := "cc"

const BODY := "Body_010"
const FACES := ["Male_emotion_usual_001", "Male_emotion_happy_002", "Male_emotion_angry_003"]
## Choices per slot; a slot with a chance is worn only that often.
const SLOTS := {
	"hair": ["Hairstyle_male_010", "Hairstyle_male_012"],
	"top": ["T_Shirt_009", "Outerwear_029", "Outerwear_036"],
	"bottom": ["Pants_010", "Pants_014", "Shorts_003"],
	"shoes": ["Shoe_Sneakers_009", "Shoe_Slippers_002", "Shoe_Slippers_005"],
	# Left out: Hat_049 (a bunny hood) and Hat_057 (looks like a bike helmet).
	"hat": ["Hat_010"],
}
const EXTRAS := {
	"glasses": {"parts": ["Glasses_004", "Glasses_006"], "chance": 0.3},
	"moustache": {"parts": ["Moustache_001", "Moustache_002"], "chance": 0.2},
	"headphones": {"parts": ["Headphones_002"], "chance": 0.0},
}
## Kinds that dress their own way: more or less of an extra, tops and bottoms they
## won't wear.
const KIND_STYLE := {
	"tourist": {"glasses": 0.6},
	"student": {"headphones": 0.35, "glasses": 0.2},
	"high_roller": {"no": ["T_Shirt_009", "Shorts_003", "Shoe_Slippers_002", "Shoe_Slippers_005"], "moustache": 0.4},
	"celebrity": {"glasses": 0.9, "no": ["Shorts_003", "Shoe_Slippers_002", "Shoe_Slippers_005"]},
	"millionaire": {"moustache": 0.6, "no": ["T_Shirt_009", "Shorts_003", "Shoe_Slippers_002", "Shoe_Slippers_005"]},
	"cheater": {"glasses": 0.7, "moustache": 0.4},
	"regular": {"moustache": 0.3, "no": ["Shoe_Slippers_002", "Shoe_Slippers_005"]},
}
## Slippers and shorts show the socks' part of the leg (the socks are their own mesh).
const SOCKS := "Socks_008"

static var _library: AnimationLibrary


## A new guest model of `kind`, dressed (see Outfits) and with the casino's animations.
static func build(kind: String, rng: RandomNumberGenerator) -> Node3D:
	var model := (load(MODEL) as PackedScene).instantiate() as Node3D
	var style: Dictionary = KIND_STYLE.get(kind, {})
	var banned: Array = style.get("no", [])
	var wear := {BODY: true, FACES[0]: true}
	for slot: String in SLOTS:
		var options: Array = (SLOTS[slot] as Array).filter(func(p: String) -> bool: return p not in banned)
		wear[options[rng.randi_range(0, options.size() - 1)]] = true
	for extra: String in EXTRAS:
		var e: Dictionary = EXTRAS[extra]
		if rng.randf() < float(style.get(extra, e.chance)):
			wear[e.parts[rng.randi_range(0, e.parts.size() - 1)]] = true
	if wear.has("Shorts_003") or wear.has("Shoe_Slippers_002") or wear.has("Shoe_Slippers_005"):
		wear[SOCKS] = rng.randf() < 0.5
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.visible = wear.get(String(mi.name), false)
	Outfits.dress(model, kind, rng)
	var ap := CharUtil.get_player(model)
	for lib in ap.get_animation_library_list():
		ap.remove_animation_library(lib)
	ap.add_animation_library(&"", library())
	return model


## Shows the face for a mood: "usual", "happy" or "angry" (no-op on other models).
static func set_face(model: Node, mood: String) -> void:
	var want: String = {"usual": FACES[0], "happy": FACES[1], "angry": FACES[2]}.get(mood, FACES[0])
	for name: String in FACES:
		var face := model.find_child(name, true, false) as Node3D
		if face:
			face.visible = name == want


## The casino characters' animations, retargeted once to this model's node paths.
## Bones keep their own lengths: only rotations are copied, plus the hips' movement,
## shifted by the difference in hip height between the two rigs.
static func library() -> AnimationLibrary:
	if _library:
		return _library
	var src := (load(ANIM_SOURCE) as PackedScene).instantiate()
	var dst := (load(MODEL) as PackedScene).instantiate()
	var src_ap := CharUtil.get_player(src)
	var src_sk := src.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var dst_sk := dst.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var src_path := String(src_ap.get_node(src_ap.root_node).get_path_to(src_sk))
	var dst_ap := CharUtil.get_player(dst)
	var dst_path := String(dst_ap.get_node(dst_ap.root_node).get_path_to(dst_sk))
	var hips_shift := dst_sk.get_bone_rest(dst_sk.find_bone("Hips")).origin \
		- src_sk.get_bone_rest(src_sk.find_bone("Hips")).origin
	_library = AnimationLibrary.new()
	for anim_name in src_ap.get_animation_list():
		var a := src_ap.get_animation(anim_name).duplicate(true) as Animation
		for t in range(a.get_track_count() - 1, -1, -1):
			var path := String(a.track_get_path(t))
			var bone := path.get_slice(":", 1)
			if a.track_get_type(t) == Animation.TYPE_POSITION_3D:
				if bone != "Hips":
					a.remove_track(t)
					continue
				for k in a.track_get_key_count(t):
					a.track_set_key_value(t, k, (a.track_get_key_value(t, k) as Vector3) + hips_shift)
			a.track_set_path(t, NodePath(path.replace(src_path, dst_path)))
		_library.add_animation(String(anim_name).get_slice("/", String(anim_name).get_slice_count("/") - 1), a)
	src.free()
	dst.free()
	return _library
