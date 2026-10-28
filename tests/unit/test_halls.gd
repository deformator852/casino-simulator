extends TestCase
## Halls: prices, size rules, the next plot, the floor an expansion adds, neighbours
## pushed aside, saving.


func _three_halls() -> Halls:
	var h := Halls.new()
	h.apply("new_hall")
	h.apply("new_sports")
	return h


func test_prices() -> void:
	var h := Halls.new()
	check_eq(h.price("new_hall"), Halls.NEW_PRICE, "the second hall")
	check_eq(h.price("new_sports"), Halls.NEW_PRICE + Halls.SPORTS_EXTRA, "a sportsbook costs more")
	check_eq(h.price("back:0"), Halls.EXPAND_PRICE, "the first expansion")
	h.apply("back:0")
	check_eq(h.price("left:0"), Halls.EXPAND_PRICE + Halls.EXPAND_PRICE_STEP, "each expansion costs more")
	h.apply("new_hall")
	check_eq(h.price("new_hall"), Halls.NEW_PRICE * 2, "each hall costs more")
	check_eq(h.price("theme:0:vip"), Halls.THEME_PRICE, "a theme")


func test_new_halls_go_right() -> void:
	var h := _three_halls()
	check_eq(h.count(), 3, "three halls")
	check_eq(h.rects[1], Rect2i(Halls.START.end.x, 0, Halls.NEW_WIDTH, Halls.DEPTH), "the second next to the first")
	check_eq(h.kinds, ["", "", "sports"] as Array[String], "kinds")
	check_eq(h.plot().position.x, h.rects[2].end.x, "the plot after the last")
	check(not h.fits("new_sports", 8), "one sportsbook")
	check(h.fits("new_hall", 8), "room for more halls")
	check(not h.fits("new_hall", 3), "the license's limit")


func test_size_limit() -> void:
	var h := Halls.new()
	var grown := 0
	while h.fits("back:0", 8):
		h.apply("back:0")
		grown += 1
	check_eq(h.rects[0].size.y, Halls.START.size.y + grown * Halls.EXPAND_STEP, "grew back")
	check(h.rects[0].size.y <= Halls.MAX_SIZE.y, "within the limit")
	check(h.rects[0].size.y + Halls.EXPAND_STEP > Halls.MAX_SIZE.y, "up to the limit")
	check_eq(h.expansions, grown, "expansions counted")


func test_added_floor() -> void:
	var h := Halls.new()
	check_eq(h.added("back:0"), Rect2i(0, -Halls.EXPAND_STEP, 12, Halls.EXPAND_STEP), "a strip at the back")
	check_eq(h.added("left:0"), Rect2i(-Halls.EXPAND_STEP, 0, Halls.EXPAND_STEP, 12), "a strip on the left")
	check_eq(h.added("right:0"), Rect2i(12, 0, Halls.EXPAND_STEP, 12), "a strip on the right")
	check_eq(h.added("new_hall"), h.plot(), "a new hall is all new")


func test_middle_hall_pushes_neighbours() -> void:
	var h := _three_halls()
	var before := h.rects.duplicate()
	check(h.push("right:2").is_empty(), "the last hall pushes nobody right")
	check(h.push("left:0").is_empty(), "the first hall pushes nobody left")
	var moved := h.apply("right:1")
	check_eq(moved, {"boundary": before[1].end.x, "dx": Halls.EXPAND_STEP}, "what moved")
	check_eq(h.rects[0], before[0], "the first stays")
	check_eq(h.rects[1].size.x, before[1].size.x + Halls.EXPAND_STEP, "the middle grew")
	check_eq(h.rects[2].position.x, before[2].position.x + Halls.EXPAND_STEP, "the last moved away")
	check_eq(h.rects[1].end.x, h.rects[2].position.x, "still side by side")
	h.apply("left:1")
	check_eq(h.rects[0].position.x, before[0].position.x - Halls.EXPAND_STEP, "growing left pushes the first hall left")
	check_eq(h.rects[0].end.x, h.rects[1].position.x, "still side by side")


func test_themes() -> void:
	var h := Halls.new()
	check(h.fits("theme:0:vip", 8), "a new theme")
	h.apply("theme:0:vip")
	check_eq(h.themes[0], "vip", "set")
	check(not h.fits("theme:0:vip", 8), "the same theme again")
	check_eq(h.expansions, 0, "a theme isn't an expansion")


func test_save_round_trip() -> void:
	var h := _three_halls()
	h.apply("back:1")
	h.apply("theme:1:retro")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(h.to_save()))
	saved.hall_themes[0] = "no_such_theme"
	saved.hall_kinds[1] = "no_such_kind"
	var back := Halls.new()
	back.from_save(saved, ["", "vip", "retro", "oriental"])
	check_eq(back.rects, h.rects, "rectangles")
	check_eq(back.themes, ["", "retro", ""] as Array[String], "themes, the unknown one dropped")
	check_eq(back.kinds, ["", "", "sports"] as Array[String], "kinds, the unknown one dropped")
	check_eq(back.expansions, h.expansions, "expansions")
	var old := Halls.new()
	old.from_save({"halls": [[0, 0, 12, 12]], "hall_themes": [""], "expansions": 2}, [""])
	check_eq(old.kinds, [""] as Array[String], "a save from before hall kinds")
