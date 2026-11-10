extends TestCase
## The rival across the road: when he comes, who is stronger, who crosses the road, his
## moves, your answers, the week, buying him out, saving; and how the game shows it.

const SCENE := "res://scenes/main.tscn"


func _new_game() -> Main:
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	return main


## A rival open since `day`.
func _open(day := 10) -> Rival:
	var r := Rival.new()
	r.update_stage(Rival.BUILD_LICENSE, day - Rival.BUILD_DAYS)
	r.update_stage(Rival.OPEN_LICENSE, day)
	return r


func test_he_comes_with_the_license() -> void:
	var r := Rival.new()
	check_eq(r.update_stage(Rival.BUILD_LICENSE - 1, 1), -1, "not before the license")
	check_eq(r.update_stage(Rival.BUILD_LICENSE, 5), Rival.Stage.BUILDING, "a building site with license 4")
	check(r.name != "", "with a name")
	check_eq(r.update_stage(Rival.BUILD_LICENSE, 30), -1, "opens only with license 5")
	check_eq(r.days_to_open(30), 0, "built long enough")
	check_eq(r.update_stage(Rival.OPEN_LICENSE, 30), Rival.Stage.OPEN, "opens with license 5")
	var late := Rival.new()
	late.update_stage(Rival.OPEN_LICENSE, 50)
	check_eq(late.stage, Rival.Stage.BUILDING, "a casino with license 5 already sees the site first")
	check_eq(late.days_to_open(52), Rival.BUILD_DAYS - 2, "and when it opens")
	check_eq(late.update_stage(Rival.OPEN_LICENSE, 50 + Rival.BUILD_DAYS - 1), -1, "not a day early")
	check_eq(late.update_stage(Rival.OPEN_LICENSE, 50 + Rival.BUILD_DAYS), Rival.Stage.OPEN, "a week of building")


func test_your_power_is_made_of_plain_parts() -> void:
	var parts := Rival.your_parts(90.0, 5, "tv", 2, ["hotel"])
	check_eq(Rival.parts_sum(parts), 90.0 + 50.0 + 20.0 + 20.0 + 15.0, "reputation, stars, VIP halls, ads, lots")
	check_eq(Rival.parts_sum(Rival.your_parts(0.0, 1, "", 7, [])), 10.0 + 30.0, "VIP halls count up to 3")
	var top := Rival.your_parts(100.0, 5, "global", 3, ["parking", "restaurant", "hotel"])
	for p: Dictionary in top:
		check_eq(p.value, p.max, "%s at its most" % p.key)
	check(Rival.parts_sum(top) > Rival.MAX_POWER, "a casino at its best is stronger than he can ever be")


func test_who_leads_takes_the_guests() -> void:
	check_eq(Rival.guest_share(0.0), 0.0, "even: nobody crosses")
	check_eq(Rival.guest_share(30.0), 0.0, "you lead: he takes nobody")
	check_near(Rival.guest_share(-25.0), 0.1, 0.001, "he leads by 25")
	check_near(Rival.guest_share(-200.0), Rival.GUEST_SHARE_MAX, 0.001, "never more than the most")
	check_near(Rival.vip_share(-200.0), Rival.VIP_SHARE_MAX, 0.001, "nor of high rollers")
	check(Rival.vip_share(-20.0) > Rival.guest_share(-20.0), "high rollers go sooner")
	var r := _open()
	check_eq(r.rollers(-10.0), 0.0, "no high rollers from him while he leads")
	check_near(r.rollers(20.0), 20.0 * Rival.VIP_GAIN, 0.001, "his come to you while you lead")
	check_near(r.rollers(500.0), Rival.VIP_GAIN_MAX, 0.001, "up to the most")
	var taken := 0
	for i in 2000:
		if r.takes("tourist", -50.0):
			taken += 1
	check(absf(taken / 2000.0 - 0.2) < 0.04, "about a fifth when he leads by 50, got %d" % taken)
	check_eq(r.taken_guests, taken, "and he counts them")
	for i in 200:
		check(not r.takes("high_roller", 10.0), "nobody while you lead")
	check(not Rival.new().takes("tourist", -100.0), "nobody before he opens")


func test_his_moves_take_effect_once() -> void:
	var r := _open()
	r.weeks_open = 0
	r.plan_week()
	check_eq(r.plan.size(), Rival.MOVES_FIRST_WEEKS, "fewer moves in his first weeks")
	r.weeks_open = Rival.EARLY_WEEKS
	r.plan_week()
	check_eq(r.plan.size(), Rival.MOVES_LATER, "more later")
	check(r.plan[0].id != r.plan[1].id and r.plan[0].day != r.plan[1].day, "different moves on different days")
	r.plan_week(7)
	check(r.plan.size() <= 1, "only the days left")
	r.plan = [{"id": "promo", "day": 2, "done": false}, {"id": "expand", "day": 4, "done": false}]
	check_eq(r.start_day(1, 0.0), [] as Array[String], "nothing on day 1")
	check_eq(r.start_day(2, 24.0), ["promo"] as Array[String], "the promotion on day 2")
	check_eq(r.start_day(2, 25.0), [] as Array[String], "once")
	check_near(r.his_power(30.0), r.base_power() + 40.0, 0.001, "stronger for the promotion")
	check_near(r.his_power(24.0 + 49.0), r.base_power(), 0.001, "and back after two days")
	var before := r.base_power()
	check_eq(r.start_day(6, 120.0), ["expand"] as Array[String], "a missed day's move comes late (a load)")
	check_near(r.base_power(), before + 12.0, 0.001, "a new hall: stronger for good")
	r.grown = Rival.MAX_POWER
	r.plan = [{"id": "expand", "day": 1, "done": false}]
	r.start_day(1, 200.0)
	check_near(r.base_power(), Rival.MAX_POWER, 0.001, "never past the most")
	r.plan_week()
	check(not r.plan.any(func(m: Dictionary) -> bool: return m.id == "expand"), "no new halls at the top")


func test_rumors_cut_your_power() -> void:
	var r := _open()
	r.plan = [{"id": "rumors", "day": 3, "done": false}]
	r.start_day(3, 50.0)
	var parts := Rival.your_parts(80.0, 4, "", 0, [])
	check_near(r.your_power(parts, 60.0), 120.0 - 15.0, 0.001, "lower for two days")
	check_near(r.your_power(parts, 50.0 + 48.0), 120.0, 0.001, "then not")


func test_your_answers() -> void:
	var closed := Rival.new()
	check_eq(closed.action_problem("promo", 0.0, 100000), "closed", "nothing to answer before he opens")
	var r := _open()
	check_eq(r.action_problem("promo", 0.0, 100), "money", "too little money")
	check_eq(r.action_problem("promo", 0.0, 100000), "", "can do")
	r.act("promo", 10.0, 168.0)
	var parts := Rival.your_parts(50.0, 1, "", 0, [])
	check_near(r.your_power(parts, 20.0), 60.0 + 30.0, 0.001, "a counter-promotion lifts you")
	check_eq(r.action_problem("promo", 20.0, 100000), "cooldown", "not again at once")
	check_near(r.cooldown_left("promo", 20.0), 10.0 + 96.0 - 20.0, 0.001, "how long until it can")
	check_eq(r.action_problem("promo", 10.0 + 96.0, 100000), "", "and then it can")
	var his := r.his_power(20.0)
	r.act("poach", 20.0, 168.0)
	check_near(r.his_power(30.0), his - 8.0, 0.001, "poaching weakens him")
	check_near(r.his_power(170.0), r.base_power(), 0.001, "until the week ends")
	check_eq(r.gained_vips, Rival.ACTIONS.poach.guests, "and counts who came over")
	var found := 0
	var tries := 400
	for i in tries:
		var c := _open()
		var res := c.act("complaint", 0.0, 168.0)
		if res.ok:
			found += 1
			check_near(c.his_power(1.0), c.base_power() - 30.0, 0.001, "an inspection weakens him")
		else:
			check_near(c.his_power(1.0), c.base_power(), 0.001, "nothing found, nothing changes for him")
	check(absf(found / float(tries) - 0.6) < 0.08, "found about 60%% of the time, got %d / %d" % [found, tries])


func test_the_week_goes_to_who_led() -> void:
	var r := _open()
	r.sample(20.0, 100.0)
	r.sample(-10.0, 68.0)
	check_near(r.week_lead(), (2000.0 - 680.0) / 168.0, 0.001, "the average lead over the hours")
	r.taken_guests = 5
	var before := r.base_power()
	var w := r.end_week(168.0)
	check(w.won, "won the week")
	check_eq(w.streak, 1, "one in a row")
	check_eq(w.taken_guests, 5, "who crossed the road")
	check_eq(r.taken_guests, 0, "counted afresh")
	check_near(r.base_power(), before + Rival.GROWTH, 0.001, "he grows every week")
	check(not r.plan.is_empty(), "his next moves are planned")
	r.sample(5.0, 168.0)
	check_eq(r.end_week(336.0).streak, 2, "two in a row")
	r.sample(-5.0, 168.0)
	var lost := r.end_week(504.0)
	check(not lost.won and lost.streak == 0, "a lost week ends the streak")
	check_eq(Rival.new().end_week(0.0), {}, "no week before he opens")


func test_buying_him_out() -> void:
	var r := _open()
	check_eq(r.buy_problem(Rival.BUYOUT_LICENSE - 1, 10000000), "license", "the last license")
	check_eq(r.buy_problem(Rival.BUYOUT_LICENSE, 10000000), "weeks", "he sells only after some weeks open")
	r.weeks_open = Rival.BUYOUT_WEEKS
	check_eq(r.buy_problem(Rival.BUYOUT_LICENSE, 10000000), "wins", "weeks won in a row")
	r.streak = Rival.BUYOUT_WINS
	check_eq(r.buy_problem(Rival.BUYOUT_LICENSE, Rival.BUYOUT_PRICE - 1), "money", "the price")
	check_eq(r.buy_problem(Rival.BUYOUT_LICENSE, Rival.BUYOUT_PRICE), "", "can buy")
	r.buy()
	check_eq(r.stage, Rival.Stage.BOUGHT, "bought")
	check_near(r.rollers(-100.0), Rival.BOUGHT_ROLLERS, 0.001, "his high rollers are yours for good")
	check_eq(r.attract(), Rival.BOUGHT_ATTRACT, "and his name")
	check(not r.takes("high_roller", -100.0), "nobody crosses any more")
	check_eq(r.action_problem("promo", 0.0, 100000), "closed", "nothing to answer")


func test_saved_and_back() -> void:
	var r := _open()
	r.plan_week()
	r.act("promo", 5.0, 168.0)
	r.sample(7.0, 10.0)
	r.taken_vips = 3
	r.streak = 2
	r.grown = 18.0
	var copy := Rival.new()
	copy.from_save(JSON.parse_string(JSON.stringify(r.to_save())))
	var json := func(x: Dictionary) -> String: return JSON.stringify(JSON.parse_string(JSON.stringify(x)))
	check_eq(json.call(copy.to_save()), json.call(r.to_save()), "the same after JSON")
	check_eq(copy.stage, Rival.Stage.OPEN, "open")
	check_near(copy.his_power(6.0), r.his_power(6.0), 0.001, "as strong")
	var none := Rival.new()
	none.from_save({})
	check_eq(none.stage, Rival.Stage.NONE, "an old save has no rival yet")


func test_the_game_brings_him_and_answers_him() -> void:
	var main := _new_game()
	main.license_level = Rival.OPEN_LICENSE
	main._check_rival()
	check_eq(main.rival.stage, Rival.Stage.BUILDING, "a casino with license 5 sees the building site")
	check(main._city_lots().any(func(l: Dictionary) -> bool: return l.id == "rival" and not l.built), "on the lot across the road")
	check(main._rival_data().stage == Rival.Stage.BUILDING, "and in the panel")
	main._refresh_stats()
	main._hud.open_rival()
	check(main._hud.is_rival_open(), "the window opens for the site too")
	main._hud.close_rival()
	main.day += Rival.BUILD_DAYS
	main._check_rival()
	check(main.rival.is_open(), "opens a week later")
	check(main._city_lots().any(func(l: Dictionary) -> bool: return l.id == "rival" and l.built), "his casino stands there")
	var built := main._city.find_children("*", "RivalCasino", false, false)
	check_eq(built.size(), 1, "built like a casino, not a plain building")
	check(built[0].find_children("*", "Placeable", false, false).size() > 10, "with its games")
	main._hud._close_banner_now()

	# Stronger, he draws a share of the casino's room too, or a full casino would refill
	# at once with the guests he didn't take.
	main.rival.grown = Rival.MAX_POWER - Rival.OPEN_POWER
	main._rival_lead = main.rival_lead()
	check(main._rival_lead < -60.0, "far behind")
	check_eq(main.rival_room(), roundi(main.capacity() * Rival.GUEST_SHARE_MAX), "his share of the room")
	check_eq(main.guest_room(), main.capacity() - main.rival_room(), "less room for guests")
	main._refresh_stats()
	check_eq(main._hud._visitors.text, "%d / %d" % [main.visitors.size(), main.guest_room()], "the counter shows the room left")
	main.rival.effects.append({"side": "you", "value": 500.0, "until": 1e9, "from": "test"})
	main._rival_lead = main.rival_lead()
	check_eq(main.guest_room(), main.capacity(), "ahead of him, the room is all yours")
	main.rival.effects.clear()
	main.rival.grown = 0.0
	main._rival_lead = main.rival_lead()

	main.money = 100000
	main.rival_act("promo")
	check_eq(main.money, 100000 - Rival.ACTIONS.promo.price, "an answer costs money")
	check_eq(main.today.rival_spent, Rival.ACTIONS.promo.price, "counted in the day")
	check_eq(Main._net(main.today), -Rival.ACTIONS.promo.price, "as an expense")
	main.rival_act("promo")
	check_eq(main.money, 100000 - Rival.ACTIONS.promo.price, "not twice in a row")
	var guests := main.visitors.size()
	main.rival_act("poach")
	check_eq(main.money, 100000 - Rival.ACTIONS.promo.price - Rival.ACTIONS.poach.price, "poaching paid")

	main._send_to_rival("tourist")
	check_eq(main.visitors.size(), guests + 1, "a guest on his way over")
	var v: Visitor = main.visitors[-1]
	check(v.leaving, "he is leaving, not coming in")
	check(v.to_save().is_empty(), "and isn't saved")

	main._refresh_stats()
	main._hud.open_rival()
	check(main._hud.is_rival_open(), "the window opens")
	check(main._hud._rival_body.get_child_count() > 5, "with its parts, moves and answers")
	main._hud.close_rival()
	main._hud._fill_report_rival({"won": true, "lead": 7.0, "taken_guests": 3, "taken_vips": 1, "gained_vips": 4,
		"streak": 1, "name": main.rival.name})
	check(main._hud._report_rival.visible, "the week report shows the rival")
	main._hud._fill_forecast(main.week_events, [{"id": "promo", "day": 3, "done": false}])

	var d: Dictionary = JSON.parse_string(JSON.stringify(main._save_data()))
	main.queue_free()
	var other := _new_game()
	other._load_game(d)
	check(other.rival.is_open(), "the rival is saved")
	check_eq(other.rival.name, d.rival.name, "with his name")
	other.license_level = Rival.BUYOUT_LICENSE
	other.rival.weeks_open = Rival.BUYOUT_WEEKS
	other.rival.streak = Rival.BUYOUT_WINS
	other.money = Rival.BUYOUT_PRICE
	var spent: int = other.today.rival_spent
	other.buy_rival()
	check_eq(other.rival.stage, Rival.Stage.BOUGHT, "bought out")
	check_eq(other.money, 0, "for his price")
	check_eq(other.today.rival_spent, spent, "like a building, not the day's expenses")
	other._hud._close_banner_now()
	other.queue_free()
