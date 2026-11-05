extends TestCase
## The lots across the road: the rules (Resort) and in a real game.

const SCENE := "res://scenes/main.tscn"


func _new_game(stars := 4) -> Main:
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.money = 5_000_000
	main.license_level = License.HALLS.size()
	main.stars = stars
	main.best_stars = stars
	return main


func test_what_it_takes_to_buy() -> void:
	var r := Resort.new()
	check_eq(r.buy_problem("hotel", 3, 10_000_000), "stars", "not at three stars")
	check_eq(r.buy_problem("hotel", 4, 100), "money", "not without the money")
	check_eq(r.buy_problem("hotel", 4, 10_000_000), "", "at four stars with the money")
	r.build("hotel")
	check_eq(r.buy_problem("hotel", 4, 10_000_000), "built", "only once")
	check(r.shows("hotel", 1), "what is built stays whatever the stars")
	check(not r.shows("parking", 3), "for sale only from four stars")
	check(r.shows("parking", 4), "for sale at four")


func test_lots_stand_across_the_road_side_by_side() -> void:
	var seen: Array[Rect2i] = []
	for lot: String in Resort.LOTS:
		var box := Resort.rect(lot, 6.0, 12)
		check_eq(box.position.y, 12 + Resort.LOT_ROW, "%s is across the road" % lot)
		for other in seen:
			check(not box.intersects(other), "%s stands on its own" % lot)
		seen.append(box)
	var hotel := Resort.rect("hotel", 6.0, 12)
	check(hotel.has_point(Vector2i(6, hotel.position.y)), "the hotel faces the door")


func test_parking_brings_guests_and_high_rollers() -> void:
	var r := Resort.new()
	check_eq(r.flow(), 1.0, "nothing without it")
	check_eq(r.rollers(), 0.0, "nothing without it")
	r.build("parking")
	check(r.flow() > 1.0, "more guests")
	check(r.rollers() > 0.0, "more high rollers")
	check_eq(r.upkeep(), int(Resort.LOTS.parking.upkeep), "its upkeep")


func test_every_building_draws_high_rollers() -> void:
	var r := Resort.new()
	var last := 0.0
	for lot: String in ["parking", "restaurant", "hotel"]:
		r.build(lot)
		check(r.rollers() > last, "%s adds to them" % lot)
		last = r.rollers()
	check_eq(r.rollers(), 26.0, "all three together")


func test_hotel_brings_celebrities() -> void:
	var r := Resort.new()
	check_eq(r.celebrity_chance(), 0.0, "nothing without it")
	r.build("hotel")
	check(r.celebrity_chance() > 0.0, "more often with it")


func test_high_rollers_stop_more_often() -> void:
	var r := Resort.new()
	r.build("restaurant")
	var rich := _stops(r, "high_roller", 5000, 80.0, 12.0).size()
	var plain := _stops(r, "tourist", 5000, 80.0, 12.0).size()
	check(rich > plain * 1.4, "about twice as often: %d against %d" % [rich, plain])


func _stops(r: Resort, kind: String, wallet: int, mood: float, hour: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in 400:
		var s := r.stop(kind, wallet, mood, hour, 100.0)
		if not s.is_empty():
			out.append(s)
	return out


func test_who_stops_by() -> void:
	var r := Resort.new()
	check_eq(_stops(r, "tourist", 5000, 80.0, 20.0).size(), 0, "nobody with nothing built")
	r.build("restaurant")
	r.rng.seed = 5
	var meals := _stops(r, "tourist", 5000, 80.0, 12.0)
	check(meals.size() > 40 and meals.size() < 170, "some of them: %d of 400" % meals.size())
	for s in meals:
		check_eq(s.lot, "restaurant", "a meal")
		check_eq(s.wallet, 5000 - Resort.MEAL[""], "keeps the rest")
		check(s.at > 100.0 and s.at <= 100.0 + Resort.MEAL_HOURS[1], "back soon")
	check_eq(_stops(r, "tourist", 5, 80.0, 12.0).size(), 0, "broke: home")
	check_eq(_stops(r, "tourist", 5000, 10.0, 12.0).size(), 0, "in a bad mood: home")
	for kind: String in ["cheater", "counter", "celebrity", "millionaire", "inspector"]:
		check_eq(_stops(r, kind, 500000, 80.0, 12.0).size(), 0, "%s: home" % kind)


func test_the_hotel_works_at_night_and_guests_come_back_in_the_morning() -> void:
	var r := Resort.new()
	r.build("hotel")
	r.rng.seed = 6
	check_eq(_stops(r, "regular", 5000, 80.0, 13.0).size(), 0, "no rooms by day")
	for hour: float in [21.0, 2.0]:
		var nights := _stops(r, "regular", 5000, 80.0, hour)
		check(not nights.is_empty(), "rooms at %d" % hour)
		for s in nights:
			var morning := fposmod(hour + (s.at - 100.0), 24.0)
			check(morning >= Resort.MORNING[0] - 0.001 and morning <= Resort.MORNING[1] + 0.001, "back at %f" % morning)
			check(s.at - 100.0 < 24.0, "the next morning")
			check_eq(s.wallet, -1, "a fresh wallet")


func test_the_hotel_has_so_many_rooms() -> void:
	var r := Resort.new()
	r.build("hotel")
	r.rng.seed = 7
	for i in 2000:
		var s := r.stop("regular", 5000, 80.0, 21.0, 100.0)
		if not s.is_empty():
			r.check_in(s)
	check_eq(r.rooms_taken(), Resort.ROOMS, "full")


func test_guests_come_back_when_their_time_comes() -> void:
	var r := Resort.new()
	r.check_in({"lot": "restaurant", "kind": "regular", "pay": 30, "wallet": 100, "rounds": 0.5, "at": 10.0})
	check(r.next_back(9.0).is_empty(), "not yet")
	check_eq(r.next_back(10.0).kind, "regular", "now")
	check(r.next_back(10.0).is_empty(), "only once")


func test_it_comes_back_from_a_save() -> void:
	var r := Resort.new()
	r.build("parking")
	r.announced = true
	r.check_in({"lot": "hotel", "kind": "regular", "pay": 90, "wallet": -1, "rounds": 1.0, "at": 30.0})
	var copy := Resort.new()
	copy.from_save(JSON.parse_string(JSON.stringify(r.to_save())))
	check(copy.has("parking"), "what is built")
	check(copy.announced, "told once")
	check_eq(copy.away[0].at, 30.0, "who is away")
	check_eq(copy.away[0].wallet, -1, "with what")
	var old := Resort.new()
	old.from_save({})
	check(old.built.is_empty() and old.away.is_empty() and not old.announced, "an old save has none")


func test_buying_in_a_real_game() -> void:
	var main := _new_game(3)
	check(not main.buy_lot("parking"), "three stars aren't enough")
	check_eq(main._shown_lots().size(), 0, "nothing for sale yet")
	var bounds_before := main._camera_bounds()
	main.stars = 4
	check_eq(main._shown_lots().size(), Resort.LOTS.size(), "all for sale")
	check(main._camera_bounds().end.y > bounds_before.end.y, "the camera may go over the road")
	var money := main.money
	check(main.buy_lot("parking"), "bought")
	check_eq(main.money, money - int(Resort.LOTS.parking.price), "paid")
	check(not main.buy_lot("parking"), "only once")
	main.money = 10
	check(not main.buy_lot("hotel"), "no money")
	check(not main.resort.has("hotel"), "not built")
	main.stars = 2
	check_eq(main._shown_lots(), ["parking"] as Array[String], "what is built stays, the rest doesn't show")
	main.queue_free()


func test_the_upkeep_and_income_reach_the_books() -> void:
	var main := _new_game()
	main.resort.build("restaurant")
	var v := main._spawn_visitor("regular")
	v.wallet = 500
	var net := Main._net(main.today)
	var money := main.money
	var s := {"lot": "restaurant", "kind": "regular", "pay": 30, "wallet": 470, "rounds": 0.5, "at": 0.0}
	main.visitor_checked_in(v, s)
	check_eq(main.money, money + 30, "the meal paid")
	check_eq(Main._net(main.today), net + 30, "it counts as profit")
	check_eq(v.wallet, 470, "out of his wallet")
	var expenses: int = main.today.expenses
	main._end_day()
	check(main.week.expenses - expenses >= int(Resort.LOTS.restaurant.upkeep), "the upkeep is paid")
	main.queue_free()


func test_a_guest_comes_back_refreshed_and_only_stops_once() -> void:
	var main := _new_game()
	main.resort.build("restaurant")
	main.place_object("slot_classic", Vector2i(1, 1), 0, false)
	var guests: int = main.today.high_rollers
	main.resort.check_in({"lot": "restaurant", "kind": "high_roller", "pay": 300, "wallet": 777, "rounds": 0.5, "at": 0.0})
	main._guests_back_from_resort()
	check_eq(main.visitors.size(), 1, "he walks back")
	var v: Visitor = main.visitors[0]
	check_eq(v.wallet, 777, "with what he had left")
	check(v.returning, "his stop is done")
	check_eq(main.today.high_rollers, guests, "not counted as a new high roller")
	for n: String in v.needs:
		check_eq(v.needs[n], 0.0, "%s seen to" % n)
	check(v.position.z > Main.H + Resort.LOT_ROW - 2.0, "from across the road")
	main.queue_free()


func test_a_full_casino_keeps_them_waiting() -> void:
	var main := _new_game()
	main.resort.check_in({"lot": "hotel", "kind": "regular", "pay": 90, "wallet": -1, "rounds": 1.0, "at": 0.0})
	for i in main.capacity() + GuestFlow.OVER_CAPACITY:
		main._spawn_visitor("tourist")
	var before := main.visitors.size()
	main._guests_back_from_resort()
	check_eq(main.visitors.size(), before, "no room")
	check_eq(main.resort.away.size(), 1, "still away")
	main.queue_free()


func test_lots_survive_saving_and_old_saves_load() -> void:
	var main := _new_game()
	main.buy_lot("hotel")
	var data: Dictionary = JSON.parse_string(JSON.stringify(main._save_data()))
	main.queue_free()
	var loaded := _new_game(1)
	loaded._load_game(data)
	check(loaded.resort.has("hotel"), "still there")
	data.erase("resort")
	(data.today as Dictionary).erase("resort")
	(data.week as Dictionary).erase("resort")
	loaded._load_game(data)
	check(loaded.resort.built.is_empty(), "an old save has none")
	check_eq(Main._net(loaded.today), Main._net(data.today.merged(Main._empty_stats())), "and its books still add up")
	loaded.queue_free()


func test_the_camera_stays_above_the_roofs_over_the_road() -> void:
	var main := _new_game()
	main._cam.input_enabled = false
	main._cam.set_bounds(main._camera_bounds())
	main._cam._pos_goal = Vector3(main._door_middle(), 0, Main.H + Resort.LOT_ROW)
	main._cam._dist_goal = CameraRig.MIN_DIST
	main._cam._process(0.016)
	check_eq(main._cam._dist_goal, CameraRig.HIGH_DIST, "no closer over the road")
	var rise := CameraRig.HIGH_DIST * sin(CameraRig.PITCH)
	check(rise > Resort.LOTS.hotel.height - 3.0, "above the hotel's roof: %f" % rise)
	main.queue_free()


func test_a_guest_really_walks_to_the_hotel_and_is_checked_in() -> void:
	var main := _new_game()
	main.resort.build("hotel")
	var way := main.resort_way("hotel")
	var r := main._lot_rect("hotel")
	check_near(way[0].x, main._door_middle(), 0.01, "starts over the crossing")
	check(way[way.size() - 1].z >= r.position.y, "ends at the lot's door")
	check(r.has_point(Vector2i(int(way[way.size() - 1].x), int(way[way.size() - 1].z))), "on the lot")
	main.queue_free()


func test_a_click_finds_a_lot_and_what_stands_on_it() -> void:
	var main := _new_game()
	var r := main._lot_rect("hotel")
	var above := Vector3(r.get_center().x, 40.0, r.get_center().y)
	check_eq(main._lot_on_ray(above, Vector3.DOWN).lot, "hotel", "straight down on it")
	# Past its roof line, slanting down from the camera's side, the building is still hit.
	var from := Vector3(r.get_center().x, 12.0, r.end.y + 10.0)
	check_eq(main._lot_on_ray(from, Vector3(0, 0, -1)).lot, "hotel", "its wall, well above the ground")
	check_eq(main._lot_on_ray(Vector3(r.get_center().x, 40.0, Main.H), Vector3.DOWN).lot, "", "the casino isn't a lot")
	main.stars = 3
	check_eq(main._lot_on_ray(above, Vector3.DOWN).lot, "", "not for sale at three stars")
	main.queue_free()


func test_the_upkeep_of_all_three_is_a_small_part_of_a_top_casinos_day() -> void:
	var r := Resort.new()
	for lot: String in Resort.LOTS:
		r.build(lot)
	check(r.upkeep() * 7 < Rating.NEEDS[5][1] / 4, "under a quarter of the profit five stars ask for: %d" % (r.upkeep() * 7))


func test_the_week_report_shows_the_income_only_when_there_is_some() -> void:
	var main := _new_game()
	main.day = Main.WEEK_DAYS
	main.today.resort = 1234
	main._end_day()
	var text := ""
	for c in main._hud._report_rows.get_children():
		if c is Label:
			text += (c as Label).text + "\n"
	check(TranslationServer.translate("REPORT_RESORT_S") != "REPORT_RESORT_S", "its short name")
	check(text.contains(TranslationServer.translate("REPORT_RESORT_S")), "a row for it")
	check(UiSkin.LINE_ICONS.has(Hud.REPORT_ICONS.REPORT_RESORT), "its icon")
	main._hud._report_data["resort"] = 0
	main._hud._fill_day_report()
	var after := ""
	for c in main._hud._report_rows.get_children():
		if c is Label and not c.is_queued_for_deletion():
			after += (c as Label).text + "\n"
	check(not after.contains(TranslationServer.translate("REPORT_RESORT_S")), "no row without it")
	Engine.time_scale = 1.0
	main.queue_free()
