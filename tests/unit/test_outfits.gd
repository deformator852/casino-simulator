extends TestCase
## Outfits: guests' clothes recolored from their kind's palette.


func test_parts_are_recognized() -> void:
	check_eq(Outfits.part_of("Adult_Male_Jacket_36"), "top", "jacket")
	check_eq(Outfits.part_of("PlusSize_Male_Shorts_75"), "bottom", "shorts")
	check_eq(Outfits.part_of("Adult_Male_Hat_36"), "hat", "hat")
	check_eq(Outfits.part_of("Adult_Male_Hat_Hairstyle_36"), "hair", "hair under the hat is hair")
	check_eq(Outfits.part_of("Adult_Male_Face_Usual_36"), "", "the face keeps its colors")


func test_guests_get_colors_and_staff_keep_theirs() -> void:
	var rng := RandomNumberGenerator.new()
	for kind: String in Outfits.PALETTES:
		check(Outfits.colors_for(kind, rng).has("top"), "%s has clothes" % kind)
	check(Outfits.colors_for("guard", rng).is_empty(), "the guard keeps his uniform")
	check(Outfits.wears_hat("guard", rng), "and his hat")


func test_creative_guests_wear_one_of_each() -> void:
	var rng := RandomNumberGenerator.new()
	for i in 30:
		rng.seed = i
		var parts := CreativeGuest.pick_parts(["tourist", "student", "regular", "high_roller"][i % 4], rng)
		check(CreativeGuest.BODY in parts, "a body (%d)" % i)
		for slot: String in ["hair", "top", "bottom", "shoes"]:
			var n := (CreativeGuest.SLOTS[slot] as Array).filter(func(p: String) -> bool: return p in parts).size()
			check_eq(n, 1, "one %s (%d)" % [slot, i])
		check("Hat_049" not in parts and "Pacifier_001" not in parts and "Clown_nose_001" not in parts,
			"no costume parts (%d)" % i)
		for face: String in CreativeGuest.FACES:
			check(face not in parts, "the face changes on its own (%d)" % i)
