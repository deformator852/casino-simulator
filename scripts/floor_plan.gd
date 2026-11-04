class_name FloorPlan
extends RefCounted
## The building grid: which cells are floor (and of which hall), which are taken by
## objects, which must stay walkable, and the rules for placing an item there. Main
## fills it when the halls are built and keeps it up to date as objects come and go.
## Paths are Main's (A*), so the rule that every seat stays reachable is checked there.

## Why an item can't go somewhere (check() returns "" when it can).
const NO_FLOOR := "floor"  # off the halls, or on a doorway or the entrance
const TAKEN := "taken"  # another object, or a seat's standing spot
const NO_ACCESS := "access"  # a seat's standing spot is blocked
const NO_WALL := "wall"  # a wall item needs a wall of its hall right behind it
const WRONG_HALL := "hall"  # sportsbook items only in the sportsbook, casino games never there

var floor := {}  # Vector2i -> hall index
var occupied := {}  # Vector2i -> the object on it
var reserved := {}  # Vector2i -> how many seats are reached from it
var keep_clear := {}  # doorways, the entrance, staff doors: floor nothing may stand on
var doorways := {}  # the keep_clear cells between halls
var wall_taken := {}  # cells just outside a wall that holds something (the sportsbook's screen)
var front := Halls.DEPTH  # the first row of the street


func clear_floor() -> void:
	floor.clear()
	keep_clear.clear()
	doorways.clear()
	wall_taken.clear()


func buildable(c: Vector2i) -> bool:
	return floor.has(c) and not keep_clear.has(c)


## Whether a seat may be reached from `c`. A doorway between halls may serve: nothing
## can ever be built on it, so the spot stays free and the way through stays open.
func can_stand(c: Vector2i) -> bool:
	return buildable(c) or doorways.has(c)


## Why item `d` can't stand on footprint `fp` (Placeable.footprint) turned by `r`,
## or "" if it can. `kinds` are the halls' kinds. People don't count: whoever stands
## there steps aside when it is placed (Main._move_people_off()).
func check(d: Dictionary, fp: Dictionary, r: int, kinds: Array[String]) -> String:
	for c: Vector2i in fp.cells:
		if not buildable(c):
			return NO_FLOOR
		if occupied.has(c) or (reserved.has(c) and not d.get("walkable", false)):
			return TAKEN
	for c: Vector2i in fp.access:
		if not can_stand(c) or (occupied.has(c) and not _walkable(occupied[c])) or c in fp.cells:
			return NO_ACCESS
	if d.get("wall", false) and not against_wall(fp.cells, r):
		return NO_WALL
	if not kind_ok(d, fp.cells, kinds):
		return WRONG_HALL
	return ""


## Whether people can pass through what stands on a cell (see Catalog: "walkable").
static func _walkable(obj: Variant) -> bool:
	return obj is Placeable and (obj as Placeable).def.get("walkable", false)


## Whether the back row of `cells` (an item turned by `r`) has a wall right behind it:
## an outer one or the partition to another hall, but not a doorway, the street side or
## a part of the wall that holds something else. All of it in one hall: doors don't
## run across a partition.
func against_wall(cells: Array, r: int) -> bool:
	var b := Basis(Vector3.UP, r * PI * 0.5) * Vector3(0, 0, -1)
	var behind := Vector2i(roundi(b.x), roundi(b.z))
	for c: Vector2i in cells:
		if floor.get(c, -1) != floor.get(cells[0], -1):
			return false
		# Only the back row: deeper items have their own cells behind the front ones.
		if (c + behind) in cells:
			continue
		var back := c + behind
		if back.y >= front or keep_clear.has(back) or wall_taken.has(back) or floor.get(back, -1) == floor.get(c, -1):
			return false
	return true


## Sportsbook items only in the sportsbook; casino games never there.
func kind_ok(d: Dictionary, cells: Array, kinds: Array[String]) -> bool:
	var sports_only: bool = d.get("sports_only", false)
	var casino_game: bool = not sports_only and d.has("game") and d.game.has("bet")
	for c: Vector2i in cells:
		var in_sports := kinds[floor[c]] == "sports"
		if (sports_only and not in_sports) or (casino_game and in_sports):
			return false
	return true


func occupy(obj: Variant, cells: Array, access: Array) -> void:
	for c: Vector2i in cells:
		occupied[c] = obj
	for c: Vector2i in access:
		reserved[c] = reserved.get(c, 0) + 1


func vacate(cells: Array, access: Array) -> void:
	for c: Vector2i in cells:
		occupied.erase(c)
	for c: Vector2i in access:
		reserved[c] = reserved.get(c, 0) - 1
		if reserved[c] <= 0:
			reserved.erase(c)


## A vector on the floor turned by quarter turns, the same way objects turn.
static func turn(v: Vector2, steps: int) -> Vector2:
	var w := Basis(Vector3.UP, steps * PI * 0.5) * Vector3(v.x, 0, v.y)
	return Vector2(snappedf(w.x, 0.5), snappedf(w.z, 0.5))


## Where a carried group lands: each member {id, off (its center from the group's
## pivot), rot} turned `steps` quarter turns with the group, the pivot following the
## `cursor` less the turned `grab` (where the group was picked up). Returns
## [anchor, rot] per member, in order.
static func arrange(members: Array, cursor: Vector2, grab: Vector2, steps: int) -> Array:
	var g := turn(grab, steps)
	var pivot := Vector2(roundi(cursor.x - g.x), roundi(cursor.y - g.y))
	var out := []
	for m: Dictionary in members:
		var r := posmod(int(m.rot) + steps, 4)
		var rs := Placeable.rotated_size(Catalog.ITEMS[m.id], r)
		var center: Vector2 = pivot + turn(m.off, steps)
		out.append([Vector2i(roundi(center.x - rs.x * 0.5), roundi(center.y - rs.y * 0.5)), r])
	return out
