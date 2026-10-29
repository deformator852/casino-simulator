extends TestCase
## Outfits: guests' clothes recolored from their kind's palette.


func test_parts_are_recognized() -> void:
	check_eq(Outfits.part_of("Adult_Male_Jacket_36"), "top", "jacket")
	check_eq(Outfits.part_of("PlusSize_Male_Shorts_75"), "bottom", "shorts")
	check_eq(Outfits.part_of("Adult_Male_Hat_36"), "hat", "hat")
	check_eq(Outfits.part_of("Adult_Male_Hat_Hairstyle_36"), "hair", "hair under the hat is hair")
	check_eq(Outfits.part_of("Adult_Male_Face_Usual_36"), "", "the face keeps its colors")


func test_every_guest_model_gets_dressed() -> void:
	var rng := RandomNumberGenerator.new()
	for kind: String in Outfits.PALETTES:
		for id: String in Visitor.KINDS[kind].models:
			var m: Node
			if id == CreativeGuest.ID:
				m = CreativeGuest.build(kind, rng)
			else:
				m = (load(Catalog.CHAR_DIR + id + ".glb") as PackedScene).instantiate()
				Outfits.dress(m, kind, rng)
			var recolored := 0
			for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				if mi.get_surface_override_material(0) is ShaderMaterial:
					recolored += 1
			check(recolored >= 3, "%s as %s: clothes recolored (%d parts)" % [id, kind, recolored])
			m.free()


func test_staff_keep_their_uniforms() -> void:
	var m: Node = (load(Catalog.CHAR_DIR + "18_Security.glb") as PackedScene).instantiate()
	Outfits.dress(m, "guard", RandomNumberGenerator.new())
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		check(mi.get_surface_override_material(0) == null, "%s untouched" % mi.name)
	m.free()


func test_creative_guests_wear_one_of_each_and_play_casino_animations() -> void:
	var rng := RandomNumberGenerator.new()
	for i in 30:
		rng.seed = i
		var m := CreativeGuest.build(["tourist", "student", "regular", "high_roller"][i % 4], rng)
		var shown := {}
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			if mi.visible:
				shown[String(mi.name)] = true
		check(shown.has(CreativeGuest.BODY), "a body (%d)" % i)
		for slot: String in ["hair", "top", "bottom", "shoes"]:
			var n := (CreativeGuest.SLOTS[slot] as Array).filter(func(p: String) -> bool: return shown.has(p)).size()
			check_eq(n, 1, "one %s (%d)" % [slot, i])
		check(not shown.has("Hat_049") and not shown.has("Pacifier_001") and not shown.has("Clown_nose_001"),
			"no costume parts (%d)" % i)
		check_eq(CreativeGuest.FACES.filter(func(f: String) -> bool: return shown.has(f)).size(), 1, "one face (%d)" % i)
		var ap := CharUtil.get_player(m)
		for clip in ["_Walk", "_Slot_Sitting", "_Slot_Win", "_Slot_Lose", "_Happy", "_Sad", "_Clap"]:
			check(CharUtil.find_anim(ap, clip) != &"", "plays %s (%d)" % [clip, i])
		CreativeGuest.set_face(m, "happy")
		check((m.find_child(CreativeGuest.FACES[1], true, false) as Node3D).visible, "a happy face")
		check(not (m.find_child(CreativeGuest.FACES[0], true, false) as Node3D).visible, "the usual face hidden")
		m.free()
