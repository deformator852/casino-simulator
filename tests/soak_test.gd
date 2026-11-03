extends SceneTree
## Soak test: a casino with every feature runs for over a week at high speed while
## the test builds, sells, moves, expands halls, saves and loads. Any script error
## shows in the output; the test prints a short log and "SOAK DONE" at the end.
##
## godot --headless --path . --script tests/soak_test.gd

const SPEED := 30.0
const DAYS := 8

var main: Node
var frame := 0
var step := 0
var data: Dictionary


func _initialize() -> void:
	SaveGame.enabled = false
	seed(12345)
	_new_main()


func _new_main() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


## Places `id` at the first spot (in a random order) where it fits, paying for it.
func place_any(id: String, hall := -1) -> Placeable:
	var cells: Array = main._floor.keys()
	cells.shuffle()
	for c: Vector2i in cells:
		if hall >= 0 and main._floor[c] != hall:
			continue
		for r in 4:
			if main.can_place(id, c, r):
				return main.place_object(id, c, r, true)
	return null


func log_line(text: String) -> void:
	print("[day %d %05.2fh] %s" % [main.day, main.hour(), text])


func _process(_delta: float) -> bool:
	frame += 1
	if frame < 5:
		return false
	if not is_instance_valid(main) or main.is_queued_for_deletion():
		if step == 4:
			_new_main()
			step += 1
		return false
	# A new license waits for a click and pauses the game: the player clicks on.
	if main._hud._banner_modal:
		log_line("license %d banner, clicked away" % main.license_level)
		main._hud._dismiss_banner()
	if main._day_break:
		log_line("week report, next week")
		main._start_next_day()
	match step:
		0:
			main.money = 2_000_000
			main.license_level = 4
			main.reputation = 70.0
			for id in ["slot_classic", "slot_classic", "slot_deluxe", "card_table", "roulette", "dice_table", "money_wheel", "bar", "restroom", "atm", "plant", "security"]:
				var o := place_any(id, 0)
				if o and o.def.has("dealer"):
					main.hire_dealer(o, 2)
			main.apply_upgrade("new_hall")
			main.apply_upgrade("new_sports")
			main.buy_staff_room("security")
			for id in ["slot_aqua", "slot_classic", "card_table", "security"]:
				place_any(id, 1)
			main.license_level = License.MAX_LEVEL
			for id in ["slot_progressive", "grand_piano", "wishing_fountain", "show_stage", "baccarat", "grand_wheel"]:
				var o := place_any(id, 0)
				if o == null:
					o = place_any(id, 1)
				if o and o.def.has("dealer"):
					main.hire_dealer(o, 2)
			for id in ["fan_sofa", "fan_sofa", "bet_counter", "bar"]:
				place_any(id, 2)
			main.apply_upgrade("theme:1:vip")
			main._set_speed(1.0)
			Engine.time_scale = SPEED
			log_line("built: %d objects, halls %s, kinds %s, staff %s" % [main.objects.size(), main.halls, main.hall_kinds, main.staff_rooms])
			step += 1
		1:
			if main.day >= 2 and main.hour() > 9.0:
				# Grow halls: the first one left (moves the staff rooms), the middle one
				# right (pushes the sportsbook aside), the sportsbook back.
				for id in ["left:0", "right:1", "back:2", "back:0"]:
					log_line("upgrade %s -> %s" % [id, main.apply_upgrade(id)])
				log_line("staff area %s, sports hall %s" % [main.staff_area(), main.halls[2]])
				main._tour_group()
				main._spawn_visitor("celebrity")
				for i in 3:
					main._spawn_visitor("cheater")
					main._spawn_visitor("counter")
				step += 1
		2:
			if main.day >= 2 and main.hour() > 15.0:
				# Move a group of games, sell a few things.
				var games: Array[Placeable] = []
				for o in main.objects:
					if o.def.has("game") and o.def.game.type == "slot" and main.hall_of(o) == 0:
						games.append(o)
				main._set_group(games.slice(0, 2))
				if not main._group.is_empty():
					main.start_group_move(main._group[0].position)
					main._update_group_ghosts(Vector2(main._group_moving[0].m.anchor.x + 0.5, main._group_moving[0].m.anchor.y + 3.5), [])
					var why := []
					for i in main._group_moving.size():
						var e: Dictionary = main._group_moving[i]
						why.append(main.placement_problem(e.m.id, main._group_layout[i][0], main._group_layout[i][1]))
					log_line("group drop: %s %s" % [main._drop_group(), why])
					main._cancel_modes()
				var sold := 0
				for o in main.objects.duplicate():
					if sold < 2 and o.removable and o.def.category == "decor":
						main.sell_object(o)
						sold += 1
				main.book_tournament()
				step += 1
		3:
			if main.day >= 3 and main.hour() > 13.0:
				# Save in the middle of a match day and load into a fresh scene.
				data = JSON.parse_string(JSON.stringify(main._save_data()))
				log_line("saving with %d visitors, live match %s" % [main.visitors.size(), main.live_match() != null])
				Engine.time_scale = 1.0
				main.queue_free()
				step += 1
		5:
			main._load_game(data)
			main._set_speed(1.0)
			Engine.time_scale = SPEED
			log_line("loaded: %d objects, halls %d, kinds %s, staff %s, matches %d" % [main.objects.size(), main.halls.size(), main.hall_kinds, main.staff_rooms, main.sportsbook.matches.size()])
			step += 1
		6:
			_chaos()
			if main.day > DAYS:
				log_line("money %d, reputation %.1f, stars %d, history %d weeks, license %d, tasks done %d" % [main.money,
					main.reputation, main.stars, main.history.size(), main.license_level, main.challenges.done_total])
				print("chaos actions: %s" % _chaos_done)
				print("SOAK DONE")
				Engine.time_scale = 1.0
				quit()
	return false


var _next_chaos := 0.0
var _chaos_done := {}


## Every couple of game hours one random action of the kind that breaks games:
## selling things guests use (even the betting counter mid-match), placing, moving,
## payout rates, decisions about big winners, dealers.
func _chaos() -> void:
	var now: float = main.day * 24.0 + main.hour()
	if now < _next_chaos:
		return
	_next_chaos = now + randf_range(1.0, 3.0)
	var action := randi_range(0, 8)
	_chaos_done[action] = _chaos_done.get(action, 0) + 1
	match action:
		0:  # sell something in use
			var used: Array = main.objects.filter(func(o: Placeable) -> bool: return o.removable and o.occupied_seats() > 0)
			if not used.is_empty():
				var o: Placeable = used.pick_random()
				log_line("chaos: sell %s with %d guests" % [o.id, o.occupied_seats()])
				main.sell_object(o)
		1:  # place something new somewhere
			var id: String = ["slot_classic", "slot_deluxe", "card_table", "bar", "fan_sofa", "bet_counter", "plant", "atm"].pick_random()
			var o := place_any(id)
			log_line("chaos: place %s -> %s" % [id, o != null])
		2:  # move one thing (with its guests) somewhere else
			var movable: Array = main.objects.filter(func(o: Placeable) -> bool: return o.def.has("game"))
			if not movable.is_empty():
				var o: Placeable = movable.pick_random()
				main.start_move(o, o.position)
				var cells: Array = main._floor.keys()
				cells.shuffle()
				var dropped := false
				for c: Vector2i in cells:
					if main.can_place(o.id, c, main._build_rot):
						main._ghost.set_placement(c, main._build_rot)
						main._ghost.visible = true
						main._ghost_valid = true
						dropped = main._drop_moving()
						break
				if not dropped:
					main._cancel_modes()
				log_line("chaos: move %s -> %s" % [o.id, dropped])
		3:  # payout rates
			for o in main.objects:
				if o.def.has("game") and o.def.game.has("rtp"):
					main.change_rtp(o, [-0.05, 0.05].pick_random())
		4:  # decisions about big winners
			for id in main._counters.keys():
				main._on_counter_decision(id, randf() < 0.5)
		5:  # dealers
			for o in main.objects:
				if o.def.has("dealer"):
					main.hire_dealer(o, randi_range(0, 2))
		6:  # a crowd
			main._tour_group()
			for i in 3:
				main._spawn_visitor(["cheater", "counter", "high_roller", "celebrity"].pick_random())
		7:  # upgrade a game, even one in use, then maybe move it
			var games: Array = main.objects.filter(func(o: Placeable) -> bool: return Upgrades.upgradable(o.def))
			if not games.is_empty():
				var o: Placeable = games.pick_random()
				var before := o.level
				main.upgrade_object(o)
				log_line("chaos: upgrade %s %d -> %d (%d guests)" % [o.id, before, o.level, o.occupied_seats()])
		8:  # change the ads
			main.marketing = Marketing.ORDER.pick_random()
			log_line("chaos: ads %s, tasks %s" % [main.marketing, main.challenges.rows(main._task_stats())])
