extends Node3D
## Casino tycoon prototype: grid building, guests, economy and the day cycle.
##
## Grid: cells are 1x1 m, cell (x, z) covers world [x, x+1] x [z, z+1].
## Rows 0..H-1 are the casino floor, row H is the front wall (with the door),
## row H+1 is the street where guests arrive and leave.

## Size of the first hall in cells. The front wall with the door is always at
## row H; halls grow backwards (negative z) and sideways, see "halls" below.
const W := 12
const H := 12
## Hall expansion: cells added per step, limits and prices.
const EXPAND_STEP := 3
const MAX_HALL_SIZE := Vector2i(24, 24)
const MAX_HALLS := 3
const NEW_HALL_WIDTH := 10
## Rows of the doorway between neighbouring halls.
const HALL_DOOR_ROWS: Array[int] = [H - 3, H - 4]
const DOOR_X: Array[int] = [W / 2 - 1, W / 2]
const DAY_LENGTH := 240.0
## Part of the day after which the doors close: no new guests, the others
## finish their round and leave; whoever is left goes home at the end of the day.
const LAST_CALL := 0.94
const RENT := 100
const START_MONEY := 6000
const WALL_HEIGHT := 3.0
## Temporary: logs object drags to the console/log while the controls are being tuned.
const DEBUG_DRAG := true

const COLOR_OK := Color(0.3, 1.0, 0.45, 0.45)
const COLOR_BAD := Color(1.0, 0.25, 0.25, 0.45)
const COLOR_ACCESS := Color(0.3, 0.65, 1.0, 0.45)
const COLOR_SELECT := Color(1.0, 0.8, 0.3, 0.45)

var money := START_MONEY
var reputation := 50.0
var day := 1
var day_time := 0.0
var today := {"bets": 0, "payouts": 0, "fees": 0, "lost": 0, "guests": 0}

var objects: Array[Placeable] = []
## Halls from left to right; neighbours share a partition with a doorway.
var halls: Array[Rect2i] = [Rect2i(0, 0, W, H)]
var expansions := 0
var visitors: Array[Visitor] = []

var _astar := AStarGrid2D.new()
var _occupied := {}  # Vector2i -> Placeable
var _reserved := {}  # Vector2i -> int, seat access cells that must stay walkable
var _cam: CameraRig
var _hud: Hud
var _walls: Array[Dictionary] = []
var _grid_overlay: Node3D
var _grid_mat: ShaderMaterial
var _room_root: Node3D  # floor, walls, lights: rebuilt when the halls change
var _floor := {}  # Vector2i -> hall index
var _keep_clear := {}  # Vector2i cells next to doorways that can't be built on
var _quads: Array[MeshInstance3D] = []
var _quad_mats := {}
var _ghost: Placeable
var _ghost_mat_ok: StandardMaterial3D
var _ghost_mat_bad: StandardMaterial3D
var _ghost_valid := false
var _build_id := ""
var _build_rot := 0
var _sell_mode := false
var _move_pick := false  # move mode: the next click on an object picks it up
var _moving := {}  # picked-up object while moving it
var _drag_move := false  # moving by holding the right mouse button
var _grab_offset: Variant = null  # Vector3 from the grabbed point to the object center
var _grab_y := 0.0  # height of the grabbed point; the cursor is tracked on that plane
var _press_obj: Placeable  # object under the cursor when a mouse button went down
var _press_button := MOUSE_BUTTON_NONE
var _press_pos := Vector2.ZERO
var _press_point := Vector3.ZERO  # point of the object under the cursor at the press
var _drag_button := MOUSE_BUTTON_NONE  # button held while dragging an object
var _speed_before_menu := 1.0
var _speed_before_pause := 1.0
var _speed_before_report := 1.0
## Between days: the game is paused until the player starts the next day.
var _day_break := false
var _closing := false
var _rep_at_day_start := 50.0
var _selected: Placeable
var _spawn_timer := 2.0
## Guests who left for lack of seats since the last "no seats" toast, see visitor_turned_away().
var _lost_unreported := 0
var _lost_toast_ms := -100000
var _lost_toast_queued := false
var _ui_timer := 0.0


func _ready() -> void:
	randomize()
	Lang.setup()
	# The UI is laid out for 1600x900; smaller windows scale it down instead of
	# letting the panels cover the casino floor.
	get_window().content_scale_size = Vector2i(1600, 900)
	_setup_environment()
	_setup_overlay()
	_setup_entrance()
	_astar.cell_size = Vector2.ONE
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_build_halls()

	_cam = CameraRig.new()
	add_child(_cam)
	_cam.setup(Vector3(W * 0.5, 0, H * 0.5 + 1), Rect2(0, 0, W, H), maxf(W, H) * 0.9 + 4.0)

	_hud = Hud.new()
	add_child(_hud)
	_hud.build_requested.connect(_on_build_requested)
	_hud.speed_requested.connect(_set_speed)
	_hud.sell_selected_requested.connect(func() -> void: if _selected: sell_object(_selected))
	_hud.move_selected_requested.connect(func() -> void: if _selected: start_move(_selected))
	_hud.menu_toggled.connect(_on_menu_toggled)
	_hud.next_day_requested.connect(_start_next_day)
	_hud.expand_requested.connect(_on_expand_requested)

	_cam.set_bounds(_floor_bounds())
	_refresh_expansions()
	_place_starter()
	_hud.toast(tr("MSG_WELCOME"))


# --- world setup -------------------------------------------------------------

func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.02, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.52, 0.72)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -35, 0)
	sun.light_color = Color(1.0, 0.92, 0.82)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	add_child(sun)



## Street and velvet ropes in front of the door; they never change.
func _setup_entrance() -> void:
	var street := MeshInstance3D.new()
	var street_mesh := PlaneMesh.new()
	street_mesh.size = Vector2(120, 14)
	street.mesh = street_mesh
	street.position = Vector3(W * 0.5, -0.01, H + 7)
	street.material_override = _flat_mat(Color(0.09, 0.09, 0.1))
	add_child(street)
	for x in [DOOR_X[0] - 0.4, DOOR_X[-1] + 1.4]:
		for dz in [0.6, 1.55, 2.5]:
			_spawn_asset("Fence_07", Vector3(x, 0, H + dz))
		for dz in [1.08, 2.03]:
			_spawn_asset("Fence_08", Vector3(x, 0, H + dz), PI * 0.5)


# --- halls -------------------------------------------------------------------

## Rebuilds floor, walls, lights, the build grid and pathfinding from `halls`.
func _build_halls() -> void:
	if _room_root:
		_room_root.free()
	_room_root = Node3D.new()
	add_child(_room_root)
	_walls.clear()
	_floor.clear()
	_keep_clear.clear()
	for i in halls.size():
		var r := halls[i]
		for x in range(r.position.x, r.end.x):
			for z in range(r.position.y, r.end.y):
				_floor[Vector2i(x, z)] = i
	for i in range(1, halls.size()):
		var x := halls[i].position.x
		for z in HALL_DOOR_ROWS:
			_keep_clear[Vector2i(x - 1, z)] = true
			_keep_clear[Vector2i(x, z)] = true
	for c in _grid_overlay.get_children():
		c.free()
	for r in halls:
		_build_hall_floor(r)
	_build_walls()
	_build_grid()


func _build_hall_floor(r: Rect2i) -> void:
	# Carpet tiles are 6x6 m, stretched slightly if the hall isn't a multiple of 6.
	var nx := ceili(r.size.x / 6.0)
	var nz := ceili(r.size.y / 6.0)
	var tile_size := Vector2(float(r.size.x) / nx, float(r.size.y) / nz)
	for i in nx:
		for j in nz:
			var tile := _spawn_asset("Floor_01", Vector3(r.position.x + tile_size.x * (i + 0.5), 0,
				r.position.y + tile_size.y * (j + 0.5)), 0.0, _room_root)
			tile.scale = Vector3(tile_size.x / 6.0, 1, tile_size.y / 6.0)

	var lights := [[Vector2(0.25, 0.1), Color(1.0, 0.3, 0.7)], [Vector2(0.75, 0.1), Color(0.6, 0.3, 1.0)],
		[Vector2(0.1, 0.5), Color(0.2, 0.8, 1.0)], [Vector2(0.9, 0.5), Color(1.0, 0.7, 0.25)],
		[Vector2(0.2, 0.83), Color(1.0, 0.85, 0.6)], [Vector2(0.8, 0.83), Color(1.0, 0.5, 0.8)]]
	for l in lights:
		var f: Vector2 = l[0]
		var omni := OmniLight3D.new()
		omni.position = Vector3(r.position.x + r.size.x * f.x, 2.6, r.position.y + r.size.y * f.y)
		omni.light_color = l[1]
		omni.light_energy = 1.6
		omni.omni_range = minf(9.0, maxf(r.size.x, r.size.y) * 0.6)
		_room_root.add_child(omni)

	var plane := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(r.size)
	plane.mesh = pm
	plane.material_override = _grid_mat
	plane.position = Vector3(r.position.x + r.size.x * 0.5, 0.015, r.position.y + r.size.y * 0.5)
	_grid_overlay.add_child(plane)


## Outer walls go around the union of the halls (with the street door);
## halls are split by low partitions with a doorway.
func _build_walls() -> void:
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.16, 0.09, 0.2)
	wall_mat.roughness = 0.8
	# Edges keyed by [direction, line, partition]; values are cell offsets along the line.
	var edges := {}
	var dirs: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
	for c: Vector2i in _floor:
		for d in 4:
			var n: Vector2i = c + dirs[d]
			var partition := false
			if _floor.has(n):
				if _floor[n] == _floor[c] or d != 0 or c.y in HALL_DOOR_ROWS:
					continue
				partition = true
			elif d == 2 and c.y == H - 1 and c.x in DOOR_X:
				continue
			var line := (c.x + 1 if d == 0 else c.x) if d < 2 else (c.y + 1 if d == 2 else c.y)
			var key := [d, line, partition]
			if not edges.has(key):
				edges[key] = []
			edges[key].append(c.y if d < 2 else c.x)
	var t := 0.3
	for key: Array in edges:
		var d: int = key[0]
		var line: int = key[1]
		var partition: bool = key[2]
		var along: Array = edges[key]
		along.sort()
		var runs: Array[Vector2i] = []  # [start, end)
		for v: int in along:
			if not runs.is_empty() and runs[-1].y == v:
				runs[-1].y = v + 1
			else:
				runs.append(Vector2i(v, v + 1))
		var normal := Vector3(dirs[d].x, 0, dirs[d].y)
		for run in runs:
			var length := float(run.y - run.x)
			var mid := (run.x + run.y) * 0.5
			if partition:
				_add_partition(Vector3(line, 0, mid), Vector3(0.15, 1.1, length), wall_mat)
				continue
			var size := Vector3(t, WALL_HEIGHT, length + 2 * t) if d < 2 else Vector3(length + 2 * t, WALL_HEIGHT, t)
			var base := (Vector3(line, 0, mid) if d < 2 else Vector3(mid, 0, line)) + normal * t * 0.5
			var wall := _add_wall(base, size, normal, normal.dot(Vector3(line, 0, line)), wall_mat)
			_add_neon_signs(wall, d, line, run)


func _add_wall(base: Vector3, size: Vector3, normal: Vector3, plane: float, mat: Material) -> Dictionary:
	var pivot := Node3D.new()
	pivot.position = base
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.position.y = size.y * 0.5
	mi.material_override = mat
	pivot.add_child(mi)
	_room_root.add_child(pivot)
	var wall := {"node": pivot, "normal": normal, "plane": plane, "extras": []}
	_walls.append(wall)
	return wall


func _add_partition(base: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.position = base + Vector3(0, size.y * 0.5, 0)
	mi.material_override = mat
	_room_root.add_child(mi)


## Neon signs every 6 m along back walls and in the middle of long side walls.
func _add_neon_signs(wall: Dictionary, d: int, line: int, run: Vector2i) -> void:
	var length := run.y - run.x
	match d:
		3:  # back wall
			var n := maxi(1, length / 6)
			for i in n:
				var x := run.x + length * (i + 0.5) / n
				wall.extras.append(_spawn_asset("Neon_Sign_01", Vector3(x, 1.7, line + 0.05), 0.0, _room_root))
		0, 1:
			if length >= 6:
				var x := line + 0.05 if d == 1 else line - 0.05
				var yaw := PI * 0.5 if d == 1 else -PI * 0.5
				wall.extras.append(_spawn_asset("Neon_Sign_01", Vector3(x, 1.7, (run.x + run.y) * 0.5), yaw, _room_root))


## Pathfinding covers the halls, the door row and the street in front of it.
func _build_grid() -> void:
	var b := _floor_bounds()
	_astar.region = Rect2i(b.position.x, b.position.y, b.size.x, H + 2 - b.position.y)
	_astar.update()
	for x in range(b.position.x, b.end.x):
		for z in range(b.position.y, H + 2):
			var c := Vector2i(x, z)
			var open := _floor.has(c) or z == H + 1 or (z == H and x in DOOR_X)
			_astar.set_point_solid(c, not open)
	for c: Vector2i in _occupied:
		_astar.set_point_solid(c, true)


func _floor_bounds() -> Rect2i:
	var b := halls[0]
	for r in halls:
		b = b.merge(r)
	return b


func floor_area() -> int:
	return _floor.size()


## Rent grows with the floor area.
func rent() -> int:
	return roundi(RENT * float(floor_area()) / (W * H))


## Available hall upgrades for the HUD: [{id, name, price, ok}].
func expansion_options() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var step_price := 2000 + 1500 * expansions
	for i in halls.size():
		out.append({"id": "back:%d" % i, "name": tr("EXPAND_BACK") % (i + 1), "price": step_price,
			"ok": halls[i].size.y + EXPAND_STEP <= MAX_HALL_SIZE.y})
	out.append({"id": "left", "name": tr("EXPAND_LEFT") % 1, "price": step_price,
		"ok": halls[0].size.x + EXPAND_STEP <= MAX_HALL_SIZE.x})
	out.append({"id": "right", "name": tr("EXPAND_RIGHT") % halls.size(), "price": step_price,
		"ok": halls[-1].size.x + EXPAND_STEP <= MAX_HALL_SIZE.x})
	out.append({"id": "new_hall", "name": tr("EXPAND_NEW_HALL") % (halls.size() + 1),
		"price": 8000 * halls.size(), "ok": halls.size() < MAX_HALLS})
	return out


func _on_expand_requested(id: String) -> void:
	var opt: Dictionary = {}
	for o in expansion_options():
		if o.id == id:
			opt = o
	if opt.is_empty() or not opt.ok:
		return
	if money < opt.price:
		_hud.toast(tr("MSG_NO_MONEY"), Hud.RED)
		return
	_cancel_modes()
	if id.begins_with("back:"):
		var i := int(id.get_slice(":", 1))
		halls[i] = halls[i].grow_side(SIDE_TOP, EXPAND_STEP)
	elif id == "left":
		halls[0] = halls[0].grow_side(SIDE_LEFT, EXPAND_STEP)
	elif id == "right":
		halls[-1] = halls[-1].grow_side(SIDE_RIGHT, EXPAND_STEP)
	elif id == "new_hall":
		halls.append(Rect2i(halls[-1].end.x, 0, NEW_HALL_WIDTH, H))
	money -= opt.price
	if id != "new_hall":
		expansions += 1
	_build_halls()
	_cam.set_bounds(_floor_bounds())
	_refresh_expansions()
	_hud.toast(tr("MSG_EXPANDED") % [floor_area(), Hud.money_str(rent())], Hud.GREEN)


func _refresh_expansions() -> void:
	_hud.set_expansions(expansion_options())


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _hud:
		_refresh_expansions()


func _setup_overlay() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = abs(fract(wp.xz) - 0.5);
	float line = smoothstep(0.46, 0.49, max(g.x, g.y));
	ALBEDO = vec3(1.0, 0.85, 0.45);
	ALPHA = line * 0.4;
}
"""
	_grid_mat = ShaderMaterial.new()
	_grid_mat.shader = shader
	# One plane per hall, added by _build_hall_floor().
	_grid_overlay = Node3D.new()
	_grid_overlay.visible = false
	add_child(_grid_overlay)

	for c in [COLOR_OK, COLOR_BAD, COLOR_ACCESS, COLOR_SELECT]:
		_quad_mats[c] = _flat_mat(c, true)
	_ghost_mat_ok = _flat_mat(Color(0.4, 1.0, 0.5, 0.5), true)
	_ghost_mat_bad = _flat_mat(Color(1.0, 0.3, 0.3, 0.5), true)


func _place_starter() -> void:
	place_object("cashier_desk", Vector2i(1, H - 3), 2, false, false)
	place_object("security", Vector2i(DOOR_X[-1] + 2, H - 1), 2, false, false)
	for i in 3:
		place_object("slot_classic", Vector2i(W / 2 - 2 + i, 2), 0, false)
	place_object("plant", Vector2i(W - 3, 1), 0, false)


# --- grid helpers ------------------------------------------------------------

func cell_center(c: Vector2i) -> Vector3:
	return Vector3(c.x + 0.5, 0, c.y + 0.5)


func world_to_cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x), floori(p.z))


func _is_buildable(c: Vector2i) -> bool:
	if not _floor.has(c) or _keep_clear.has(c):
		return false
	# Keep the entrance clear.
	return not (c.x in DOOR_X and c.y >= H - 2)


func _door_inside() -> Vector2i:
	return Vector2i(DOOR_X[0], H - 1)


func exit_cell() -> Vector2i:
	return Vector2i(DOOR_X.pick_random(), H + 1)


func find_path(from: Vector3, to_cell: Vector2i) -> PackedVector3Array:
	var region := _astar.region
	var fc := world_to_cell(from).clamp(region.position, region.end - Vector2i.ONE)
	if _astar.is_point_solid(fc):
		fc = _nearest_open(fc)
	var pts := PackedVector3Array()
	if _astar.is_point_solid(to_cell) or not _astar.is_in_boundsv(to_cell):
		return pts
	var ids := _astar.get_id_path(fc, to_cell)
	for i in range(1, ids.size()):
		pts.append(cell_center(ids[i]))
	if ids.size() == 1:
		pts.append(cell_center(to_cell))
	return pts


func _nearest_open(c: Vector2i) -> Vector2i:
	for r in range(1, 6):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				var n := c + Vector2i(dx, dy)
				if _astar.is_in_boundsv(n) and not _astar.is_point_solid(n):
					return n
	return c


func random_free_cell() -> Vector2i:
	for i in 60:
		var c: Vector2i = _floor.keys().pick_random()
		if not _astar.is_point_solid(c) and not _reserved.has(c):
			return c
	return _door_inside()


# --- building ----------------------------------------------------------------

## `ignore_guests_in`: cells where standing guests don't block placement.
func can_place(item_id: String, a: Vector2i, r: int, ignore_guests_in: Array = []) -> bool:
	var d: Dictionary = Catalog.ITEMS[item_id]
	var fp := Placeable.footprint(d, a, r)
	for c: Vector2i in fp.cells:
		if not _is_buildable(c) or _occupied.has(c) or _reserved.has(c) \
				or (_visitor_in(c) and c not in ignore_guests_in):
			return false
	for c: Vector2i in fp.access:
		if not _is_buildable(c) or _occupied.has(c) or c in fp.cells:
			return false
	# Every seat (existing and new) must stay reachable from the door.
	for c: Vector2i in fp.cells:
		_astar.set_point_solid(c, true)
	var ok := true
	var targets: Array[Vector2i] = fp.access.duplicate()
	targets.append(Vector2i(DOOR_X[0], H + 1))
	for o in objects:
		for s in o.seats:
			targets.append(s.access)
	for t in targets:
		if _astar.get_id_path(_door_inside(), t).is_empty():
			ok = false
			break
	for c: Vector2i in fp.cells:
		_astar.set_point_solid(c, false)
	return ok


func _visitor_in(c: Vector2i) -> bool:
	for v in visitors:
		if world_to_cell(v.position) == c:
			return true
	return false


func place_object(item_id: String, a: Vector2i, r: int, pay := true, removable := true) -> Placeable:
	var d: Dictionary = Catalog.ITEMS[item_id]
	var obj := Placeable.new()
	obj.main = self
	obj.removable = removable
	add_child(obj)
	obj.build(item_id)
	obj.set_placement(a, r)
	obj.update_bounds()
	for c in obj.cells:
		_occupied[c] = obj
		_astar.set_point_solid(c, true)
	for s in obj.seats:
		_reserved[s.access] = _reserved.get(s.access, 0) + 1
	objects.append(obj)
	if pay:
		money -= d.price
		float_text(obj.position + Vector3.UP * 2.0, "-" + Hud.money_str(d.price), Hud.RED)
	for v in visitors:
		v.repath()
	return obj


func sell_object(obj: Placeable) -> void:
	if not obj.removable:
		_hud.toast(tr("MSG_CANT_SELL"), Hud.RED)
		return
	var refund: int = obj.def.price / 2
	money += refund
	float_text(obj.position + Vector3.UP * 2.0, "+" + Hud.money_str(refund), Hud.GREEN)
	_detach(obj)


## Removes `obj` from the grid and the scene; guests using it get up.
func _detach(obj: Placeable) -> void:
	obj.removed = true
	obj.kick_all()
	for c in obj.cells:
		_occupied.erase(c)
		_astar.set_point_solid(c, false)
	for s in obj.seats:
		_reserved[s.access] -= 1
		if _reserved[s.access] <= 0:
			_reserved.erase(s.access)
	objects.erase(obj)
	if _selected == obj:
		_select(null)
	obj.queue_free()


## Picks `obj` up and lets the player place it elsewhere (free of charge).
## With `grab_point` (the point of the object under the cursor when it was grabbed)
## that point stays under the cursor instead of the object jumping to center on it.
func start_move(obj: Placeable, grab_point: Variant = null) -> void:
	_cancel_modes()
	_grab_offset = null
	_grab_y = 0.0
	if grab_point != null:
		var gp: Vector3 = grab_point
		_grab_y = gp.y
		_grab_offset = Vector3(obj.position.x - gp.x, 0, obj.position.z - gp.z)
	_moving = {"id": obj.id, "anchor": obj.anchor, "rot": obj.rot, "removable": obj.removable,
		"profit": obj.profit, "rounds": obj.rounds}
	_detach(obj)
	_start_ghost(_moving.id)
	_build_rot = _moving.rot
	_hud.set_mode("move", _build_id)
	_refresh_info()  # keep the carried item shown in the info panel


## Turns the object being placed/carried by 90° steps around the point under the cursor.
func _rotate_ghost(dir: int) -> void:
	_build_rot = posmod(_build_rot + dir, 4)
	if _grab_offset != null:
		_grab_offset = Basis(Vector3.UP, dir * PI * 0.5) * (_grab_offset as Vector3)


## Turns a placed object in place by 90°; stays as it was if the turned footprint doesn't fit.
func _rotate_selected(dir: int) -> void:
	var obj := _selected
	var r := posmod(obj.rot + dir, 4)
	# Pivot on the item's first footprint cell (a slot turns around the machine, not the
	# chair), so turning four times brings it back exactly where it was.
	var a0: Vector2i = obj.cells[0] - Placeable.footprint(obj.def, Vector2i.ZERO, r).cells[0]
	var old_cells := obj.cells.duplicate()
	_moving = {"id": obj.id, "anchor": obj.anchor, "rot": obj.rot, "removable": obj.removable,
		"profit": obj.profit, "rounds": obj.rounds}
	_detach(obj)
	# Try the centered spot first, then the neighbouring ones.
	# Guests sitting at it are getting up right now; they don't block the turn.
	var a := a0
	var ok := false
	for off in [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1),
			Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		if can_place(_moving.id, a0 + off, r, old_cells):
			a = a0 + off
			ok = true
			break
	if not ok:
		a = _moving.anchor
		r = _moving.rot
		_hud.toast(tr("MSG_CANT_ROTATE"), Hud.RED)
	_select(_finish_move(a, r))


## Drops the moved object at the ghost position; false if that spot is invalid.
func _drop_moving() -> bool:
	if _ghost == null or not _ghost.visible or not _ghost_valid:
		return false
	var r := _build_rot
	var a := _ghost.anchor
	_ghost.queue_free()
	_ghost = null
	var obj := _finish_move(a, r)
	_cancel_modes()
	_select(obj)
	return true


func _finish_move(a: Vector2i, r: int) -> Placeable:
	var m := _moving
	_moving = {}
	var obj := place_object(m.id, a, r, false, m.removable)
	obj.profit = m.profit
	obj.rounds = m.rounds
	return obj


func _on_build_requested(item_id: String) -> void:
	if item_id == _build_id and _moving.is_empty():
		_cancel_modes()
		return
	_cancel_modes()
	_start_ghost(item_id)
	_hud.set_mode("build", _build_id)


func _start_ghost(item_id: String) -> void:
	_build_id = item_id
	_ghost = Placeable.new()
	_ghost.main = self
	add_child(_ghost)
	_ghost.build(item_id, true)
	_ghost.set_tint(_ghost_mat_ok)
	_grid_overlay.visible = true


func _toggle_sell_mode() -> void:
	var was := _sell_mode
	_cancel_modes()
	_sell_mode = not was
	_grid_overlay.visible = _sell_mode
	_hud.set_mode("sell" if _sell_mode else "", "")


func _toggle_move_mode() -> void:
	var was := _move_pick or not _moving.is_empty()
	_cancel_modes()
	_move_pick = not was
	_grid_overlay.visible = _move_pick
	_hud.set_mode("move_pick" if _move_pick else "", "")


func _cancel_modes() -> void:
	if _ghost:
		_ghost.queue_free()
		_ghost = null
	if not _moving.is_empty():
		# Put the picked-up object back where it was.
		_select(_finish_move(_moving.anchor, _moving.rot))
	_build_id = ""
	_sell_mode = false
	_move_pick = false
	_drag_move = false
	_cam.zoom_blocked = false
	_grab_offset = null
	_grid_overlay.visible = false
	_hud.set_mode("", "")


func _any_mode() -> bool:
	return _build_id != "" or _sell_mode or _move_pick


func _select(obj: Placeable) -> void:
	_selected = obj
	if obj == null:
		_hud.hide_info()
	else:
		_refresh_info()


func _set_speed(scale: float) -> void:
	# Between days the speed buttons and keys start the next day.
	if _day_break:
		if scale == 0.0:
			_hud.set_speed(0.0)
			return
		_speed_before_report = scale
		_hud.start_next_day()
		return
	if scale == 0.0 and Engine.time_scale > 0.0:
		_speed_before_pause = Engine.time_scale
	Engine.time_scale = scale
	_hud.set_speed(scale)


func _start_next_day() -> void:
	if not _day_break:
		return
	_day_break = false
	_closing = false
	_spawn_timer = 1.0
	Engine.time_scale = _speed_before_report
	_hud.set_speed(Engine.time_scale)
	if money < 0:
		_hud.toast(tr("MSG_DEBT"), Hud.RED, 6.0)


func _on_menu_toggled(open: bool) -> void:
	_cam.input_enabled = not open
	if open:
		_cancel_modes()
		_speed_before_menu = Engine.time_scale
		Engine.time_scale = 0.0
	else:
		Engine.time_scale = _speed_before_menu


# --- input -------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if _hud.is_day_report_open():
		if event is InputEventKey and event.pressed and not event.echo:
			match (event as InputEventKey).physical_keycode:
				KEY_ESCAPE:
					_hud.close_day_report()
				KEY_ENTER, KEY_SPACE:
					_hud.start_next_day()
		return
	if _hud.is_menu_open():
		if event is InputEventKey and event.pressed and not event.echo \
				and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
			_hud.close_menu()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				_on_button_down(mb)
			else:
				_on_button_up(mb)
		elif mb.pressed and _ghost and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			# While placing or carrying an object the wheel turns it (the camera doesn't zoom then).
			_rotate_ghost(1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
	elif event is InputEventMouseMotion and _press_obj != null:
		# Holding a mouse button on an object and moving the mouse picks it up.
		if ((event as InputEventMouseMotion).position - _press_pos).length() > 6.0:
			var obj := _press_obj
			_press_obj = null
			start_move(obj, _press_point)
			_drag_move = true
			_drag_button = _press_button
			_hud.set_mode("drag", _build_id)
			if DEBUG_DRAG:
				print("[drag] start %s btn=%d cam=%s" % [obj.id, _drag_button, _cam.position])
	elif event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_R:
				if _ghost:
					_rotate_ghost(1)
				elif _selected:
					_rotate_selected(1)
			KEY_ESCAPE:
				if _any_mode():
					_cancel_modes()
				elif _selected:
					_select(null)
				else:
					_hud.open_menu()
			KEY_X, KEY_DELETE:
				_toggle_sell_mode()
			KEY_M:
				if _selected and not _any_mode():
					start_move(_selected)
				else:
					_toggle_move_mode()
			KEY_SPACE:
				_set_speed(_speed_before_pause if Engine.time_scale == 0.0 else 0.0)
			KEY_1:
				_set_speed(1.0)
			KEY_2:
				_set_speed(2.0)
			KEY_F11:
				var fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN)


## Pressing LMB or RMB on an object and moving the mouse drags it (see the motion
## handler); a double click picks it up. On the floor, dragging moves the camera;
## a plain LMB click selects.
func _on_button_down(mb: InputEventMouseButton) -> void:
	_press_obj = null
	if not _any_mode():
		var obj := _object_under_mouse()
		if obj != null:
			_press_obj = obj
			_press_button = mb.button_index
			_press_pos = mb.position
			_press_point = _grab_point(obj)
			_cam.drag_blocked = true  # this press drags the object, not the camera
			# Double click picks the object up; the next click puts it down.
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.double_click:
				_press_obj = null
				start_move(obj, _press_point)
				return
	if mb.button_index == MOUSE_BUTTON_LEFT:
		_on_left_click()


func _on_button_up(mb: InputEventMouseButton) -> void:
	if mb.button_index == _press_button:
		_press_obj = null
		_cam.drag_blocked = false
	if _drag_move:
		if mb.button_index == _drag_button:
			var placed := _drop_moving()
			if DEBUG_DRAG:
				print("[drag] drop placed=%s cam=%s" % [placed, _cam.position])
			if not placed:
				_cancel_modes()  # invalid spot: put it back
		return
	# A right click (not a right-drag of the camera) cancels.
	if mb.button_index == MOUSE_BUTTON_RIGHT and not _cam.was_dragging():
		if _any_mode():
			_cancel_modes()
		else:
			_select(null)


func _on_left_click() -> void:
	var c: Variant = _mouse_cell()
	if c == null:
		return
	if _build_id != "":
		if not _moving.is_empty():
			# Move mode drops on click; a drag drops when the button is released.
			if not _drag_move:
				_drop_moving()
			return
		var d: Dictionary = Catalog.ITEMS[_build_id]
		if money < d.price:
			_hud.toast(tr("MSG_NO_MONEY"), Hud.RED)
		elif _ghost_valid:
			place_object(_build_id, _ghost.anchor, _build_rot)
		return
	var obj := _object_under_mouse()
	if _sell_mode:
		if obj:
			sell_object(obj)
		return
	if _move_pick:
		if obj:
			start_move(obj, _grab_point(obj))
		return
	_select(obj)


## The placed object under the cursor: the nearest model hit by the mouse ray,
## or the object standing on the floor cell under the cursor.
func _object_under_mouse() -> Placeable:
	var mp := get_viewport().get_mouse_position()
	var from := _cam.camera.project_ray_origin(mp)
	var dir := _cam.camera.project_ray_normal(mp)
	var best: Placeable = null
	var best_dist := INF
	for o in objects:
		var hit: Variant = o.bounds.intersects_ray(from, dir)
		if hit != null:
			var d := from.distance_to(hit)
			if d < best_dist:
				best_dist = d
				best = o
	if best == null:
		var c: Variant = _mouse_cell()
		if c != null:
			best = _occupied.get(c)
	return best


## Where the mouse ray touches `obj` (its bounding box), else the floor under the cursor.
func _grab_point(obj: Placeable) -> Vector3:
	var mp := get_viewport().get_mouse_position()
	var hit: Variant = obj.bounds.intersects_ray(
		_cam.camera.project_ray_origin(mp), _cam.camera.project_ray_normal(mp))
	if hit != null:
		return hit
	var fp: Variant = _mouse_on_plane(0.0)
	return fp if fp != null else obj.position


func _mouse_cell() -> Variant:
	var p: Variant = _mouse_on_plane(0.0)
	return null if p == null else world_to_cell(p)


## The point under the cursor on the horizontal plane at height `y` (Vector3), or null.
func _mouse_on_plane(y: float) -> Variant:
	var mp := get_viewport().get_mouse_position()
	var from := _cam.camera.project_ray_origin(mp)
	var dir := _cam.camera.project_ray_normal(mp)
	if absf(dir.y) < 0.0001:
		return null
	var t := (y - from.y) / dir.y
	if t < 0.0:
		return null
	return from + dir * t


# --- per frame ---------------------------------------------------------------

func _process(delta: float) -> void:
	_update_day(delta)
	_update_spawning(delta)
	_update_walls()
	_update_cursor()
	_ui_timer -= delta / maxf(Engine.time_scale, 0.001)
	if _ui_timer <= 0.0 or Engine.time_scale == 0.0:
		_ui_timer = 0.2
		_refresh_stats()
		if _selected or not _moving.is_empty():
			_refresh_info()


func _update_day(delta: float) -> void:
	day_time += delta
	if day_time >= DAY_LENGTH:
		day_time -= DAY_LENGTH
		_end_day()


func _end_day() -> void:
	var upkeep := rent()
	for o in objects:
		upkeep += int(o.def.upkeep)
	money -= upkeep
	for v in visitors.duplicate():
		v.leave_now()
	# The game pauses until the player starts the next day (see _start_next_day).
	_cancel_modes()
	_day_break = true
	_speed_before_report = maxf(Engine.time_scale, _speed_before_pause)
	Engine.time_scale = 0.0
	_hud.set_speed(0.0)
	_hud.show_day_report({
		"day": day, "bets": today.bets, "payouts": today.payouts, "fees": today.fees,
		"expenses": upkeep, "guests": today.guests, "lost": today.lost,
		"rep_delta": reputation - _rep_at_day_start,
	})
	_rep_at_day_start = reputation
	day += 1
	today = {"bets": 0, "payouts": 0, "fees": 0, "lost": 0, "guests": 0}


func _update_spawning(delta: float) -> void:
	if day_time >= DAY_LENGTH * LAST_CALL:
		if not _closing:
			_closing = true
			_hud.toast(tr("MSG_LAST_CALL"), Hud.GOLD)
			for v in visitors:
				v.last_call()
		return
	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return
	# Busier around midnight.
	var rush := 0.5 + sin(PI * day_time / DAY_LENGTH)
	_spawn_timer = clampf(9.0 / ((0.4 + attraction() / 25.0) * rush), 1.2, 20.0)
	# Guests keep coming when every seat is taken; they wait a bit and leave.
	if visitors.size() < capacity() + 2 + capacity() / 3:
		_spawn_visitor()


func _spawn_visitor() -> void:
	var v := Visitor.new()
	var x: int = DOOR_X.pick_random()
	add_child(v)
	v.setup(self, Vector3(x + 0.5 + randf_range(-0.3, 0.3), 0, H + 7.5))
	v.enter(Vector2i(x, H + 1))
	visitors.append(v)


func _update_walls() -> void:
	var cp := _cam.camera.global_position
	var k := 1.0 - exp(-8.0 * get_process_delta_time() / maxf(Engine.time_scale, 0.001))
	for w in _walls:
		var outside: bool = cp.dot(w.normal) > w.plane + 0.5
		var node: Node3D = w.node
		node.scale.y = lerpf(node.scale.y, 0.08 if outside else 1.0, minf(k, 1.0))
		for e: Node3D in w.extras:
			e.visible = node.scale.y > 0.6


func _update_cursor() -> void:
	_cam.zoom_blocked = _ghost != null
	var shown: Array = []  # [cell, color]
	var hovered := get_viewport().gui_get_hovered_control()
	var floor_p: Variant = null if hovered else _mouse_on_plane(0.0)
	var c: Variant = null if floor_p == null else world_to_cell(floor_p)
	if _ghost:
		_ghost.visible = c != null
		if c != null:
			var d: Dictionary = Catalog.ITEMS[_build_id]
			var rs := Placeable.rotated_size(d, _build_rot)
			# The object's center follows the cursor (plus the grab offset) and snaps to the grid.
			var center: Vector3 = floor_p
			if _grab_offset != null:
				var gp: Variant = _mouse_on_plane(_grab_y)
				if gp != null:
					center = (gp as Vector3) + (_grab_offset as Vector3)
			var a := Vector2i(roundi(center.x - rs.x * 0.5), roundi(center.z - rs.y * 0.5))
			_ghost.set_placement(a, _build_rot)
			_ghost_valid = can_place(_build_id, a, _build_rot)
			var ok: bool = _ghost_valid and (money >= d.price or not _moving.is_empty())
			_ghost.set_tint(_ghost_mat_ok if ok else _ghost_mat_bad)
			for fc in _ghost.cells:
				shown.append([fc, COLOR_OK if ok else COLOR_BAD])
			for s in _ghost.seats:
				shown.append([s.access, COLOR_ACCESS])
	elif _sell_mode or _move_pick:
		var hovered_obj := _object_under_mouse() if c != null else null
		if hovered_obj:
			for oc in hovered_obj.cells:
				shown.append([oc, COLOR_BAD if _sell_mode else COLOR_SELECT])
	elif _selected:
		for oc in _selected.cells:
			shown.append([oc, COLOR_SELECT])
		for s in _selected.seats:
			shown.append([s.access, COLOR_ACCESS])
	_show_quads(shown)


func _show_quads(list: Array) -> void:
	while _quads.size() < list.size():
		var q := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.92, 0.92)
		q.mesh = pm
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(q)
		_quads.append(q)
	for i in _quads.size():
		var q := _quads[i]
		q.visible = i < list.size()
		if q.visible:
			q.position = cell_center(list[i][0]) + Vector3.UP * 0.02
			q.material_override = _quad_mats[list[i][1]]


# --- economy & guests --------------------------------------------------------

func attraction() -> int:
	var a := 5.0 + (reputation - 50.0) / 5.0
	for o in objects:
		a += float(o.def.attract)
	return maxi(1, roundi(a))


func capacity() -> int:
	var seats := 0
	for o in objects:
		if o.def.has("game") and o.def.game.type != "atm":
			seats += o.seats.size()
	return 1 + roundi(seats * 1.25)


func min_bet() -> int:
	var m := 1 << 30
	for o in objects:
		if o.def.has("game") and o.def.game.has("bet"):
			m = mini(m, o.def.game.bet[0])
	return m if m < (1 << 30) else 5


## Picks a free seat for `v`: kind "game" (affordable games) or "atm".
func pick_seat(v: Visitor, kind: String, avoid: Placeable) -> Dictionary:
	var cands: Array = []
	var total := 0.0
	for o in objects:
		if not o.def.has("game"):
			continue
		var g: Dictionary = o.def.game
		if (g.type == "atm") != (kind == "atm"):
			continue
		if g.has("bet") and int(g.bet[0]) > v.wallet:
			continue
		for i in o.seats.size():
			if o.seats[i].occupant == null:
				var w := 1.0 + float(o.def.attract)
				if o == avoid:
					w *= 0.15
				cands.append([o, i, w])
				total += w
	var r := randf() * total
	for cand in cands:
		r -= cand[2]
		if r <= 0.0:
			return {"obj": cand[0], "idx": cand[1]}
	return {}


func on_round(obj: Placeable, bet: int, payout: int, _v: Visitor) -> void:
	money += bet - payout
	today.bets += bet
	today.payouts += payout
	var pos := obj.position + Vector3.UP * 2.4
	var delay: float = obj.def.game.get("reveal", 1.4 if obj.def.game.type == "slot" else 0.2)
	get_tree().create_timer(delay).timeout.connect(func() -> void:
		if payout > 0:
			float_text(pos, tr("FLOAT_WIN") % Hud.money_str(payout), Hud.RED if payout >= bet * 5 else Color(1, 0.7, 0.5), 56 if payout >= bet * 5 else 40)
		else:
			float_text(pos, "+" + Hud.money_str(bet), Hud.GREEN, 36)
		if payout >= bet * 50:
			_hud.toast(tr("MSG_JACKPOT") % Hud.money_str(payout), Hud.GOLD, 5.0)
	)


func on_atm(obj: Placeable, cash: int) -> void:
	money += 10
	today.fees += 10
	float_text(obj.position + Vector3.UP * 2.0, tr("FLOAT_FEE"), Hud.GREEN, 32)
	float_text(obj.position + Vector3.UP * 2.4, tr("FLOAT_WITHDRAW") % Hud.money_str(cash), Hud.TEXT, 28)


func change_reputation(delta: float) -> void:
	reputation = clampf(reputation + delta, 0.0, 100.0)


## A guest gave up waiting for a free seat. Toasts are merged so a crowd
## leaving at once shows one message.
func visitor_turned_away(v: Visitor) -> void:
	today.lost += 1
	change_reputation(-0.5)
	float_text(v.global_position + Vector3.UP * 2.1, tr("FLOAT_NO_SEATS"), Color(1, 0.4, 0.4))
	_lost_unreported += 1
	var now := Time.get_ticks_msec()
	if now - _lost_toast_ms >= 3000:
		_report_lost()
	elif not _lost_toast_queued:
		_lost_toast_queued = true
		get_tree().create_timer(3.0, true, false, true).timeout.connect(_report_lost)


func _report_lost() -> void:
	_lost_toast_queued = false
	if _lost_unreported == 0:
		return
	if _lost_unreported == 1:
		_hud.toast(tr("MSG_GUEST_NO_SEAT"), Hud.RED)
	else:
		_hud.toast(tr("MSG_GUESTS_NO_SEAT") % _lost_unreported, Hud.RED)
	_lost_unreported = 0
	_lost_toast_ms = Time.get_ticks_msec()


func visitor_left(v: Visitor) -> void:
	visitors.erase(v)
	if v.spent_total == 0:
		return
	today.guests += 1
	if v.won_total >= v.spent_total:
		change_reputation(1.0)
	else:
		change_reputation(0.4)


func float_text(pos: Vector3, text: String, color: Color, size := 40) -> void:
	var l := Label3D.new()
	l.text = text
	l.modulate = color
	l.font_size = size
	l.outline_size = 10
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = pos
	add_child(l)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", pos.y + 0.9, 1.5)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.6)
	tw.chain().tween_callback(l.queue_free)


func _refresh_stats() -> void:
	var minutes := int(18 * 60 + day_time / DAY_LENGTH * 12 * 60) % (24 * 60)
	_hud.update_stats({
		"money": money,
		"day": day,
		"clock": "%02d:%02d" % [minutes / 60, minutes % 60],
		"visitors": visitors.size(),
		"capacity": capacity(),
		"reputation": reputation,
		"attraction": attraction(),
		"today_net": today.bets - today.payouts + today.fees,
	})


## Info panel for the selected object, or for the one being carried.
func _refresh_info() -> void:
	var carrying := _selected == null
	if carrying and _moving.is_empty():
		return
	var d: Dictionary = Catalog.ITEMS[_moving.id] if carrying else _selected.def
	var lines: Array[String] = [Catalog.describe(d)]
	if d.has("game") and d.game.type != "atm":
		lines.append(tr("INFO_PROFIT") % Hud.money_str(_moving.profit if carrying else _selected.profit))
		lines.append(tr("INFO_ROUNDS") % (_moving.rounds if carrying else _selected.rounds))
	if not carrying and _selected.seats.size() > 0:
		lines.append(tr("INFO_SEATS") % [_selected.occupied_seats(), _selected.seats.size()])
	lines.append(tr("HUD_APPEAL") % d.attract)
	lines.append(tr("HUD_UPKEEP") % d.upkeep)
	var sell_price: int = d.price / 2 if not carrying and _selected.removable else -1
	_hud.show_info(tr(d.name), "\n".join(lines), sell_price, not carrying)


# --- utils -------------------------------------------------------------------

func _spawn_asset(asset: String, pos: Vector3, yaw := 0.0, parent: Node = self) -> Node3D:
	var n := (load(Catalog.ASSET_DIR + asset + ".glb") as PackedScene).instantiate() as Node3D
	n.position = pos
	n.rotation.y = yaw
	parent.add_child(n)
	return n


func _flat_mat(c: Color, transparent := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
