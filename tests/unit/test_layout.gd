extends TestCase
## Pure layout rules: staff rooms next to the first hall, the vault's piles, object
## footprints and their standing spots under rotation, star ratings.


func test_staff_rooms_follow_the_first_hall() -> void:
	var hall := Rect2i(0, 0, 12, 12)
	check_eq(StaffRooms.rect("security", hall), Rect2i(-6, 0, 6, 6), "security at the back")
	check_eq(StaffRooms.rect("vault", hall), Rect2i(-6, 6, 6, 6), "vault in front of it")
	check_eq(StaffRooms.area(hall), Rect2i(-6, 0, 6, 12), "both slots")
	var grown := Rect2i(-3, -3, 15, 15)  # grown left and back
	check_eq(StaffRooms.rect("vault", grown).position.x, -9, "moves left with the hall")
	check_eq(StaffRooms.door_cell("vault", grown), Vector2i(-3, StaffRooms.ROOMS.vault.door_row), "door on the hall's left column")
	check_eq(StaffRooms.at(Vector2i(-1, 2), hall), "security", "cell in the security room")
	check_eq(StaffRooms.at(Vector2i(1, 2), hall), "", "cell in the hall")


func test_staff_doors_dont_clash() -> void:
	var rows := {}
	for type: String in StaffRooms.ROOMS:
		var room: Dictionary = StaffRooms.ROOMS[type]
		var r := StaffRooms.rect(type, Rect2i(0, 0, 12, 12))
		check(room.door_row >= r.position.y and room.door_row < r.end.y, "%s's door opens into its own room" % type)
		check(not rows.has(room.door_row), "%s's door row is free" % type)
		rows[room.door_row] = true
	for type in StaffRooms.START:
		check(StaffRooms.ROOMS.has(type), "start room %s exists" % type)


func test_vault_piles_double() -> void:
	check_eq(StaffRooms.vault_piles(0), 0, "broke")
	check_eq(StaffRooms.vault_piles(StaffRooms.VAULT_FIRST_PILE - 1), 0, "just under the first pile")
	check_eq(StaffRooms.vault_piles(StaffRooms.VAULT_FIRST_PILE), 1, "the first pile")
	check_eq(StaffRooms.vault_piles(StaffRooms.VAULT_FIRST_PILE * 4), 3, "two doublings more")
	check_eq(StaffRooms.vault_piles(1 << 40), Props.VAULT_SPOTS.size(), "capped at the spots")
	check_eq(StaffRooms.vault_piles(-500), 0, "in debt")


func test_footprints_rotate() -> void:
	var d: Dictionary = Catalog.ITEMS["bet_counter"]
	for r in 4:
		var fp := Placeable.footprint(d, Vector2i(10, 10), r)
		check_eq(fp.cells.size(), d.size.x * d.size.y, "cells at rotation %d" % r)
		var cells := {}
		for c: Vector2i in fp.cells:
			cells[c] = true
		check_eq(cells.size(), fp.cells.size(), "no cell twice at rotation %d" % r)
		for a: Vector2i in fp.access:
			check(not cells.has(a), "standing spot %s outside the counter at rotation %d" % [a, r])
	var sofa := Placeable.footprint(Catalog.ITEMS["fan_sofa"], Vector2i(0, 0), 0)
	for a: Vector2i in sofa.access:
		check_eq(a.y, -1, "the sofa is reached from the screen side")


func test_catalog_is_consistent() -> void:
	for id: String in Catalog.ITEMS:
		var d: Dictionary = Catalog.ITEMS[id]
		for key in ["name", "category", "price", "upkeep", "attract", "desc", "size", "parts"]:
			check(d.has(key), "%s has %s" % [id, key])
		for seat: Dictionary in d.get("seats", []):
			for key in ["pos", "yaw", "access", "anim"]:
				check(seat.has(key), "%s seat has %s" % [id, key])
		if d.has("game"):
			check(d.game.has("type"), "%s game has a type" % id)
			if d.game.has("bet"):
				check(int(d.game.bet[0]) <= int(d.game.bet[1]), "%s bet range" % id)
		var cat: String = d.category
		var known := cat == ""
		for pair in Catalog.CATEGORIES:
			known = known or pair[0] == cat
		check(known, "%s's category %s is a shop tab" % [id, cat])


func test_stars_grow_with_the_casino() -> void:
	var low := Rating.stars_for(30.0, 0, 0.0)
	var high := Rating.stars_for(90.0, 10_000_000, 1.0)
	check_eq(low, 1, "a poor casino")
	check_eq(high, Rating.MAX_STARS, "a great one")


func test_stars_come_one_at_a_time() -> void:
	check_eq(Rating.next_stars(5, 3, 3, Rating.TOP_DAYS), 4, "one up per review")
	check_eq(Rating.next_stars(3, 5, 5, 0), 3, "down at once")
	check_eq(Rating.next_stars(4, 4, 4, 0), 4, "no change")


func test_the_first_top_star_takes_days() -> void:
	check_eq(Rating.next_stars(5, 4, 4, Rating.TOP_DAYS - 1), 4, "a day short")
	check_eq(Rating.next_stars(5, 4, 4, Rating.TOP_DAYS), 5, "enough days")
	check_eq(Rating.next_stars(5, 4, 5, 0), 5, "won back without waiting")
	check_eq(Rating.top_days_after(3, 5), 4, "a day that meets the needs counts")
	check_eq(Rating.top_days_after(3, 4), 3 - Rating.TOP_DAYS_LOST, "a day that doesn't takes some back")
	check_eq(Rating.top_days_after(1, 2), 0, "never below zero")
	check_eq(Rating.top_days_after(Rating.TOP_DAYS, 5), Rating.TOP_DAYS, "stops at the goal")
