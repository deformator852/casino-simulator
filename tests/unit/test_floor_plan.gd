extends TestCase
## FloorPlan: where items may stand, and why not.


## Two halls side by side: hall 0 is x 0..5, hall 1 (the sportsbook) x 6..11, rows 0..5;
## the street starts at row 6. The doorway between them is kept clear.
func _plan() -> FloorPlan:
	var p := FloorPlan.new()
	p.front = 6
	for x in 12:
		for z in 6:
			p.floor[Vector2i(x, z)] = 0 if x < 6 else 1
	p.keep_clear[Vector2i(5, 3)] = true
	p.keep_clear[Vector2i(6, 3)] = true
	p.doorways[Vector2i(5, 3)] = true
	p.doorways[Vector2i(6, 3)] = true
	return p


const KINDS: Array[String] = ["", "sports"]


func _check(p: FloorPlan, id: String, a: Vector2i, r := 0) -> String:
	var d: Dictionary = Catalog.ITEMS[id]
	return p.check(d, Placeable.footprint(d, a, r), r, KINDS)


func test_floor_and_doorways() -> void:
	var p := _plan()
	check_eq(_check(p, "plant", Vector2i(1, 1)), "", "on the floor")
	check_eq(_check(p, "plant", Vector2i(20, 1)), FloorPlan.NO_FLOOR, "off the halls")
	check_eq(_check(p, "plant", Vector2i(5, 3)), FloorPlan.NO_FLOOR, "in a doorway")


func test_taken() -> void:
	var p := _plan()
	p.occupy("something", [Vector2i(2, 2)], [Vector2i(2, 3)])
	check_eq(_check(p, "plant", Vector2i(2, 2)), FloorPlan.TAKEN, "on another object")
	check_eq(_check(p, "plant", Vector2i(2, 3)), FloorPlan.TAKEN, "on a seat's standing spot")


func test_seats_need_room_to_stand() -> void:
	var p := _plan()
	# A slot machine (1x2 with its stool) is reached from the cell in front of the stool.
	check_eq(_check(p, "slot_classic", Vector2i(1, 1)), "", "room in front")
	p.occupy("something", [Vector2i(1, 3)], [])
	check_eq(_check(p, "slot_classic", Vector2i(1, 1)), FloorPlan.NO_ACCESS, "the spot in front is taken")


## Right up to a partition, on either side of its doorway; the street door and staff
## doors (keep_clear, but no doorway) can't be stood on, and nothing stands in a doorway.
func test_a_seat_may_be_reached_from_a_doorway() -> void:
	var p := _plan()
	check_eq(_check(p, "slot_classic", Vector2i(5, 4), 2), "", "below it, this side of the partition")
	check_eq(_check(p, "atm", Vector2i(6, 4), 2), "", "below it, the other side (the sportsbook: no slots)")
	check_eq(_check(p, "slot_classic", Vector2i(5, 1)), "", "above it")
	check_eq(_check(p, "slot_classic", Vector2i(5, 2)), FloorPlan.NO_FLOOR, "the machine itself not in it")
	p.keep_clear[Vector2i(2, 3)] = true
	check_eq(_check(p, "slot_classic", Vector2i(2, 1)), FloorPlan.NO_ACCESS, "not from the street door's lane")


func test_wall_items() -> void:
	var p := _plan()
	# A restroom (2x1) has its back to -z: row 0 backs onto the outer wall.
	check_eq(_check(p, "restroom", Vector2i(1, 0)), "", "against the back wall")
	check_eq(_check(p, "restroom", Vector2i(1, 2)), FloorPlan.NO_WALL, "in the middle of the hall")
	check(not p.against_wall([Vector2i(1, 5), Vector2i(2, 5)], 2), "not with the back to the street")
	# Only the back row counts for deeper items.
	check(p.against_wall([Vector2i(1, 0), Vector2i(1, 1)], 0), "two rows deep")


## r = 3 turns the back to +x, r = 1 to -x.
func test_a_partition_is_a_wall_but_a_doorway_is_not() -> void:
	var p := _plan()
	check(p.against_wall([Vector2i(5, 0), Vector2i(5, 1)], 3), "this side of the partition")
	check(p.against_wall([Vector2i(6, 0), Vector2i(6, 1)], 1), "the other side of it")
	check(not p.against_wall([Vector2i(4, 0), Vector2i(4, 1)], 3), "a cell away from it")
	check(not p.against_wall([Vector2i(5, 2), Vector2i(5, 3)], 3), "the doorway is no wall")
	check(not p.against_wall([Vector2i(5, 0), Vector2i(6, 0)], 0), "not across the partition")


func test_hall_kinds() -> void:
	var p := _plan()
	check_eq(_check(p, "slot_classic", Vector2i(8, 1)), FloorPlan.WRONG_HALL, "no slots in the sportsbook")
	check_eq(_check(p, "fan_sofa", Vector2i(1, 1)), FloorPlan.WRONG_HALL, "sofas only in the sportsbook")
	check_eq(_check(p, "fan_sofa", Vector2i(8, 1)), "", "a sofa in the sportsbook")
	check_eq(_check(p, "plant", Vector2i(8, 1)), "", "decor anywhere")


func test_shared_standing_spots() -> void:
	var p := _plan()
	p.occupy("a", [Vector2i(1, 1)], [Vector2i(1, 2)])
	p.occupy("b", [Vector2i(1, 3)], [Vector2i(1, 2)])
	p.vacate([Vector2i(1, 1)], [Vector2i(1, 2)])
	check(p.reserved.has(Vector2i(1, 2)), "still reserved for the other seat")
	p.vacate([Vector2i(1, 3)], [Vector2i(1, 2)])
	check(not p.reserved.has(Vector2i(1, 2)), "free when nobody needs it")


func _centers(layout: Array, members: Array) -> Array:
	var out := []
	for i in layout.size():
		var rs := Placeable.rotated_size(Catalog.ITEMS[members[i].id], layout[i][1])
		out.append(Vector2(layout[i][0]) + Vector2(rs) * 0.5)
	return out


func test_group_layout() -> void:
	# Two objects picked up as the game does: offsets of their centers from a pivot.
	var placed := [["slot_classic", Vector2i(8, 10), 0], ["card_table", Vector2i(11, 10), 0]]
	var pivot := Vector2(9, 11)
	var members := []
	for p: Array in placed:
		var rs := Placeable.rotated_size(Catalog.ITEMS[p[0]], p[2])
		var center := Vector2(p[1]) + Vector2(rs) * 0.5
		members.append({"id": p[0], "off": center - pivot, "rot": p[2]})
	var base := FloorPlan.arrange(members, pivot, Vector2.ZERO, 0)
	for i in placed.size():
		check_eq(base[i][0], placed[i][1], "put back where it was (%d)" % i)
	var moved := FloorPlan.arrange(members, pivot + Vector2(3, -2), Vector2.ZERO, 0)
	for i in members.size():
		check_eq(moved[i][0] - base[i][0], Vector2i(3, -2), "everybody moves along (%d)" % i)
	check_eq(FloorPlan.arrange(members, pivot, Vector2.ZERO, 4), base, "four quarter turns")
	var turned := FloorPlan.arrange(members, pivot, Vector2.ZERO, 1)
	var c0 := _centers(base, members)
	var c1 := _centers(turned, members)
	# Snapping to the grid may shift a turned object by half a cell on each axis.
	check_near(c1[0].distance_to(c1[1]), c0[0].distance_to(c0[1]), 1.0, "the group keeps its shape")
	for i in members.size():
		check_eq(turned[i][1], 1, "each object turns with the group (%d)" % i)
	check_eq(FloorPlan.turn(Vector2(1, 0), 1), Vector2(0, -1), "a quarter turn")
	check_eq(FloorPlan.turn(Vector2(1, 0), 2), Vector2(-1, 0), "half a turn")
