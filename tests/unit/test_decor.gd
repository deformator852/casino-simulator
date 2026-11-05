extends TestCase
## The themed decor: what is sold, what fits, what a save with a removed item gets back.

const SCENE := "res://scenes/main.tscn"
const NEW_ITEMS := ["phone_booth", "retro_tv", "vending_machine", "high_striker", "floor_lamp", "wine_table", "horse_statue"]


func _new_game() -> Main:
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.money = 5_000_000
	main.license_level = License.HALLS.size()
	return main


func _themed(theme: String) -> Array:
	return Catalog.ITEMS.keys().filter(func(id: String) -> bool:
		return Catalog.ITEMS[id].category == "decor" and theme in Catalog.ITEMS[id].get("tags", []))


func test_every_theme_has_its_decor() -> void:
	check_eq(_themed("retro").size(), 5, "retro: the record player and four new ones")
	check_eq(_themed("vip").size(), 10, "vip: seven and three new ones")
	check_eq(_themed("oriental"), ["red_lantern", "bamboo", "gong", "torii"], "oriental without vases and the stone lantern")


## Enough kinds to switch a theme on from decor alone.
func test_oriental_decor_still_switches_its_theme_on() -> void:
	check(_themed("oriental").size() >= Main.THEME_MIN_ITEMS, "as many kinds as a theme needs items")


func test_new_items_are_named_and_stand_in_their_cells() -> void:
	var main := _new_game()
	for i in NEW_ITEMS.size():
		var id: String = NEW_ITEMS[i]
		var d: Dictionary = Catalog.ITEMS[id]
		check(TranslationServer.translate(d.name) != d.name, "%s has a name" % id)
		check(TranslationServer.translate(d.desc) != d.desc, "%s has a description" % id)
		var o := main.place_object(id, Vector2i(i, 2 * (i % 2) + 1), 0, false)
		check(o != null, "%s stands" % id)
		var box := AABB()
		var first := true
		for mi: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
			var b := o.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
		check(box.size.x <= d.size.x + 0.05 and box.size.z <= d.size.y + 0.05, "%s fits %s: %s" % [id, d.size, box.size])
		check(box.size.y > 0.5, "%s is there" % id)
	main.queue_free()


func test_removed_items_are_paid_back_and_the_rest_of_the_hall_stays() -> void:
	var main := _new_game()
	main.place_object("red_lantern", Vector2i(1, 1), 0, false)
	var data: Dictionary = JSON.parse_string(JSON.stringify(main._save_data()))
	var money := 1000
	data.money = money
	data.objects.append({"id": "stone_lantern", "x": 3, "y": 1, "rot": 0})
	data.objects.append({"id": "vases", "x": 5, "y": 1, "rot": 0})
	main.queue_free()
	var loaded := _new_game()
	loaded._load_game(data)
	check_eq(loaded.money, money + 350 + 300, "both paid back")
	check_eq(loaded.objects.filter(func(o: Placeable) -> bool: return o.id == "red_lantern").size(), 1, "the lantern that stays")
	check(not Catalog.ITEMS.has("stone_lantern") and not Catalog.ITEMS.has("vases"), "not sold any more")
	loaded.queue_free()
