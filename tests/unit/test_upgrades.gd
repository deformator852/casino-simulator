extends TestCase
## Upgrades (games going up a level) and Marketing (ad campaigns).


func test_what_can_be_upgraded() -> void:
	check(Upgrades.upgradable(Catalog.ITEMS["slot_classic"]), "a slot")
	check(Upgrades.upgradable(Catalog.ITEMS["roulette"]), "a table")
	check(not Upgrades.upgradable(Catalog.ITEMS["plant"]), "not decor")
	check(not Upgrades.upgradable(Catalog.ITEMS["bar"]), "not a service")
	check(not Upgrades.upgradable(Catalog.ITEMS["bet_counter"]), "not the sportsbook counter")


func test_levels_cost_more_and_give_more() -> void:
	var d: Dictionary = Catalog.ITEMS["slot_deluxe"]
	var prev_price := 0
	for l in Upgrades.MAX:
		var p := Upgrades.price(d, l)
		check(p > prev_price, "level %d costs more than the last" % (l + 1))
		prev_price = p
		check(Upgrades.attract(d, l + 1) > Upgrades.attract(d, l), "more appeal at %d" % (l + 1))
		check(Upgrades.bet(l + 1) > Upgrades.bet(l), "bigger bets at %d" % (l + 1))
		check(Upgrades.upkeep(d, l + 1) >= Upgrades.upkeep(d, l), "upkeep doesn't drop at %d" % (l + 1))
	check_eq(Upgrades.price(d, Upgrades.MAX), 0, "nothing above the top")
	check_eq(Upgrades.invested(d, 2), Upgrades.price(d, 0) + Upgrades.price(d, 1), "invested sums the levels")
	check_eq(Upgrades.attract(d, 0), int(d.attract), "level 0 is the catalog item")
	check_eq(Upgrades.COLORS.size(), Upgrades.MAX + 1, "a color per level")


func test_upgrade_problems() -> void:
	var d: Dictionary = Catalog.ITEMS["slot_classic"]
	check_eq(Upgrades.upgrade_problem(d, 0, 1, 1_000_000), "", "level 1 with license 1")
	check_eq(Upgrades.upgrade_problem(d, 1, 1, 1_000_000), Upgrades.NO_LICENSE, "level 2 needs license 2")
	check_eq(Upgrades.upgrade_problem(d, 0, 1, 0), Upgrades.NO_MONEY, "no money")
	check_eq(Upgrades.upgrade_problem(d, Upgrades.MAX, 5, 1_000_000), Upgrades.TOP, "at the top")
	check_eq(Upgrades.upgrade_problem(Catalog.ITEMS["plant"], 0, 5, 1_000_000), Upgrades.NOT_A_GAME, "decor")


func test_marketing_options() -> void:
	var opts := Marketing.options(1)
	check_eq(opts.size(), Marketing.ORDER.size(), "every campaign listed")
	check_eq(opts[0].id, "", "'no ads' first")
	check_eq(opts[1].locked, 0, "flyers open at license 1")
	check(opts[3].locked > 1, "TV needs a higher license")
	check_eq(Marketing.price(""), 0, "no ads cost nothing")
	var prev := 0
	for id: String in Marketing.ORDER:
		if Marketing.mood(id) > 0:
			continue  # the loyalty program works on mood, not on appeal
		check(Marketing.attract(id) >= prev, "bigger campaigns draw more (%s)" % id)
		prev = Marketing.attract(id)


func test_upgraded_object_shows_its_level() -> void:
	var o := Placeable.new()
	o.build("slot_classic")
	o.set_level(2)
	var sprites := o.find_children("*", "Sprite3D", true, false)
	check_eq(sprites.size(), 1, "stars above it")
	o.set_level(0)
	check_eq(o.find_children("*", "Sprite3D", true, false).size(), 0, "no mark at level 0")
	o.free()
	var plant := Placeable.new()
	plant.build("plant")
	plant.set_level(3)
	check_eq(plant.level, 0, "decor stays at level 0")
	plant.free()
