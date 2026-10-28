class_name Halls
extends RefCounted
## The casino's halls as data: their rectangles on the grid (x right, z towards the
## street; every hall's front is on row DEPTH), themes, kinds ("" for the casino,
## "sports" for the sportsbook) and how they grow. Prices and size rules live here;
## whether the license allows an upgrade, and drawing the halls, are Main's.
##
## Upgrades: "back:<i>", "left:<i>", "right:<i>" (EXPAND_STEP cells), "new_hall",
## "new_sports" (the next plot, right of the last hall), "theme:<i>:<theme>".
## Growing a hall in the middle pushes the halls on that side away.

const START := Rect2i(0, 0, 12, 12)
const DEPTH := 12  # rows from the back of the first hall to the street
const EXPAND_STEP := 3
const MAX_SIZE := Vector2i(27, 27)
const MAX := 8
const NEW_WIDTH := 10
const NEW_PRICE := 8000  # times the halls there are already
const EXPAND_PRICE := 2000  # plus EXPAND_PRICE_STEP per expansion bought before
const EXPAND_PRICE_STEP := 1500
const SPORTS_EXTRA := 5000  # a sportsbook costs this over a plain hall
const THEME_PRICE := 3000
const KINDS: Array[String] = ["", "sports"]

var rects: Array[Rect2i] = [START]
var themes: Array[String] = [""]
var kinds: Array[String] = [""]
var expansions := 0


func count() -> int:
	return rects.size()


func bounds() -> Rect2i:
	var b := rects[0]
	for r in rects:
		b = b.merge(r)
	return b


func area() -> int:
	var a := 0
	for r in rects:
		a += r.get_area()
	return a


func has_kind(kind: String) -> bool:
	return kind in kinds


## The plot where the next hall goes: right of the last one.
func plot() -> Rect2i:
	return Rect2i(rects[-1].end.x, 0, NEW_WIDTH, DEPTH)


static func expansions_of(i: int) -> Array[String]:
	return ["back:%d" % i, "left:%d" % i, "right:%d" % i]


func price(id: String) -> int:
	if id == "new_hall":
		return NEW_PRICE * count()
	if id == "new_sports":
		return price("new_hall") + SPORTS_EXTRA
	if id.begins_with("theme:"):
		return THEME_PRICE
	return EXPAND_PRICE + EXPAND_PRICE_STEP * expansions


## Whether the upgrade fits the rules of the halls themselves (count, size, a new
## theme). `max_halls` is what the license allows.
func fits(id: String, max_halls: int) -> bool:
	if id == "new_hall":
		return count() < mini(MAX, max_halls)
	if id == "new_sports":
		return fits("new_hall", max_halls) and not has_kind("sports")
	if id.begins_with("theme:"):
		return themes[int(id.get_slice(":", 1))] != id.get_slice(":", 2)
	var after: Rect2i = change(id).after
	return after.size.x <= MAX_SIZE.x and after.size.y <= MAX_SIZE.y


## What an upgrade does: {hall: its index (count() for a new hall), before, after}.
func change(id: String) -> Dictionary:
	if id == "new_hall" or id == "new_sports":
		return {"hall": count(), "before": Rect2i(), "after": plot()}
	var i := int(id.get_slice(":", 1))
	var r := rects[i]
	var after := r
	if id.begins_with("back:"):
		after = r.grow_side(SIDE_TOP, EXPAND_STEP)
	elif id.begins_with("left:"):
		after = r.grow_side(SIDE_LEFT, EXPAND_STEP)
	elif id.begins_with("right:"):
		after = r.grow_side(SIDE_RIGHT, EXPAND_STEP)
	return {"hall": i, "before": r, "after": after}


## The floor an upgrade adds: the part of `after` outside `before`.
func added(id: String) -> Rect2i:
	var c := change(id)
	var before: Rect2i = c.before
	var after: Rect2i = c.after
	if not before.has_area():
		return after
	if after.position.x < before.position.x:
		return Rect2i(after.position.x, after.position.y, before.position.x - after.position.x, after.size.y)
	if after.end.x > before.end.x:
		return Rect2i(before.end.x, after.position.y, after.end.x - before.end.x, after.size.y)
	return Rect2i(after.position.x, after.position.y, after.size.x, before.position.y - after.position.y)


## The halls an upgrade pushes aside: {boundary, dx} (everything left of the
## boundary for dx < 0, from it on for dx > 0), or {} when none moves.
func push(id: String) -> Dictionary:
	if not (id.begins_with("left:") or id.begins_with("right:")):
		return {}
	var i := int(id.get_slice(":", 1))
	if id.begins_with("left:") and i > 0:
		return {"boundary": rects[i].position.x, "dx": -EXPAND_STEP}
	if id.begins_with("right:") and i < count() - 1:
		return {"boundary": rects[i].end.x, "dx": EXPAND_STEP}
	return {}


## Applies an upgrade to the halls (no checks: see fits()); returns what push(id)
## said before, so the caller can move the halls' contents the same way.
func apply(id: String) -> Dictionary:
	var c := change(id)
	var moved := push(id)
	if not moved.is_empty():
		shift(moved.boundary, moved.dx)
	if c.hall == count():
		rects.append(c.after)
		themes.append("")
		kinds.append("sports" if id == "new_sports" else "")
	elif id.begins_with("theme:"):
		themes[c.hall] = id.get_slice(":", 2)
	else:
		rects[c.hall] = c.after
		expansions += 1
	return moved


## Moves the halls on one side of column `boundary` by `dx`.
func shift(boundary: int, dx: int) -> void:
	for j in rects.size():
		var x := rects[j].position.x
		if (x < boundary) if dx < 0 else (x >= boundary):
			rects[j].position.x += dx


func to_save() -> Dictionary:
	var out := []
	for r in rects:
		out.append([r.position.x, r.position.y, r.size.x, r.size.y])
	return {"halls": out, "hall_themes": themes, "hall_kinds": kinds, "expansions": expansions}


## Reads what to_save() wrote. Themes not in `known_themes` and unknown kinds fall
## back to a plain hall, so a save outlives a renamed theme.
func from_save(d: Dictionary, known_themes: Array) -> void:
	rects.clear()
	for r: Array in d.get("halls", [[START.position.x, START.position.y, START.size.x, START.size.y]]):
		rects.append(Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])))
	var saved_themes: Array = (d.get("hall_themes", []) as Array).duplicate()
	var saved_kinds: Array = (d.get("hall_kinds", []) as Array).duplicate()
	themes.clear()
	kinds.clear()
	for i in rects.size():
		var theme := String(saved_themes[i]) if i < saved_themes.size() else ""
		themes.append(theme if theme in known_themes else "")
		var kind := String(saved_kinds[i]) if i < saved_kinds.size() else ""
		kinds.append(kind if kind in KINDS else "")
	expansions = int(d.get("expansions", 0))
