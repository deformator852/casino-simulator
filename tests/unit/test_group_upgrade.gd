extends TestCase
## Upgrading a selected group of games in a real game, and what the panel's button says.

const SCENE := "res://scenes/main.tscn"


func _new_game() -> Main:
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.money = 5_000_000
	main.license_level = License.HALLS.size()
	return main


func _slots(main: Main, n: int) -> Array[Placeable]:
	var out: Array[Placeable] = []
	for i in n:
		out.append(main.place_object("slot_classic", Vector2i(i * 2, 1), 0, false))
	return out


func test_the_whole_group_goes_up_a_level() -> void:
	var main := _new_game()
	var slots := _slots(main, 4)
	var plant := main.place_object("plant", Vector2i(0, 5), 0, false)
	var group := slots.duplicate()
	group.append(plant)
	main._set_group(group)
	var before: int = main.money
	main.upgrade_group()
	var one := Upgrades.price(slots[0].def, 0)
	check_eq(main.money, before - one * 4, "paid for four games")
	for o in slots:
		check_eq(o.level, 1, "up a level")
	check_eq(plant.level, 0, "decor stays")
	check_eq(main._group.size(), 5, "still selected, for the next level")
	main.upgrade_group()
	check_eq(slots[3].level, 2, "and again")
	main.queue_free()


func test_money_buys_part_of_the_group_and_never_goes_negative() -> void:
	var main := _new_game()
	var slots := _slots(main, 4)
	main._set_group(slots.duplicate())
	var one := Upgrades.price(slots[0].def, 0)
	main.money = one * 2 + 1
	var text := main._group_upgrade_text(main._group_upgrade_plan())
	check(text.contains("2") and text.contains("4"), "the button says 2 of 4: %s" % text)
	main.upgrade_group()
	check_eq(main.money, 1, "what was left")
	check_eq(slots.filter(func(o: Placeable) -> bool: return o.level == 1).size(), 2, "two went up")
	main.money = 0
	check(main._group_upgrade_plan().pick.is_empty(), "nothing to buy now")
	main.upgrade_group()
	check_eq(main.money, 0, "nothing bought")
	main.queue_free()


func test_the_button_of_a_group() -> void:
	var main := _new_game()
	var slots := _slots(main, 2)
	var plants: Array[Placeable] = [main.place_object("plant", Vector2i(0, 5), 0, false), main.place_object("plant", Vector2i(3, 5), 0, false)]
	main._set_group(plants)
	check_eq(main._group_upgrade_text(main._group_upgrade_plan()), "", "no game: no button")
	main._set_group(slots.duplicate())
	for o in slots:
		o.set_level(Upgrades.MAX)
	check_eq(main._group_upgrade_text(main._group_upgrade_plan()), main.tr("HUD_UPGRADE_GROUP_MAX"), "all at the top")
	var before: int = main.money
	main.upgrade_group()
	check_eq(main.money, before, "nothing to pay at the top")
	main.queue_free()


func test_an_upgrade_of_one_object_still_works_through_the_same_button() -> void:
	var main := _new_game()
	var slot := _slots(main, 1)[0]
	main._select(slot)
	main._hud.upgrade_requested.emit()
	check_eq(slot.level, 1, "the selected object")
	main.queue_free()


func test_a_group_upgrade_survives_saving() -> void:
	var main := _new_game()
	var slots := _slots(main, 2)
	main._set_group(slots.duplicate())
	main.upgrade_group()
	var data: Dictionary = JSON.parse_string(JSON.stringify(main._save_data()))
	check_eq(data.objects.filter(func(o: Dictionary) -> bool: return o.id == "slot_classic" and int(o.level) == 1).size(), 2, "both saved upgraded")
	main.queue_free()
