class_name Main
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
const MAX_HALL_SIZE := Vector2i(27, 27)
const MAX_HALLS := 8
const NEW_HALL_WIDTH := 10
## Rows of the doorway between neighbouring halls.
const HALL_DOOR_ROWS: Array[int] = [H - 3, H - 4]
## Rigging: the player sets each game's payout rate within these limits.
## Below LEGAL_RTP it is illegal, and the inspector fines it.
const RTP_MIN := 0.6
## A win of this many bets counts as a jackpot (the top slot prize).
const JACKPOT_MULT := 20
const RTP_MAX := 0.98
const RTP_STEP := 0.02
const LEGAL_RTP := 0.8
## Inspector visits per week: from, to (inspection-day events count too).
const INSPECTIONS_PER_WEEK := [2, 3]
const INSPECTOR_FINE := 3000
const INSPECTOR_FINE_REP := 15.0
## Reputation follows how guests feel: each guest leaving moves it this share of
## the way to his mood (see Visitor.mood), so it settles at the average mood of
## recent guests, however many there are. A guest turned away counts with LOST_GUEST_MOOD.
const REP_FOLLOW := 0.03
const LOST_GUEST_MOOD := 10.0
## Drinks at the bar: price for a guest, and for a high roller. The bar is there to keep
## guests happy; drinks roughly pay for it, the money is made at the games.
const DRINK_PRICE := 10
const DRINK_PRICE_RICH := 25
## Dealers at table games: daily wage by level (0 none, 1 novice, 2 pro). A pro
## deals faster (rounds take DEALER_PRO_TIME of the time) and spots cheaters.
const DEALER_WAGE := [0, 40, 150]
const DEALER_PRO_TIME := 0.87
const DEALER_PRO_CATCH := 0.08
## A guard sees cheating only at games this close to his post (m); each guard who
## sees it catches the cheater with GUARD_CATCH per round. A security room watches
## every hall through cameras and catches with CAMERA_CATCH per round anywhere.
const GUARD_SIGHT := 6.0
const GUARD_CATCH := 0.12
const CAMERA_CATCH := 0.08
const COLOR_SIGHT := Color(0.45, 0.75, 1.0, 0.22)
## Staff rooms: 6x6 m rooms built onto the left wall of the first hall, closed to
## guests, each with a STAFF ONLY door into the hall at `door_row`. `slot` 0 is at
## the back, 1 in front of it. They are not floor of the casino (nothing is placed
## there, no rent); each has its own upkeep. The vault is there from the start; the
## security room watches every hall through cameras.
const STAFF_ROOMS := {
	"security": {"name": "STAFF_SECURITY", "desc": "STAFF_SECURITY_DESC", "built": "EVT_STAFF_SECURITY",
		"price": 3500, "upkeep": 50, "slot": 0, "door_row": 4},
	"vault": {"name": "STAFF_VAULT", "desc": "STAFF_VAULT_DESC", "built": "EVT_STAFF_VAULT",
		"price": 0, "upkeep": 0, "slot": 1, "door_row": 7},
}
const STAFF_SIZE := Vector2i(6, 6)
## Sportsbook: a hall of its own (hall_kinds "sports") with a video wall, where guests
## bet on the day's matches at the betting counter and watch them from fan sofas. The
## odds pay the counter's payout rate of the fair ones, so the casino's margin is
## priced in, but each result depends on the match: a favourite winning can cost it.
const SPORTS_LICENSE := 2
const SPORTS_HALL_EXTRA := 5000  # over the price of a plain hall
## Game hours are short (a day is DAY_LENGTH seconds), so a match takes a few of them
## and betting opens early enough for fans to walk in from the street.
const MATCH_HOURS := [12.0, 16.5, 21.0]
const MATCH_LENGTH := 2.5  # game hours for the 90 minutes
const BETTING_OPENS := 3.5  # hours before kick-off
const FANS_UNTIL := 1.5  # hours before kick-off the last fan comes
const SPORTS_PULL := 5.0  # how much more guests want the betting counter than a game
const MATCH_FANS := Vector2i(3, 6)  # fans coming for each match, plus one per two sofa seats (max 12)
const SPORTS_LIVE_ATTRACT := 4  # more guests come while a match is on
const SPORTS_TEAMS := ["LIONS", "EAGLES", "SHARKS", "BULLS", "WOLVES", "HAWKS", "BEARS", "PANTHERS",
	"DRAGONS", "COMETS", "TITANS", "ROCKETS"]
const SPORTS_STYLE := {"wall": Color(0.04, 0.09, 0.16), "floor": Color(0.8, 1.05, 0.9),
	"lights": [Color(0.4, 1.0, 0.6), Color(0.9, 0.95, 1.0), Color(0.4, 0.8, 1.0), Color(0.9, 0.95, 1.0), Color(0.4, 1.0, 0.6), Color(1.0, 0.9, 0.6)]}
const STAFF_UNDER := -2  # _hall_under_mouse(): a staff room or its plot (see _staff_under)
## The vault shows one more pile of cash or gold for every doubling of the money
## from VAULT_FIRST_PILE on, up to the number of spots in _vault_spots().
const VAULT_FIRST_PILE := 2000
const LOOT_SCALE := 2.2  # cash and gold are drawn bigger than life to read from above
## Card counters: chance per round that the dealer notices one (by dealer level),
## reputation lost when he is asked to leave (other guests see it), and how much more
## he has to win after being allowed to stay before the player is asked again.
const COUNTER_SPOT := [0.0, 0.03, 0.12]
const COUNTER_KICK_REP := 2.0
const COUNTER_REASK := 600
## Any guest who has won this much from the casino is brought up for a decision (a high
## roller from WINNER_ASK_RICH), and again after winning as much half again.
const WINNER_ASK := 1000
const WINNER_ASK_RICH := 4000
## Poker tournament (once a week, at the card tables): start hour, length in game
## hours, buy-in per player, the casino's share of the buy-ins (the rest is the
## prize), more guests while it runs, how much more they want the card tables, and
## reputation for it plus per player (capped).
const TOURNAMENT_HOUR := 20
const TOURNAMENT_HOURS := 4.0
const TOURNAMENT_BUYIN := 250
const TOURNAMENT_RAKE := 0.25
const TOURNAMENT_FLOW := 2.0
const TOURNAMENT_PULL := 5.0
const TOURNAMENT_REP := 3.0
const TOURNAMENT_REP_PER_PLAYER := 0.25
const TOURNAMENT_REP_MAX := 12.0
## Hall themes: price to redecorate and tagged items needed for the bonus.
const THEME_PRICE := 3000
const THEME_MIN_ITEMS := 3
## VIP halls seat only guests with at least this much money.
const VIP_MIN_WALLET := 1000
## Wall color, floor tint and light colors of each hall theme.
const THEME_STYLE := {
	"": {"wall": Color(0.16, 0.09, 0.2), "floor": Color(1, 1, 1),
		"lights": [Color(1.0, 0.3, 0.7), Color(0.6, 0.3, 1.0), Color(0.2, 0.8, 1.0), Color(1.0, 0.7, 0.25), Color(1.0, 0.85, 0.6), Color(1.0, 0.5, 0.8)]},
	"vip": {"wall": Color(0.1, 0.08, 0.05), "floor": Color(1.15, 0.95, 0.55),
		"lights": [Color(1.0, 0.8, 0.4), Color(1.0, 0.7, 0.35), Color(1.0, 0.85, 0.55), Color(1.0, 0.75, 0.4), Color(1.0, 0.9, 0.7), Color(1.0, 0.6, 0.4)]},
	"retro": {"wall": Color(0.05, 0.06, 0.22), "floor": Color(0.75, 0.85, 1.25),
		"lights": [Color(0.2, 1.0, 1.0), Color(1.0, 0.2, 0.8), Color(0.3, 0.5, 1.0), Color(1.0, 0.3, 0.6), Color(0.2, 1.0, 0.6), Color(0.8, 0.3, 1.0)]},
	"oriental": {"wall": Color(0.32, 0.06, 0.04), "floor": Color(1.1, 0.78, 0.6),
		"lights": [Color(1.0, 0.35, 0.2), Color(1.0, 0.6, 0.25), Color(1.0, 0.45, 0.3), Color(1.0, 0.75, 0.4), Color(1.0, 0.5, 0.25), Color(1.0, 0.3, 0.3)]},
}
const DAY_LENGTH := 240.0
## Days run on their own; the casino closes for the report only after the last day of a week.
const WEEK_DAYS := 7
## Daily rent of the starting hall; bigger floors pay proportionally more.
const RENT := 100
## Guests come slower once there are more of them than CROWD_FROM per seat:
## each extra guest per seat stretches the wait for the next one by CROWD_SLOWDOWN.
const CROWD_FROM := 1.1
const CROWD_SLOWDOWN := 3.0
## Guest flow over the day: 1 ± RUSH, peaking at RUSH_HOUR.
const RUSH := 0.8
const RUSH_HOUR := 22.0
const START_MONEY := 6000
const WALL_HEIGHT := 3.0
## Temporary: logs object drags to the console/log while the controls are being tuned.
const DEBUG_DRAG := true
## Dev cheat (debug builds only): hold Ctrl, press M, then K.
const CHEAT_MONEY := 1_000_000_000

const COLOR_OK := Color(0.3, 1.0, 0.45, 0.45)
const COLOR_BAD := Color(1.0, 0.25, 0.25, 0.45)
const COLOR_ACCESS := Color(0.3, 0.65, 1.0, 0.45)
const COLOR_SELECT := Color(1.0, 0.8, 0.3, 0.45)

var money := START_MONEY
## Casino license (see License): unlocks games, themes and halls.
var license_level := 1
## Profit of the last completed days (up to 6; with today they make the 7-day goal).
var _day_profits: Array[int] = []
var tournaments_held := 0
## One entry per finished week: {week, net, reputation, guests}.
var history: Array[Dictionary] = []
## Personal records: best week, biggest single win of a guest, most guests in a week,
## highest reputation at a week's end.
var records := {"best_week": 0, "best_week_n": 0, "win": 0, "win_item": "", "win_week": 0,
	"guests": 0, "guests_week": 0, "reputation": 0.0}
## Street door columns, in the first hall; they move with it when halls shift.
var door_x: Array[int] = [W / 2 - 1, W / 2]
var reputation := 50.0
var day := 1
var day_time := 0.0
var today := _empty_stats()
## Event of each day of the current week ("" for an ordinary day), see DayEvents.
var week_events: Array[String] = DayEvents.plan_week(1)
## Days of this week (0-based) when the inspector comes, see _plan_inspections().
var inspection_days: Array[int] = []
## Week of the last announced tournament; there is one a week.
var _tournament_week := 0
## Hour today when the announced tournament starts, -1 if none is announced.
var _tournament_at := -1.0
## Seconds left of the running tournament (0 when there is none).
var _tournament_left := 0.0
## Guests who paid the buy-in of the running tournament (some may have left since,
## so the list is untyped: a freed guest must not be checked as a Visitor).
var _tournament_players := []
## Sums of `today` over the current week; shown in the week report.
var week := _empty_stats()

var objects: Array[Placeable] = []
## Halls from left to right; neighbours share a partition with a doorway.
var halls: Array[Rect2i] = [Rect2i(0, 0, W, H)]
## Theme id per hall (see Catalog.THEMES).
var hall_themes: Array[String] = [""]
var staff_rooms: Array[String] = ["vault"]  # built staff rooms (STAFF_ROOMS keys)
var hall_kinds: Array[String] = [""]  # per hall: "" (the casino) or "sports"
## Today's matches: {home, away, start (hour), lam (expected goals), p (chances of
## home win, draw, away win), state "open"/"live"/"done", goals, min, staked and
## liab (payouts if that outcome comes) per outcome, bets [{v, pick, stake, odds, counter}]}.
var _matches: Array[Dictionary] = []
var _sports_screen := {}  # the video wall's labels: score, board
var _staff_selected := ""  # the staff room whose panel is open
var _staff_under := ""  # the staff room _hall_under_mouse() last found
var _vault_loot: Node3D  # the piles of cash and gold in the vault
var _vault_piles := -1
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
var _entrance: Node3D  # street and ropes in front of the door
var _floor := {}  # Vector2i -> hall index
var _keep_clear := {}  # Vector2i cells next to doorways that can't be built on
var _hall_labels: Node3D
var _hall_highlight: MeshInstance3D
## The hall the player clicked on (its panel replaces the shop), or -1.
## halls.size() means the empty plot where the next hall can be built.
var _selected_hall := -1
## Hall expansion mode: "" | "expand" (strips around the selected hall).
var _expand_mode := ""
## Wall and partition meshes with their hall, for clicking walls: [{mi, hall}].
var _wall_meshes: Array[Dictionary] = []
var _plot: Node3D  # the "for sale" plot next to the casino
var _city: City  # the street and buildings around the casino
var _expand_hover := ""  # upgrade id under the cursor in expansion mode
var _expand_label: Label3D
var _quads: Array[MeshInstance3D] = []
var _quad_mats := {}
var _quad_mats_xray := {}
var _ghost: Placeable
var _ghost_mat_ok: StandardMaterial3D
var _ghost_mat_bad: StandardMaterial3D
var _ghost_valid := false
var _build_id := ""
var _build_rot := 0
var _sell_mode := false
var _move_pick := false  # move mode: the next click on an object picks it up
var _moving := {}  # picked-up object while moving it
## Several objects picked with Shift (a box or Shift+clicks); _selected is null then.
var _group: Array[Placeable] = []
## Box selection: the screen point where LMB went down on empty floor (null: none);
## it becomes a box once the mouse moves. With Shift/Ctrl it adds to the selection.
var _box_from: Variant = null
var _box_active := false
var _box_add := false
## A carried group: [{m: what it was (as _moving), off: Vector2 center - pivot, rot, ghost}].
var _group_moving: Array[Dictionary] = []
var _group_rot := 0  # quarter turns of the carried group
var _group_grab := Vector2.ZERO  # cursor - pivot when it was picked up
var _group_layout: Array = []  # [anchor, rot] of each carried object where it would land
var _group_valid := false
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
## Between weeks: the game is paused until the player starts the next week.
var _day_break := false
var _rep_at_week_start := 50.0
var _selected: Placeable
var _spawn_timer := 2.0
## Today's inspector visit: day fraction when he comes (-1: no visit), and the
## inspector himself while he is in the casino.
var _inspector_at := -1.0
var _inspector: Visitor
var _inspector_fined := false
## Halls whose theme bonus is active, to announce changes.
var _theme_active: Array[bool] = [false]
var _ui_timer := 0.0
var _loading := false  # restoring a save: no announcements while objects come back
var _covered_signs := {}  # wall signs hidden behind wall items
var _signs_dirty := true
var _cctv := false  # there is a security room: the cameras on the walls are shown
var _cheat_m_ms := -100000  # when Ctrl+M was pressed, for the Ctrl+M+K cheat


func _ready() -> void:
	# The scene is also restarted from the pause menu (load, new game).
	Engine.time_scale = 1.0
	randomize()
	Lang.setup()
	# The UI is laid out for 1600x900; smaller windows scale it down instead of
	# letting the panels cover the casino floor.
	get_window().content_scale_size = Vector2i(1600, 900)
	_setup_environment()
	_setup_overlay()
	_city = City.new()
	add_child(_city)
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
	_hud.sell_selected_requested.connect(func() -> void:
		if not _group.is_empty():
			_sell_group()
		elif _selected:
			sell_object(_selected))
	_hud.move_selected_requested.connect(func() -> void:
		if not _group.is_empty():
			start_group_move()
		elif _selected:
			start_move(_selected))
	_hud.menu_toggled.connect(_on_menu_toggled)
	_hud.next_day_requested.connect(_start_next_day)
	_hud.hall_theme_chosen.connect(func(theme: String) -> void: apply_upgrade("theme:%d:%s" % [_selected_hall, theme]))
	_hud.hall_expand_pressed.connect(func() -> void: _start_expand_mode("expand"))
	_hud.hall_new_pressed.connect(func() -> void:
		if _staff_selected != "":
			buy_staff_room(_staff_selected)
		else:
			apply_upgrade("new_hall"))
	_hud.hall_panel_closed.connect(func() -> void: _select_hall(-1))
	_hud.hall_sports_pressed.connect(func() -> void: apply_upgrade("new_sports"))
	_hud.rtp_change_requested.connect(func(delta: float) -> void: change_rtp(_selected, delta))
	_hud.tournament_requested.connect(book_tournament)
	_hud.decision_made.connect(_on_counter_decision)
	_hud.dealer_requested.connect(func(level: int) -> void: hire_dealer(_selected, level))
	_hud.save_requested.connect(func(slot: int) -> void:
		SaveGame.active_slot = slot
		save_game(true))
	_hud.load_requested.connect(func(slot: int) -> void:
		SaveGame.next_start = slot
		get_tree().reload_current_scene())
	_hud.new_game_requested.connect(func(slot: int) -> void:
		SaveGame.next_start = -slot
		get_tree().reload_current_scene())
	_hud.quit_requested.connect(func() -> void:
		save_game(false)
		get_tree().quit())

	_cam.set_bounds(_camera_bounds())
	# Which game to start: see SaveGame.next_start.
	var start := SaveGame.next_start
	SaveGame.next_start = 0
	if start == 0:
		start = SaveGame.latest_slot()
		if start == 0:
			start = -SaveGame.first_free_slot()
	SaveGame.active_slot = absi(start)
	var saved := SaveGame.read(start) if start > 0 else {}
	if saved.is_empty():
		_place_starter()
		_hud.notify("welcome", Hud.GOLD, "hall", tr("EVT_WELCOME_TITLE"), tr("EVT_WELCOME"), tr("MSG_HELP_WHERE"), 6.0)
		_plan_inspections(1)
		# The slot holds this game from the start.
		save_game(false)
	else:
		_load_game(saved)
		_hud.notify("loaded", Hud.GOLD, "day:%d" % ((day - 1) % WEEK_DAYS + 1), tr("EVT_LOADED_TITLE"), _date_text())
	_announce_day()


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



## Velvet ropes in front of the door; they move with the door (see _shift_side()).
func _setup_entrance() -> void:
	_entrance = Node3D.new()
	add_child(_entrance)
	for x in [door_x[0] - 0.4, door_x[-1] + 1.4]:
		for dz in [0.6, 1.55, 2.5]:
			_spawn_asset("Fence_07", Vector3(x, 0, H + dz), 0.0, _entrance)
		for dz in [1.08, 2.03]:
			_spawn_asset("Fence_08", Vector3(x, 0, H + dz), PI * 0.5, _entrance)


# --- halls -------------------------------------------------------------------

## Rebuilds floor, walls, lights, the build grid and pathfinding from `halls`.
func _build_halls() -> void:
	_signs_dirty = true
	if _room_root:
		_room_root.free()
	_room_root = Node3D.new()
	add_child(_room_root)
	_walls.clear()
	_wall_meshes.clear()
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
	for s in staff_rooms:
		_keep_clear[_staff_door_cell(s)] = true
	for c in _grid_overlay.get_children():
		c.free()
	for i in halls.size():
		_build_hall_floor(halls[i], _hall_style(i))
	_build_walls()
	_build_grid()
	_build_plot()
	_build_staff_rooms()
	_city.rebuild(_floor_bounds().merge(staff_area()), _plot_rect() if halls.size() < MAX_HALLS else _floor_bounds(), H,
		(door_x[0] + door_x[-1] + 1) * 0.5)


func _build_hall_floor(r: Rect2i, style: Dictionary) -> void:
	# Carpet tiles are 6x6 m, stretched slightly if the hall isn't a multiple of 6.
	var nx := ceili(r.size.x / 6.0)
	var nz := ceili(r.size.y / 6.0)
	var tile_size := Vector2(float(r.size.x) / nx, float(r.size.y) / nz)
	for i in nx:
		for j in nz:
			var tile := _spawn_asset("Floor_01", Vector3(r.position.x + tile_size.x * (i + 0.5), 0,
				r.position.y + tile_size.y * (j + 0.5)), 0.0, _room_root)
			tile.scale = Vector3(tile_size.x / 6.0, 1, tile_size.y / 6.0)
			if style.floor != Color(1, 1, 1):
				for mi: MeshInstance3D in tile.find_children("*", "MeshInstance3D", true, false):
					var m := mi.get_active_material(0)
					if m is StandardMaterial3D:
						var tinted := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
						tinted.albedo_color *= style.floor
						mi.material_override = tinted

	var spots := [Vector2(0.25, 0.1), Vector2(0.75, 0.1), Vector2(0.1, 0.5), Vector2(0.9, 0.5), Vector2(0.2, 0.83), Vector2(0.8, 0.83)]
	for i in spots.size():
		var f: Vector2 = spots[i]
		var omni := OmniLight3D.new()
		omni.position = Vector3(r.position.x + r.size.x * f.x, 2.6, r.position.y + r.size.y * f.y)
		omni.light_color = style.lights[i]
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
	var wall_mats: Array[StandardMaterial3D] = []
	for i in halls.size():
		var m := StandardMaterial3D.new()
		m.albedo_color = _hall_style(i).wall
		m.roughness = 0.8
		wall_mats.append(m)
	# Edges keyed by [direction, line, partition, hall]; values are cell offsets along the line.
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
			elif d == 2 and c.y == H - 1 and c.x in door_x:
				continue
			elif d == 1 and c.x == halls[0].position.x and _staff_door_rows().has(c.y):
				continue  # the door into a staff room
			var line := (c.x + 1 if d == 0 else c.x) if d < 2 else (c.y + 1 if d == 2 else c.y)
			var key := [d, line, partition, _floor[c]]
			if not edges.has(key):
				edges[key] = []
			edges[key].append(c.y if d < 2 else c.x)
	var t := 0.3
	for key: Array in edges:
		var d: int = key[0]
		var line: int = key[1]
		var partition: bool = key[2]
		var wall_mat := wall_mats[key[3]]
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
				_add_partition(Vector3(line, 0, mid), Vector3(0.15, 1.1, length), wall_mat, key[3])
				continue
			# Walls overlap by their thickness only at outer corners; elsewhere (a wall
			# meeting a neighbouring hall, the door, the next hall's wall in line) they
			# stop flush so they don't poke through each other.
			var ext_start := t if _is_outer_corner(d, line, run.x - 1) else 0.0
			var ext_end := t if _is_outer_corner(d, line, run.y) else 0.0
			length += ext_start + ext_end
			mid += (ext_end - ext_start) * 0.5
			var size := Vector3(t, WALL_HEIGHT, length) if d < 2 else Vector3(length, WALL_HEIGHT, t)
			var base := (Vector3(line, 0, mid) if d < 2 else Vector3(mid, 0, line)) + normal * t * 0.5
			var wall := _add_wall(base, size, normal, normal.dot(Vector3(line, 0, line)), wall_mat, key[3])
			_add_neon_signs(wall, d, line, run, key[3])


func _add_wall(base: Vector3, size: Vector3, normal: Vector3, plane: float, mat: Material, hall: int) -> Dictionary:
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
	_wall_meshes.append({"mi": mi, "hall": hall})
	var wall := {"node": pivot, "normal": normal, "plane": plane, "extras": []}
	_walls.append(wall)
	return wall


## Whether an outer wall along `line` (direction index `d`, see _build_walls) turns
## a convex corner at offset `along` past its end: no floor beyond it on either side.
func _is_outer_corner(d: int, line: int, along: int) -> bool:
	var inside := line - 1 if d == 0 or d == 2 else line
	var outside := line if d == 0 or d == 2 else line - 1
	if d < 2:
		return not _floor.has(Vector2i(inside, along)) and not _floor.has(Vector2i(outside, along))
	return not _floor.has(Vector2i(along, inside)) and not _floor.has(Vector2i(along, outside))


func _add_partition(base: Vector3, size: Vector3, mat: Material, hall: int) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.position = base + Vector3(0, size.y * 0.5, 0)
	mi.material_override = mat
	_room_root.add_child(mi)
	_wall_meshes.append({"mi": mi, "hall": hall})


## Neon signs every 6 m along back walls and in the middle of long side walls; the
## sportsbook has its video wall on the back wall instead.
func _add_neon_signs(wall: Dictionary, d: int, line: int, run: Vector2i, hall: int) -> void:
	var length := run.y - run.x
	match d:
		3:  # back wall
			if hall_kinds[hall] == "sports":
				wall.extras.append(_video_wall((run.x + run.y) * 0.5, line, minf(7.0, length - 1.5)))
			else:
				var n := maxi(1, length / 6)
				for i in n:
					var x := run.x + length * (i + 0.5) / n
					wall.extras.append(_spawn_asset("Neon_Sign_01", Vector3(x, 1.7, line + 0.05), 0.0, _room_root))
			wall.extras.append(_cctv_camera(Vector3(run.x + 0.4, 2.6, line + 0.15), 0.6))
			wall.extras.append(_cctv_camera(Vector3(run.y - 0.4, 2.6, line + 0.15), -0.6))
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
			var open := _floor.has(c) or z == H + 1 or (z == H and x in door_x)
			_astar.set_point_solid(c, not open)
	for c: Vector2i in _occupied:
		_astar.set_point_solid(c, true)
	for s in staff_rooms:
		_astar.set_point_solid(_staff_door_cell(s), true)


## Area the camera may look at: the halls, the staff room and the plot for the next hall.
func _camera_bounds() -> Rect2i:
	var b := _floor_bounds().merge(staff_area())
	return b.merge(_plot_rect()) if halls.size() < MAX_HALLS else b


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


## Hall upgrades: "back:<hall>", "left:<hall>", "right:<hall>", "new_hall", "theme:<hall>:<theme>".
func upgrade_price(id: String) -> int:
	if id == "new_hall":
		return 8000 * halls.size()
	if id == "new_sports":
		return upgrade_price("new_hall") + SPORTS_HALL_EXTRA
	if id.begins_with("theme:"):
		return THEME_PRICE
	return 2000 + 1500 * expansions


func upgrade_allowed(id: String) -> bool:
	if id == "new_hall":
		return halls.size() < mini(MAX_HALLS, License.HALLS[license_level - 1])
	if id == "new_sports":
		return upgrade_allowed("new_hall") and license_level >= SPORTS_LICENSE and not has_sports_hall()
	if id.begins_with("theme:"):
		var theme := id.get_slice(":", 2)
		return hall_themes[int(id.get_slice(":", 1))] != theme and License.theme_level(theme) <= license_level
	var after: Rect2i = _expansion_change(id).after
	return after.size.x <= MAX_HALL_SIZE.x and after.size.y <= MAX_HALL_SIZE.y


## Buys and applies an upgrade; false if it isn't possible or affordable.
func apply_upgrade(id: String) -> bool:
	if not upgrade_allowed(id):
		return false
	var price := upgrade_price(id)
	if money < price:
		_notify_no_money("coin", price)
		return false
	var change := _expansion_change(id)
	var added := _added_area(id)
	# A hall in the middle pushes its neighbours aside: the ones on that side move away.
	if id.begins_with("left:") and change.hall > 0:
		_shift_side(change.before.position.x, -EXPAND_STEP)
	elif id.begins_with("right:") and change.hall < halls.size() - 1:
		_shift_side(change.before.end.x, EXPAND_STEP)
	if change.hall == halls.size():
		halls.append(change.after)
		hall_themes.append("")
		hall_kinds.append("sports" if id == "new_sports" else "")
		_theme_active.append(false)
	else:
		halls[change.hall] = change.after
	if id.begins_with("theme:"):
		hall_themes[change.hall] = id.get_slice(":", 2)
	money -= price
	if not id.begins_with("theme:") and id != "new_hall" and id != "new_sports":
		expansions += 1
	_build_halls()
	for v in visitors:
		v.repath()
	_cam.set_bounds(_camera_bounds())
	_check_themes()
	if id.begins_with("theme:"):
		_hud.notify("theme_set", Hud.GREEN, "theme:" + id.get_slice(":", 2), tr("EVT_THEME_SET_TITLE") % (int(id.get_slice(":", 1)) + 1),
			tr("EVT_THEME_SET") % THEME_MIN_ITEMS, "", 4.0)
		return true
	var r := halls[change.hall]
	if id == "new_hall" or id == "new_sports":
		_hud.notify_hall_opened(change.hall + 1, r.get_area(), rent(), id == "new_sports")
		if id == "new_sports":
			_place_sports_counter(r)
			_plan_matches()
		Confetti.burst(self, Vector3(r.get_center().x, 3.0, r.get_center().y), Vector2(r.size), 260)
	else:
		_hud.notify_hall_expanded(change.hall + 1, floor_area(), rent())
		Confetti.burst(self, Vector3(added.get_center().x, 2.5, added.get_center().y), Vector2(added.size), 90)
	return true


## What an upgrade does: {hall: index (halls.size() for a new hall), before, after}.
func _expansion_change(id: String) -> Dictionary:
	if id == "new_hall" or id == "new_sports":
		var r := Rect2i(halls[-1].end.x, 0, NEW_HALL_WIDTH, H)
		return {"hall": halls.size(), "before": Rect2i(), "after": r}
	var i := int(id.get_slice(":", 1))
	var r := halls[i]
	var after := r
	if id.begins_with("back:"):
		after = r.grow_side(SIDE_TOP, EXPAND_STEP)
	elif id.begins_with("left:"):
		after = r.grow_side(SIDE_LEFT, EXPAND_STEP)
	elif id.begins_with("right:"):
		after = r.grow_side(SIDE_RIGHT, EXPAND_STEP)
	return {"hall": i, "before": r, "after": after}


## The floor an upgrade adds: the part of `after` outside `before`.
func _added_area(id: String) -> Rect2i:
	var change := _expansion_change(id)
	var before: Rect2i = change.before
	var after: Rect2i = change.after
	if not before.has_area():
		return after
	if after.position.x < before.position.x:
		return Rect2i(after.position.x, after.position.y, before.position.x - after.position.x, after.size.y)
	if after.end.x > before.end.x:
		return Rect2i(before.end.x, after.position.y, after.end.x - before.end.x, after.size.y)
	return Rect2i(after.position.x, after.position.y, after.size.x, before.position.y - after.position.y)


## Sides hall `i` can grow to; neighbours in the way move aside (see apply_upgrade()).
func _hall_expansions(i: int) -> Array[String]:
	return ["back:%d" % i, "left:%d" % i, "right:%d" % i]


## Whether buying upgrade `id` moves other halls.
func _expansion_shifts(id: String) -> bool:
	var i := int(id.get_slice(":", 1))
	return (id.begins_with("left:") and i > 0) or (id.begins_with("right:") and i < halls.size() - 1)


## Moves everything on one side of column `boundary` by `dx` cells: left of it for
## dx < 0, from it on for dx > 0. Halls, their objects and guests go along, and the
## street door with the first hall. The caller rebuilds the halls afterwards.
func _shift_side(boundary: int, dx: int) -> void:
	var moves := func(x: int) -> bool: return x < boundary if dx < 0 else x >= boundary
	for j in halls.size():
		if moves.call(halls[j].position.x):
			halls[j].position.x += dx
	if moves.call(door_x[0]):
		for k in door_x.size():
			door_x[k] += dx
		_entrance.position.x += dx
	# All moving objects leave their cells first, so none clears cells another just took.
	var moving: Array[Placeable] = objects.filter(func(o: Placeable) -> bool: return moves.call(o.cells[0].x))
	for o in moving:
		_vacate(o, false)
	for o in moving:
		# Guests keep their seats.
		var occupants := o.seats.map(func(st: Dictionary) -> Variant: return st.occupant)
		o.set_placement(o.anchor + Vector2i(dx, 0), o.rot)
		o.update_bounds()
		for k in o.seats.size():
			o.seats[k].occupant = occupants[k]
		_occupy(o, false)
	var guests: Array[Visitor] = visitors.duplicate()
	if _inspector:
		guests.append(_inspector)
	for g: Variant in _guards:
		if is_instance_valid(g):
			guests.append(g)
	for v in guests:
		if moves.call(world_to_cell(v.position).x):
			v.shift(dx, moves)


# --- hall selection and expansion mode ------------------------------------------

func _select_hall(i: int) -> void:
	_staff_selected = ""
	_selected_hall = i
	if i >= 0 and (_selected or not _group.is_empty()):
		_select(null)
	_refresh_hall_panel()


func _refresh_hall_panel() -> void:
	if _selected_hall > halls.size() or (_selected_hall == halls.size() and halls.size() >= MAX_HALLS):
		_selected_hall = -1
	# Expansion works on a selected hall: closing its panel or picking the plot ends it.
	if _expand_mode != "" and (_selected_hall < 0 or _selected_hall >= halls.size()):
		_cancel_modes()
	if _staff_selected != "":
		_hud.show_hall_panel(_staff_panel_data(_staff_selected))
	elif _selected_hall < 0:
		_hud.hide_hall_panel()
	elif _selected_hall == halls.size():
		var r := _plot_rect()
		_hud.show_hall_panel({"plot": true, "title": tr("PLOT_TITLE") % [halls.size() + 1, MAX_HALLS], "size": r.size,
			"max_size": MAX_HALL_SIZE,
			"hall_number": halls.size() + 1, "price": upgrade_price("new_hall"), "locked": _plot_license(),
			"sports_price": upgrade_price("new_sports"), "sports_built": has_sports_hall(),
			"sports_locked": SPORTS_LICENSE if license_level < SPORTS_LICENSE else 0})
	else:
		_hud.show_hall_panel(_hall_panel_data(_selected_hall))
	_update_hall_highlight()
	_update_hall_labels()


func _hall_panel_data(i: int) -> Dictionary:
	var can_grow := false
	for id in _hall_expansions(i):
		can_grow = can_grow or upgrade_allowed(id)
	if hall_kinds[i] == "sports":
		return {"title": tr("SPORTS_HALL"), "size": halls[i].size, "max_size": MAX_HALL_SIZE, "sports": true,
			"status": tr("SPORTS_STATUS"), "themes": [], "expand_price": upgrade_price("back:%d" % i), "can_expand": can_grow}
	var themes: Array[Dictionary] = []
	for t in Catalog.THEMES:
		var theme: String = t[0]
		var level := License.theme_level(theme)
		themes.append({"id": theme, "name": tr(t[1]), "price": THEME_PRICE, "current": theme == hall_themes[i],
			"desc": tr("THEME_BONUS_" + (theme if theme != "" else "none").to_upper()),
			"locked": level if level > license_level else 0})
	var can_expand := false
	for id in _hall_expansions(i):
		can_expand = can_expand or upgrade_allowed(id)
	return {
		"title": tr("HALL_N") % (i + 1), "size": halls[i].size, "max_size": MAX_HALL_SIZE, "theme": hall_themes[i],
		"theme_name": tr(_theme_name(hall_themes[i])), "items": theme_items(i), "need": THEME_MIN_ITEMS,
		"active": hall_bonus(i) != "", "themes": themes,
		"expand_price": upgrade_price("back:%d" % i), "can_expand": can_expand,
	}


## The plot where the next hall can be built, right of the last hall.
func _plot_rect() -> Rect2i:
	return Rect2i(halls[-1].end.x, 0, NEW_HALL_WIDTH, H)


## A "for sale" plot on the ground with a sign; clicking it offers the next hall.
func _build_plot() -> void:
	if _plot:
		_plot.free()
		_plot = null
	if halls.size() >= MAX_HALLS:
		return
	var text := tr("PLOT_SIGN") % [halls.size() + 1, Hud.money_str(upgrade_price("new_hall"))]
	if _plot_license() > 0:
		text = tr("PLOT_SIGN_LOCKED") % [halls.size() + 1, _plot_license()]
	_plot = _dashed_plot(_plot_rect(), text)


## A dark plot with a dashed gold border and a sign over it.
func _dashed_plot(r: Rect2i, text: String) -> Node3D:
	var plot := Node3D.new()
	_room_root.add_child(plot)
	var center := Vector3(r.position.x + r.size.x * 0.5, 0, r.position.y + r.size.y * 0.5)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(r.size)
	ground.mesh = pm
	ground.material_override = _flat_mat(Color(0.12, 0.13, 0.1))
	ground.position = center + Vector3.UP * 0.005
	plot.add_child(ground)
	# Dashed border.
	var dash_mat := _flat_mat(Color(1.0, 0.85, 0.45))
	for side in 4:
		var horizontal := side < 2
		var length: int = r.size.x if horizontal else r.size.y
		for k in range(0, length, 2):
			var dash := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(1.0, 0.02, 0.08) if horizontal else Vector3(0.08, 0.02, 1.0)
			dash.mesh = box
			dash.material_override = dash_mat
			var along := k + 0.5
			if horizontal:
				dash.position = Vector3(r.position.x + along, 0.01, r.position.y if side == 0 else r.end.y)
			else:
				dash.position = Vector3(r.position.x if side == 2 else r.end.x, 0.01, r.position.y + along)
			plot.add_child(dash)
	var label := Label3D.new()
	label.text = text
	label.modulate = Color(1.0, 0.85, 0.45)
	label.font_size = 64
	label.outline_size = 14
	label.pixel_size = 0.01
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = center + Vector3.UP * 1.0
	plot.add_child(label)
	return plot


# --- staff rooms -----------------------------------------------------------------

## Where a staff room is: against the left wall of the first hall, in its slot.
func staff_rect(type: String) -> Rect2i:
	var slot: int = STAFF_ROOMS[type].slot
	return Rect2i(halls[0].position.x - STAFF_SIZE.x, slot * STAFF_SIZE.y, STAFF_SIZE.x, STAFF_SIZE.y)


## All the staff room slots together.
func staff_area() -> Rect2i:
	return Rect2i(halls[0].position.x - STAFF_SIZE.x, 0, STAFF_SIZE.x, STAFF_SIZE.y * 2)


func has_staff(type: String) -> bool:
	return type in staff_rooms


## The staff room (built or not) whose slot holds cell `c`, or "".
func _staff_at(c: Vector2i) -> String:
	for type: String in STAFF_ROOMS:
		if staff_rect(type).has_point(c):
			return type
	return ""


## The hall cell in front of a staff room's door (where its door guard stands).
func _staff_door_cell(type: String) -> Vector2i:
	return Vector2i(halls[0].position.x, STAFF_ROOMS[type].door_row)


func _staff_door_rows() -> Array[int]:
	var rows: Array[int] = []
	for s in staff_rooms:
		rows.append(STAFF_ROOMS[s].door_row)
	return rows


## Each staff room with its walls, floor and furniture, or the plot to build it on.
func _build_staff_rooms() -> void:
	_vault_loot = null
	_vault_piles = -1
	for type: String in STAFF_ROOMS:
		var r := staff_rect(type)
		var room: Dictionary = STAFF_ROOMS[type]
		if not has_staff(type):
			_dashed_plot(r, "%s\n%s" % [tr(room.name), Hud.money_str(room.price)])
			continue
		var floor_mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(r.size)
		floor_mi.mesh = pm
		floor_mi.material_override = _flat_mat(Color(0.34, 0.35, 0.39))
		floor_mi.position = Vector3(r.position.x + r.size.x * 0.5, 0.005, r.position.y + r.size.y * 0.5)
		_room_root.add_child(floor_mi)
		# Outer walls; the hall's own left wall closes the room. A room in front of a
		# built one shares that room's front wall.
		var t := 0.3
		var mat := _flat_mat(Color(0.17, 0.19, 0.24))
		var mid_x := (r.position.x - t + r.end.x) * 0.5
		var len_x := r.size.x + t
		var behind := _staff_in_slot(int(room.slot) - 1)
		if behind == "" or not has_staff(behind):
			_add_wall(Vector3(mid_x, 0, r.position.y - t * 0.5), Vector3(len_x, WALL_HEIGHT, t), Vector3.FORWARD, -r.position.y, mat, STAFF_UNDER)
			_wall_meshes[-1]["staff"] = type
		_add_wall(Vector3(mid_x, 0, r.end.y + t * 0.5), Vector3(len_x, WALL_HEIGHT, t), Vector3.BACK, r.end.y, mat, STAFF_UNDER)
		_wall_meshes[-1]["staff"] = type
		_add_wall(Vector3(r.position.x - t * 0.5, 0, r.position.y + r.size.y * 0.5), Vector3(t, WALL_HEIGHT, r.size.y),
			Vector3.LEFT, -r.position.x, mat, STAFF_UNDER)
		_wall_meshes[-1]["staff"] = type
		match type:
			"security":
				# The desk with the monitors against the back wall, a couch for breaks.
				var desk := Placeable.new()
				desk.main = self
				_room_root.add_child(desk)
				desk.build("security_desk")
				desk.set_placement(Vector2i(r.position.x + 1, r.position.y), 0)
				_spawn_asset("Couch_05", Vector3(r.position.x + 0.8, 0, r.position.y + 4.2), PI * 0.5, _room_root)
			"vault":
				_furnish_vault(r)
		var door_row: int = room.door_row
		_staff_doorway(r.end.x, door_row, door_row + 1)
		var light := OmniLight3D.new()
		light.position = Vector3(r.position.x + r.size.x * 0.5, 2.6, r.position.y + r.size.y * 0.5)
		light.light_color = Color(1.0, 0.85, 0.6) if type == "vault" else Color(0.8, 0.9, 1.0)
		light.light_energy = 1.4
		light.omni_range = 6.5
		_room_root.add_child(light)


func _staff_in_slot(slot: int) -> String:
	for type: String in STAFF_ROOMS:
		if STAFF_ROOMS[type].slot == slot:
			return type
	return ""


## The vault: a round vault door in the outer wall, two safes against the back wall,
## a table of cash, and piles of cash and gold that grow with the casino's money.
func _furnish_vault(r: Rect2i) -> void:
	var vault_door := GameModels.build("vault_door")
	vault_door.position = Vector3(r.position.x + 0.05, 0, r.position.y + 3.6)
	vault_door.rotation.y = PI * 0.5  # facing into the room (+x)
	_room_root.add_child(vault_door)
	for x in [1.1, 2.2]:
		_spawn_asset("SafeBox_01", Vector3(r.position.x + x, 0, r.position.y + 0.6), 0.0, _room_root)
	var table_at := Vector3(r.position.x + 3.6, 0, r.position.y + 1.2)
	_spawn_asset("Table_01", table_at, 0.0, _room_root)
	var top := table_at + Vector3(0, 0.852, 0)
	for item: Array in [["Cash_10", Vector3(-0.22, 0, -0.15), 0.3], ["Cash_10", Vector3(0.2, 0, -0.18), -0.2],
			["Cash_11", Vector3(0.0, 0, 0.2), 0.0], ["Gold_Ingot_02", Vector3(0.25, 0, 0.22), 0.8]]:
		var n := _spawn_asset(item[0], top + (item[1] as Vector3), item[2], _room_root)
		n.scale = Vector3.ONE * 1.6
	_vault_loot = Node3D.new()
	_vault_loot.position = Vector3(r.position.x, 0, r.position.y)
	_room_root.add_child(_vault_loot)
	_update_vault_loot()


## Spots for the piles in the vault, room coordinates, filled front to back.
func _vault_spots() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for z in [5.2, 4.3, 3.4]:
		for x in [1.4, 2.4, 3.4, 4.4]:
			spots.append(Vector3(x, 0, z))
	return spots


## Shows one pile per doubling of the money (see VAULT_FIRST_PILE).
func _update_vault_loot() -> void:
	if _vault_loot == null or not is_instance_valid(_vault_loot):
		return
	var spots := _vault_spots()
	var piles := 0
	if money >= VAULT_FIRST_PILE:
		piles = mini(spots.size(), floori(log(float(money) / VAULT_FIRST_PILE) / log(2.0)) + 1)
	if piles == _vault_piles:
		return
	_vault_piles = piles
	for c in _vault_loot.get_children():
		c.queue_free()
	for i in piles:
		var yaw := 0.25 * (i % 4)
		if i % 3 == 2:
			# Gold: a 3-2-1 pyramid of small bars.
			for row in 3:
				for k in 3 - row:
					var off := Vector3((k - (2 - row) * 0.5) * 0.13, row * 0.03, 0) * LOOT_SCALE
					var n := _spawn_asset("Gold_Ingot_02", spots[i] + Basis(Vector3.UP, yaw) * off, yaw, _vault_loot)
					n.scale = Vector3.ONE * LOOT_SCALE
		else:
			for k in 3:  # a stack of cash bundles
				var n := _spawn_asset("Cash_10", spots[i] + Vector3(0, k * 0.13 * LOOT_SCALE, 0), yaw + k * 0.15, _vault_loot)
				n.scale = Vector3.ONE * LOOT_SCALE


## The door between the first hall (x >= `x`) and the staff room, rows z0..z1: a
## gold casino door (GameModels "staff_door") and a guard standing in front of it.
## He is only for show (cheaters are caught by the guard posts and the cameras);
## his cell is solid so guests walk around him (see _build_grid()).
func _staff_doorway(x: float, z0: int, z1: int) -> void:
	var mid := (z0 + z1) * 0.5
	var door := GameModels.build("staff_door")
	door.position = Vector3(x - 0.15, 0, mid)  # in the middle of the wall
	door.rotation.y = PI * 0.5  # its front towards the hall (+x)
	_room_root.add_child(door)
	var guard := (load(Catalog.CHAR_DIR + "18_Security.glb") as PackedScene).instantiate() as Node3D
	guard.position = Vector3(x + 0.45, 0, mid)
	guard.rotation.y = PI * 0.5
	_room_root.add_child(guard)
	CharUtil.play(CharUtil.get_player(guard), "_Security_Idle_1", 0.0, true, true)


## Frees the spot in front of a staff room's door: an object standing there, or one
## whose seat is reached from there, moves to the nearest free spot (or is refunded
## at full price when there is none). Used for the vault in saves from before it.
func _clear_staff_door(type: String) -> void:
	var door := _staff_door_cell(type)
	var blocking := objects.filter(func(o: Placeable) -> bool:
		return door in o.cells or o.seats.any(func(st: Dictionary) -> bool: return st.access == door))
	for o: Placeable in blocking:
		var m := _picked(o)
		_detach(o)
		var cells: Array = _floor.keys()
		cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return (a - m.anchor).length_squared() < (b - m.anchor).length_squared())
		var placed := false
		for c: Vector2i in cells:
			for k in 4:
				var rot: int = (m.rot + k) % 4
				if can_place(m.id, c, rot):
					_restore(m, c, rot)
					placed = true
					break
			if placed:
				break
		var item: String = tr(Catalog.ITEMS[m.id].name)
		if placed:
			_hud.notify("door_cleared", Hud.GOLD, "item:" + m.id, tr("EVT_DOOR_MOVED_TITLE"), tr("EVT_DOOR_MOVED") % item, "", 6.0)
		else:
			var price: int = Catalog.ITEMS[m.id].price
			money += price
			_hud.notify("door_cleared", Hud.GOLD, "item:" + m.id, tr("EVT_DOOR_MOVED_TITLE"), tr("EVT_DOOR_REFUNDED") % [item, Hud.money_str(price)], "", 6.0)


func _select_staff(type: String) -> void:
	_select_hall(-1)
	_staff_selected = type
	_refresh_hall_panel()


func _staff_panel_data(type: String) -> Dictionary:
	var room: Dictionary = STAFF_ROOMS[type]
	var built := has_staff(type)
	var line: String = (tr("STAFF_BUILT") if built else tr("STAFF_UPKEEP")) % room.upkeep
	if built and room.upkeep == 0:
		line = tr("STAFF_BUILT_FREE")
	return {"plot": true, "title": tr(room.name), "size": STAFF_SIZE, "max_size": STAFF_SIZE,
		"status": tr(room.desc) + "\n" + line,
		"buy": tr("STAFF_BUY"), "price": room.price, "locked": 0, "can_buy": not built}


func buy_staff_room(type: String) -> bool:
	var room: Dictionary = STAFF_ROOMS[type]
	if has_staff(type):
		return false
	# The door needs the spot in front of it free (no object, no seat's standing spot).
	var door := _staff_door_cell(type)
	if _occupied.has(door) or _reserved.has(door):
		_hud.notify("staff_blocked", Hud.RED, "guest:security", tr("EVT_STAFF_BLOCKED_TITLE"), tr("EVT_STAFF_BLOCKED"), "", 5.0)
		return false
	if money < room.price:
		_notify_no_money("coin", room.price)
		return false
	money -= room.price
	staff_rooms.append(type)
	_build_halls()
	_cam.set_bounds(_camera_bounds())
	var r := staff_rect(type)
	Confetti.burst(self, Vector3(r.get_center().x, 2.5, r.get_center().y), Vector2(r.size), 90)
	_hud.notify("staff", Hud.GREEN, "guest:security", tr("EVT_STAFF_BUILT_TITLE") % tr(room.name), tr(room.built), "", 5.0)
	_refresh_hall_panel()
	_refresh_stats()
	return true


## The hall under the cursor (its floor or one of its walls), halls.size() for
## the plot of the next hall, or -1.
func _hall_under_mouse() -> int:
	var mp := get_viewport().get_mouse_position()
	var from := _cam.camera.project_ray_origin(mp)
	var dir := _cam.camera.project_ray_normal(mp)
	var best := -1
	var best_dist := INF
	var p: Variant = _mouse_on_plane(0.0)
	if p != null:
		var c := world_to_cell(p)
		if _floor.has(c):
			best = _floor[c]
		elif halls.size() < MAX_HALLS and _plot_rect().has_point(c):
			best = halls.size()
		elif _staff_at(c) != "":
			best = STAFF_UNDER
			_staff_under = _staff_at(c)
		if best != -1:
			best_dist = from.distance_to(p)
	for w in _wall_meshes:
		var mi: MeshInstance3D = w.mi
		var hit: Variant = (mi.global_transform * mi.get_aabb()).intersects_ray(from, dir)
		if hit != null and from.distance_to(hit) < best_dist:
			best_dist = from.distance_to(hit)
			best = w.hall
			_staff_under = w.get("staff", "")
	return best


## Gold tint over the selected hall.
func _update_hall_highlight() -> void:
	if _hall_highlight == null:
		_hall_highlight = MeshInstance3D.new()
		_hall_highlight.mesh = PlaneMesh.new()
		_hall_highlight.material_override = _flat_mat(Color(1.0, 0.8, 0.3, 0.16), true)
		add_child(_hall_highlight)
	_hall_highlight.visible = _selected_hall >= 0 or _staff_selected != ""
	if _hall_highlight.visible:
		var r := staff_rect(_staff_selected) if _staff_selected != "" else halls[_selected_hall] if _selected_hall < halls.size() else _plot_rect()
		(_hall_highlight.mesh as PlaneMesh).size = Vector2(r.size)
		_hall_highlight.position = Vector3(r.position.x + r.size.x * 0.5, 0.025, r.position.y + r.size.y * 0.5)


## Signs over each hall with its theme and progress, shown while a hall is selected.
func _update_hall_labels() -> void:
	if _hall_labels:
		_hall_labels.queue_free()
		_hall_labels = null
	if _selected_hall < 0:
		return
	_hall_labels = Node3D.new()
	add_child(_hall_labels)
	for i in halls.size():
		var r := halls[i]
		var text := tr("HALL_N") % (i + 1) if hall_kinds[i] == "" else tr("SPORTS_HALL")
		var color := Color(0.85, 0.85, 0.9)
		if hall_themes[i] != "":
			var n := theme_items(i)
			text += " · %s %d/%d" % [tr(_theme_name(hall_themes[i])), n, THEME_MIN_ITEMS]
			color = Hud.GOLD if n >= THEME_MIN_ITEMS else Color(1, 0.6, 0.4)
		var l := Label3D.new()
		l.text = text
		l.modulate = color
		l.font_size = 72
		l.outline_size = 16
		l.pixel_size = 0.01
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.position = Vector3(r.position.x + r.size.x * 0.5, 3.4, r.position.y + r.size.y * 0.5)
		_hall_labels.add_child(l)


## Classic tycoon expansion: strips of tiles follow the cursor around the hall;
## clicking a green one buys it. The mode stays on until Esc or a right click.
func _start_expand_mode(mode: String) -> void:
	if _selected_hall < 0:
		return
	_cancel_modes()
	_expand_mode = mode
	_grid_overlay.visible = true
	_hud.set_mode(mode, "")


## The upgrades the expansion mode offers right now.
func _expand_candidates() -> Array[String]:
	return _hall_expansions(_selected_hall)


## Cells to tint for the expansion mode: every offered strip faintly, the one
## under the cursor green (or red when it can't be bought), plus a price sign.
func _expand_cursor(c: Variant, shown: Array) -> void:
	_expand_hover = ""
	var hover_rect := Rect2i()
	# A strip may lie over a neighbouring hall: that hall moves aside when it is bought.
	for id in _expand_candidates():
		var area := _added_area(id)
		if c != null and area.has_point(c) and _floor.get(c, -1) != _selected_hall:
			_expand_hover = id
			hover_rect = area
	for id in _expand_candidates():
		if id == _expand_hover:
			continue
		var area := _added_area(id)
		for x in range(area.position.x, area.end.x):
			for z in range(area.position.y, area.end.y):
				if _floor.get(Vector2i(x, z), -1) != _selected_hall:
					shown.append([Vector2i(x, z), COLOR_SELECT, true])
	if _expand_hover != "":
		var ok := upgrade_allowed(_expand_hover) and money >= upgrade_price(_expand_hover)
		for x in range(hover_rect.position.x, hover_rect.end.x):
			for z in range(hover_rect.position.y, hover_rect.end.y):
				shown.append([Vector2i(x, z), COLOR_OK if ok else COLOR_BAD, true])
		var text := "+%d m²  %s" % [hover_rect.size.x * hover_rect.size.y, Hud.money_str(upgrade_price(_expand_hover))]
		if not upgrade_allowed(_expand_hover):
			text = tr("EXPAND_MAX")
		elif _expansion_shifts(_expand_hover):
			text += "\n" + tr("EXPAND_SHIFTS")
		_show_expand_label(hover_rect, text, Hud.GREEN if ok else Hud.RED)
	else:
		if c != null and not _floor.has(c):
			shown.append([c, COLOR_ACCESS, true])  # the tile under the cursor
		_show_expand_label(Rect2i(), "", Color.WHITE)


func _show_expand_label(r: Rect2i, text: String, color: Color) -> void:
	if _expand_label == null:
		_expand_label = Label3D.new()
		_expand_label.font_size = 64
		_expand_label.outline_size = 14
		_expand_label.pixel_size = 0.01
		_expand_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_expand_label.no_depth_test = true
		add_child(_expand_label)
	_expand_label.visible = text != ""
	_expand_label.text = text
	_expand_label.modulate = color
	_expand_label.position = Vector3(r.position.x + r.size.x * 0.5, 1.4, r.position.y + r.size.y * 0.5)


## Hall index of an object (by its first cell), or -1.
func hall_of(obj: Placeable) -> int:
	return _floor.get(obj.cells[0], -1) if not obj.cells.is_empty() else -1


## Number of items in hall `i` tagged with its theme.
func theme_items(i: int) -> int:
	var n := 0
	for o in objects:
		if hall_of(o) == i and hall_themes[i] in o.def.get("tags", []):
			n += 1
	return n


## The theme whose bonus works in hall `i` ("" when the hall has too few themed items).
func hall_bonus(i: int) -> String:
	if i < 0 or hall_themes[i] == "" or theme_items(i) < THEME_MIN_ITEMS:
		return ""
	return hall_themes[i]


func hall_bonus_of(obj: Placeable) -> String:
	return hall_bonus(hall_of(obj))


func bet_multiplier(obj: Placeable) -> int:
	return 2 if obj != null and hall_bonus_of(obj) == "vip" else 1


## Announces halls whose theme bonus just started or stopped working.
func _check_themes() -> void:
	for i in halls.size():
		var on := hall_bonus(i) != ""
		if on != _theme_active[i]:
			_theme_active[i] = on
			if _loading:
				continue
			var picture := "theme:" + hall_themes[i]
			if on:
				_hud.notify("theme_on:%d" % i, Hud.GOLD, picture, tr("EVT_THEME_ON_TITLE") % (i + 1),
					tr("EVT_THEME_ON_" + hall_themes[i].to_upper()), "", 4.0)
			else:
				_hud.notify("theme_off:%d" % i, Hud.RED, picture, tr("EVT_THEME_OFF_TITLE") % (i + 1),
					tr("EVT_THEME_OFF") % THEME_MIN_ITEMS)
	if _hud:
		_refresh_hall_panel()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _hud:
		save_game(false)
	if what == NOTIFICATION_TRANSLATION_CHANGED and _hud:
		_build_plot()
		_refresh_hall_panel()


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

	for c in [COLOR_OK, COLOR_BAD, COLOR_ACCESS, COLOR_SELECT, COLOR_SIGHT]:
		_quad_mats[c] = _flat_mat(c, true)
		var xray := _flat_mat(c, true)
		xray.no_depth_test = true
		_quad_mats_xray[c] = xray
	_ghost_mat_ok = _flat_mat(Color(0.4, 1.0, 0.5, 0.5), true)
	_ghost_mat_bad = _flat_mat(Color(1.0, 0.3, 0.3, 0.5), true)


func _place_starter() -> void:
	place_object("cashier_desk", Vector2i(1, H - 3), 2, false, false)
	place_object("security", Vector2i(door_x[-1] + 2, H - 1), 2, false, false)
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
	return not (c.x in door_x and c.y >= H - 2)


func _door_inside() -> Vector2i:
	return Vector2i(door_x[0], H - 1)


func exit_cell() -> Vector2i:
	return Vector2i(door_x.pick_random(), H + 1)


## A spot on the sidewalk some way along the street from `x`, where guests come
## from and go to.
func sidewalk_point(x: float) -> Vector3:
	return Vector3(x + randf_range(9.0, 16.0) * (1 if randf() < 0.5 else -1), 0, H + randf_range(2.65, 2.95))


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
	if d.get("wall", false) and not _against_wall(d, a, r):
		return false
	if not _hall_kind_ok(d, fp.cells):
		return false
	# Every seat (existing and new) must stay reachable from the door.
	for c: Vector2i in fp.cells:
		_astar.set_point_solid(c, true)
	var ok := true
	var targets: Array[Vector2i] = fp.access.duplicate()
	targets.append(Vector2i(door_x[0], H + 1))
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


## Wall items (restroom doors) need an outer wall right behind every cell, not the
## front wall with the street door (it is lowered to show the halls).
func _against_wall(d: Dictionary, a: Vector2i, r: int) -> bool:
	var b := Basis(Vector3.UP, r * PI * 0.5) * Vector3(0, 0, -1)
	var behind := Vector2i(roundi(b.x), roundi(b.z))
	var cells: Array = Placeable.footprint(d, a, r).cells
	for c: Vector2i in cells:
		# Only the back row: deeper items have their own cells behind the front ones.
		if (c + behind) in cells:
			continue
		if _floor.has(c + behind) or (c + behind).y >= H:
			return false
	return true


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
	# A new table comes with a novice dealer.
	obj.set_dealer(1)
	obj.update_bounds()
	objects.append(obj)
	_occupy(obj)
	_signs_dirty = true
	if pay:
		money -= d.price
		float_text(obj.position + Vector3.UP * 2.0, "-" + Hud.money_str(d.price), Hud.RED)
	for v in visitors:
		v.repath()
	_check_themes()
	return obj


func sell_object(obj: Placeable) -> void:
	if not obj.removable:
		_hud.notify("cant_sell", Hud.RED, "item:" + obj.id, tr("EVT_CANT_SELL_TITLE"), tr(obj.def.name), "", 2.5)
		return
	var refund: int = obj.def.price / 2
	money += refund
	float_text(obj.position + Vector3.UP * 2.0, "+" + Hud.money_str(refund), Hud.GREEN)
	_detach(obj)


## Removes `obj` from the grid and the scene; guests using it get up.
func _detach(obj: Placeable) -> void:
	obj.removed = true
	_group.erase(obj)
	obj.kick_all()
	_vacate(obj)
	objects.erase(obj)
	_signs_dirty = true
	if _selected == obj:
		_select(null)
	obj.queue_free()
	_check_themes()


## Marks the object's cells as taken and its seats' access cells as reserved.
## Without `update_grid` pathfinding is left for a full rebuild (_build_halls()).
func _occupy(obj: Placeable, update_grid := true) -> void:
	for c in obj.cells:
		_occupied[c] = obj
		if update_grid:
			_astar.set_point_solid(c, true)
	for s in obj.seats:
		_reserved[s.access] = _reserved.get(s.access, 0) + 1


func _vacate(obj: Placeable, update_grid := true) -> void:
	for c in obj.cells:
		_occupied.erase(c)
		if update_grid:
			_astar.set_point_solid(c, false)
	for s in obj.seats:
		_reserved[s.access] -= 1
		if _reserved[s.access] <= 0:
			_reserved.erase(s.access)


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
	_moving = _picked(obj)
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
	_moving = _picked(obj)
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
		_hud.notify("cant_rotate", Hud.RED, "item:" + _moving.id, tr("EVT_CANT_ROTATE_TITLE"), tr("MSG_CANT_ROTATE"), "", 2.5)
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
	return _restore(m, a, r)


## Places a picked-up object (see start_move()) again with its stats.
func _restore(m: Dictionary, a: Vector2i, r: int) -> Placeable:
	var obj := place_object(m.id, a, r, false, m.removable)
	obj.profit = m.profit
	obj.rounds = m.rounds
	obj.rtp = m.rtp
	obj.set_dealer(m.dealer)
	return obj


func _picked(obj: Placeable) -> Dictionary:
	return {"id": obj.id, "anchor": obj.anchor, "rot": obj.rot, "removable": obj.removable,
		"profit": obj.profit, "rounds": obj.rounds, "rtp": obj.rtp, "dealer": obj.dealer}


# --- several objects at once ---------------------------------------------------

func _set_group(list: Array[Placeable]) -> void:
	_selected = null
	_group = list
	if _group.size() == 1:
		var one := _group[0]
		_group = []
		_select(one)
	elif _group.is_empty():
		_hud.hide_info()
	else:
		_refresh_info()


## What is selected now: the group, or the single selected object.
func _selection() -> Array[Placeable]:
	var list: Array[Placeable] = _group.duplicate()
	if list.is_empty() and _selected:
		list.append(_selected)
	return list


## Objects whose middle is inside a box on the screen.
func _objects_in_screen_box(box: Rect2) -> Array[Placeable]:
	var out: Array[Placeable] = []
	for o in objects:
		var p := o.bounds.get_center()
		if not _cam.camera.is_position_behind(p) and box.has_point(_cam.camera.unproject_position(p)):
			out.append(o)
	return out


func _sell_group() -> void:
	var kept: Array[Placeable] = []
	for o in _group.duplicate():
		if o.removable:
			sell_object(o)
		else:
			kept.append(o)
	_set_group(kept)


## Picks up the whole group; it keeps its layout around the object under the cursor
## (`grab_point`), or around its first object when moved with M or the panel button.
func start_group_move(grab_point: Variant = null) -> void:
	if _group.is_empty():
		return
	var objs := _group.duplicate()
	_cancel_modes()
	var gp: Vector3 = grab_point if grab_point != null else objs[0].position
	var pivot := Vector2(roundi(gp.x), roundi(gp.z))
	_group_grab = Vector2(gp.x, gp.z) - pivot
	_group_rot = 0
	_group_moving.clear()
	_group.clear()
	_selected = null
	for o: Placeable in objs:
		var ghost := Placeable.new()
		ghost.main = self
		add_child(ghost)
		ghost.build(o.id, true)
		ghost.set_tint(_ghost_mat_ok)
		_group_moving.append({"m": _picked(o), "off": Vector2(o.position.x, o.position.z) - pivot, "rot": o.rot, "ghost": ghost})
		_detach(o)
	_hud.hide_info()
	_hud.set_mode("group", "", _group_moving.size())


## A vector on the floor turned by quarter turns, the same way objects turn.
func _turn(v: Vector2, steps: int) -> Vector2:
	var w := Basis(Vector3.UP, steps * PI * 0.5) * Vector3(v.x, 0, v.y)
	return Vector2(snappedf(w.x, 0.5), snappedf(w.z, 0.5))


func _update_group_ghosts(cursor: Vector2, shown: Array) -> void:
	var g := _turn(_group_grab, _group_rot)
	var pivot := Vector2(roundi(cursor.x - g.x), roundi(cursor.y - g.y))
	_group_layout.clear()
	_group_valid = true
	# Each ghost is checked with the ones before it standing (as they will when dropped),
	# so one can't block another's cells or seats; they are taken off again afterwards.
	var standing: Array[Placeable] = []
	for e in _group_moving:
		var r := posmod(int(e.rot) + _group_rot, 4)
		var d: Dictionary = Catalog.ITEMS[e.m.id]
		var rs := Placeable.rotated_size(d, r)
		var center: Vector2 = pivot + _turn(e.off, _group_rot)
		var a := Vector2i(roundi(center.x - rs.x * 0.5), roundi(center.y - rs.y * 0.5))
		var ghost: Placeable = e.ghost
		ghost.visible = true
		ghost.set_placement(a, r)
		var ok := can_place(e.m.id, a, r)
		if ok:
			_occupy(ghost)
			standing.append(ghost)
		_group_valid = _group_valid and ok
		ghost.set_tint(_ghost_mat_ok if ok else _ghost_mat_bad)
		for fc in ghost.cells:
			shown.append([fc, COLOR_OK if ok else COLOR_BAD])
		_group_layout.append([a, r])
	for ghost in standing:
		_vacate(ghost)


func _rotate_group(dir: int) -> void:
	_group_rot = posmod(_group_rot + dir, 4)


## Puts the carried group down where it is shown; false if any object doesn't fit.
func _drop_group() -> bool:
	if not _group_valid or _group_layout.size() != _group_moving.size():
		return false
	var placed: Array[Placeable] = []
	for i in _group_moving.size():
		var e: Dictionary = _group_moving[i]
		var a: Vector2i = _group_layout[i][0]
		var r: int = _group_layout[i][1]
		# Guests may have stepped on the spot since the last check: keep carrying then.
		if not can_place(e.m.id, a, r):
			for o in placed:
				_detach(o)
			return false
		placed.append(_restore(e.m, a, r))
	for e in _group_moving:
		(e.ghost as Node).queue_free()
	_group_moving.clear()
	_cancel_modes()
	_set_group(placed)
	return true


func _on_build_requested(item_id: String) -> void:
	if License.item_level(item_id) > license_level:
		_notify_locked(License.item_level(item_id), "item:" + item_id)
		return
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
	if not _group_moving.is_empty():
		var back: Array[Placeable] = []
		for e in _group_moving:
			(e.ghost as Node).queue_free()
			back.append(_restore(e.m, e.m.anchor, e.m.rot))
		_group_moving.clear()
		_set_group(back)
	_box_from = null
	_box_active = false
	_hud.show_select_box(Rect2())
	_build_id = ""
	_sell_mode = false
	_move_pick = false
	_expand_mode = ""
	_expand_hover = ""
	_show_expand_label(Rect2i(), "", Color.WHITE)
	_drag_move = false
	_cam.zoom_blocked = false
	_grab_offset = null
	_grid_overlay.visible = false
	_hud.set_mode("", "")


func _any_mode() -> bool:
	return _build_id != "" or _sell_mode or _move_pick or _expand_mode != "" or not _group_moving.is_empty()


func _select(obj: Placeable) -> void:
	_selected = obj
	_group.clear()
	if obj != null and _selected_hall >= 0:
		_select_hall(-1)
	if obj == null:
		_hud.hide_info()
	else:
		_refresh_info()


func _set_speed(scale: float) -> void:
	# Between weeks the speed buttons and keys start the next week.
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


## The player closed the week report: the first day of the next week begins.
func _start_next_day() -> void:
	if not _day_break:
		return
	_day_break = false
	Engine.time_scale = _speed_before_report
	_hud.set_speed(Engine.time_scale)
	_begin_day()


func _begin_day() -> void:
	_plan_matches()
	_plan_inspection()
	_plan_star_guests()
	_spawn_timer = 1.0
	if money < 0:
		_hud.notify("debt", Hud.RED, "coin", tr("EVT_DEBT_TITLE"), tr("EVT_DEBT") % Hud.money_str(money), "", 4.0)
	_announce_day()


func _notify_no_money(picture: String, price: int) -> void:
	_hud.notify("no_money", Hud.RED, picture, tr("EVT_NO_MONEY_TITLE"),
		tr("EVT_NO_MONEY") % [Hud.money_str(price), Hud.money_str(money)], "", 2.5)


## Time of day in hours, 0..24; a day starts at midnight.
func hour() -> float:
	return day_time / DAY_LENGTH * 24.0


## Today's event ("" on an ordinary day).
func day_event() -> String:
	return week_events[(day - 1) % WEEK_DAYS]


func _announce_day() -> void:
	if day_event() != "":
		_hud.notify_day_event((day - 1) % WEEK_DAYS + 1, day_event())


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
		elif mb.pressed and not _group_moving.is_empty() and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_rotate_group(1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
	elif event is InputEventMouseMotion and _box_from != null:
		var mp := (event as InputEventMouseMotion).position
		if not _box_active and (mp - (_box_from as Vector2)).length() > 6.0:
			_box_active = true
		if _box_active:
			_hud.show_select_box(Rect2(_box_from, mp - (_box_from as Vector2)).abs())
	elif event is InputEventMouseMotion and _press_obj != null:
		# Holding a mouse button on an object and moving the mouse picks it up.
		if ((event as InputEventMouseMotion).position - _press_pos).length() > 6.0:
			var obj := _press_obj
			_press_obj = null
			if obj in _group:
				start_group_move(_press_point)
			else:
				start_move(obj, _press_point)
			_drag_move = true
			_drag_button = _press_button
			_hud.set_mode("drag", _build_id)
			if DEBUG_DRAG:
				print("[drag] start %s btn=%d cam=%s" % [obj.id, _drag_button, _cam.position])
	elif event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).ctrl_pressed:
		_on_ctrl_key(event as InputEventKey)
	elif event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_R:
				if not _group_moving.is_empty():
					_rotate_group(1)
				elif _ghost:
					_rotate_ghost(1)
				elif _selected:
					_rotate_selected(1)
			KEY_ESCAPE:
				if _any_mode():
					_cancel_modes()
				elif _selected or not _group.is_empty():
					_select(null)
					_hud.hide_info()
				elif _selected_hall >= 0:
					_select_hall(-1)
				else:
					_hud.open_menu()
			KEY_X, KEY_DELETE:
				_toggle_sell_mode()
			KEY_M:
				if not _group.is_empty() and not _any_mode():
					start_group_move()
				elif _selected and not _any_mode():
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


## Ctrl shortcuts. In debug builds Ctrl+M then K (within a second) adds CHEAT_MONEY.
func _on_ctrl_key(e: InputEventKey) -> void:
	if not OS.is_debug_build():
		return
	match e.physical_keycode:
		KEY_M:
			_cheat_m_ms = Time.get_ticks_msec()
		KEY_K:
			if Time.get_ticks_msec() - _cheat_m_ms < 1000:
				_cheat_m_ms = -100000
				money += CHEAT_MONEY
				_hud.notify("cheat", Hud.GOLD, "coin", tr("EVT_CHEAT_TITLE"), "+" + Hud.money_str(CHEAT_MONEY))
				_refresh_stats()


## Pressing LMB on an object and moving the mouse drags it (see the motion handler);
## a double click picks it up. LMB dragged on the floor draws a selection box; RMB
## (or MMB) dragged anywhere moves the camera.
func _on_button_down(mb: InputEventMouseButton) -> void:
	_press_obj = null
	# LMB on empty floor: a drag draws a selection box, a click selects the hall (on
	# release). Shift/Ctrl+click on an object adds it to the selection or takes it out.
	if mb.button_index == MOUSE_BUTTON_LEFT and not _any_mode():
		var hit := _object_under_mouse()
		var additive := mb.shift_pressed or mb.ctrl_pressed
		if hit != null and additive:
			var list := _selection()
			if hit in list:
				list.erase(hit)
			else:
				list.append(hit)
			_set_group(list)
			return
		if hit == null:
			_box_from = mb.position
			_box_active = false
			_box_add = additive
			_cam.drag_blocked = true
			return
	# Only LMB grabs objects: RMB always moves the camera (a plain RMB click cancels).
	if mb.button_index == MOUSE_BUTTON_LEFT and not _any_mode():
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
				if obj in _group:
					start_group_move(_press_point)
				else:
					start_move(obj, _press_point)
				return
	if mb.button_index == MOUSE_BUTTON_LEFT:
		_on_left_click()


func _on_button_up(mb: InputEventMouseButton) -> void:
	if mb.button_index == _press_button:
		_press_obj = null
		_cam.drag_blocked = false
	if _box_from != null and mb.button_index == MOUSE_BUTTON_LEFT:
		var from: Vector2 = _box_from
		var was_box := _box_active
		_box_from = null
		_box_active = false
		_cam.drag_blocked = false
		_hud.show_select_box(Rect2())
		if was_box:
			var list := _selection() if _box_add else ([] as Array[Placeable])
			for o in _objects_in_screen_box(Rect2(from, mb.position - from).abs()):
				if o not in list:
					list.append(o)
			_set_group(list)
			return
		# A plain click on the floor drops the selection and picks the hall below;
		# with Shift/Ctrl it does nothing (the player is adding to the selection).
		if _box_add:
			return
		_select(null)
	if _drag_move:
		if mb.button_index == _drag_button:
			var placed := _drop_group() if not _group_moving.is_empty() else _drop_moving()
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
			_select_hall(-1)
	# A plain click on a hall's floor or wall (no object, no camera drag) selects
	# that hall; on the plot next to the casino it offers the next hall.
	if mb.button_index == MOUSE_BUTTON_LEFT and not _cam.was_dragging() and not _any_mode() \
			and _selected == null and _group.is_empty() and get_viewport().gui_get_hovered_control() == null:
		var under := _hall_under_mouse()
		if under == STAFF_UNDER:
			_select_staff(_staff_under)
		else:
			_select_hall(under)


func _on_left_click() -> void:
	var c: Variant = _mouse_cell()
	if c == null:
		return
	if _expand_mode != "":
		if _expand_hover != "":
			apply_upgrade(_expand_hover)
		return
	if not _group_moving.is_empty():
		# Move mode drops on click; a drag drops when the button is released.
		if not _drag_move:
			_drop_group()
		return
	if _build_id != "":
		if not _moving.is_empty():
			# Move mode drops on click; a drag drops when the button is released.
			if not _drag_move:
				_drop_moving()
			return
		var d: Dictionary = Catalog.ITEMS[_build_id]
		if money < d.price:
			_notify_no_money("item:" + _build_id, d.price)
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
	_update_tournament(delta)
	_update_matches()
	_update_spawning(delta)
	_update_walls()
	_update_cursor()
	_ui_timer -= delta / maxf(Engine.time_scale, 0.001)
	if _ui_timer <= 0.0 or Engine.time_scale == 0.0:
		_ui_timer = 0.2
		_check_license()
		_refresh_stats()
		if _selected or not _moving.is_empty() or not _group.is_empty():
			_refresh_info()


func _update_day(delta: float) -> void:
	day_time += delta
	if day_time >= DAY_LENGTH:
		day_time -= DAY_LENGTH
		_end_day()


func _end_day() -> void:
	var upkeep := rent()
	for s in staff_rooms:
		upkeep += int(STAFF_ROOMS[s].upkeep)
	for o in objects:
		upkeep += int(o.def.upkeep) + DEALER_WAGE[o.dealer]
	money -= upkeep
	today.expenses += upkeep
	for k: String in today:
		week[k] += today[k]
	var net := _net(today)
	_day_profits.append(net)
	if _day_profits.size() > WEEK_DAYS - 1:
		_day_profits.pop_front()
	_review_stars()
	var guests: int = today.guests
	var weekday := (day - 1) % WEEK_DAYS + 1
	var last_of_week := weekday == WEEK_DAYS
	day += 1
	today = _empty_stats()
	if not last_of_week:
		_hud.notify("day_done", Hud.GREEN if net >= 0 else Hud.RED, "day:%d" % weekday,
			tr("EVT_DAY_DONE_TITLE") % tr("WEEKDAY_FULL_%d" % weekday),
			tr("EVT_DAY_PROFIT") % (("+" if net >= 0 else "") + Hud.money_str(net)), tr("EVT_DAY_GUESTS") % guests)
		_begin_day()
		return
	# The game pauses until the player starts the next week (see _start_next_day).
	_cancel_modes()
	_day_break = true
	_speed_before_report = maxf(Engine.time_scale, _speed_before_pause)
	Engine.time_scale = 0.0
	_hud.set_speed(0.0)
	var report := week.duplicate()
	report.week = (day - 1) / WEEK_DAYS
	report.stars = stars
	_add_history(report.week, _net(week), week.guests)
	report.rep_delta = reputation - _rep_at_week_start
	week_events = DayEvents.plan_week(report.week + 1)
	_plan_inspections(report.week + 1)
	report.forecast = week_events
	_rep_at_week_start = reputation
	week = _empty_stats()
	# Weekly autosave to the game's slot; the report says where it went.
	report.autosave_slot = SaveGame.active_slot if save_game(false) else 0
	_hud.show_day_report(report)


static func _empty_stats() -> Dictionary:
	return {"counter_loss": 0, "bets": 0, "payouts": 0, "fees": 0, "bar": 0, "mood_sum": 0, "mood_n": 0, "lost": 0, "guests": 0, "expenses": 0,
		"fines": 0, "confiscated": 0, "caught": 0, "cheat_loss": 0, "rig_noticed": 0}


## Casino profit from the given stats; expenses are rent, upkeep (added at the
## end of the day) and shows.
static func _net(s: Dictionary) -> int:
	return s.bets - s.payouts + s.fees + s.bar + s.confiscated - s.fines - s.expenses


func _update_spawning(delta: float) -> void:
	if _inspector_at >= 0.0 and day_time >= DAY_LENGTH * _inspector_at and _inspector == null:
		_send_inspector()
	if _tour_at >= 0.0 and hour() >= _tour_at:
		_tour_at = -1.0
		_tour_group()
	if _celebrity_at >= 0.0 and hour() >= _celebrity_at:
		_celebrity_at = -1.0
		var star := _spawn_visitor("celebrity")
		_hud.notify("celebrity", Color(1.0, 0.55, 0.9), "guest:75:happy", tr("EVT_CELEBRITY_TITLE"), tr("EVT_CELEBRITY"),
			tr("EVT_CELEBRITY_HINT"), 6.0)
		star.add_mood(10.0)
	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return
	# The casino never closes: busiest in the late evening, quiet in the morning.
	var rush := 1.0 + RUSH * cos(TAU * (hour() - RUSH_HOUR) / 24.0)
	var flow := DayEvents.spawn_multiplier(day_event()) * (TOURNAMENT_FLOW if tournament_running() else 1.0)
	if visitors.any(func(g: Visitor) -> bool: return g.kind == "celebrity"):
		flow *= CELEBRITY_FLOW
	# Fewer newcomers as the games fill up: word gets around that the casino is packed.
	var fill := visitors.size() / maxf(seat_count(), 1.0)
	var crowd := 1.0 + maxf(fill - CROWD_FROM, 0.0) * CROWD_SLOWDOWN
	_spawn_timer = clampf(10.23 * crowd / ((0.4 + attraction() / 25.0) * rush * flow), 1.37 / flow, 20.0 * crowd)
	# Guests still come a bit over capacity (busy evenings, events); they wait a bit and leave.
	if visitors.size() < capacity() + 2:
		_spawn_visitor()


## A guest walks in along the sidewalk, or from `from` (e.g. off the tour bus).
func _spawn_visitor(kind := "", from: Variant = null) -> Visitor:
	var v := Visitor.new()
	var x: int = door_x.pick_random()
	add_child(v)
	v.setup(self, from if from != null else sidewalk_point(x + 0.5), kind if kind != "" else _roll_guest_kind())
	v.enter(Vector2i(x, H + 1), Vector3(x + 0.5 + randf_range(-0.3, 0.3), 0, H + 2.8))
	if v.kind == "inspector":
		return v
	visitors.append(v)
	if v.kind == "high_roller":
		_hud.notify("high_roller", Hud.GOLD, "guest:75:happy", tr("EVT_HIGH_ROLLER_TITLE"), tr("EVT_HIGH_ROLLER") % Hud.money_str(v.wallet),
			tr("EVT_HIGH_ROLLER_HINT"))
	return v


## Who walks in next. High rollers come more often with reputation and VIP halls;
## cheaters only from day 2.
func _roll_guest_kind() -> String:
	var vip_halls := 0
	for i in halls.size():
		if hall_bonus(i) == "vip":
			vip_halls += 1
	var weights := {
		"tourist": 50.0, "student": 20.0, "regular": 20.0,
		"high_roller": 2.0 + reputation / 25.0 + 6.0 * vip_halls + Rating.HIGH_ROLLERS[stars - 1],
		"cheater": 6.0 if day >= 2 else 0.0,
		"counter": 3.0 if day >= 3 else 0.0,
	}
	for k: String in weights:
		weights[k] *= DayEvents.kind_multiplier(day_event(), k)
	var total := 0.0
	for k: String in weights:
		total += weights[k]
	var r := randf() * total
	for k: String in weights:
		r -= weights[k]
		if r <= 0.0:
			return k
	return "tourist"


## A security camera on a wall bracket, looking down into the hall (`yaw` turns it
## from straight ahead, +z). Shown only while there is a security room.
func _cctv_camera(pos: Vector3, yaw: float) -> Node3D:
	var cam := Node3D.new()
	cam.set_meta("cctv", true)
	cam.position = pos
	cam.rotation.y = yaw
	cam.scale = Vector3.ONE * 1.6  # big enough to read from the game camera
	_room_root.add_child(cam)
	var dark := _flat_mat(Color(0.12, 0.12, 0.14))
	var parts := [
		[Vector3(0.06, 0.06, 0.16), Vector3(0, 0, 0.06), dark],  # bracket
		[Vector3(0.16, 0.14, 0.32), Vector3(0, -0.06, 0.2), _flat_mat(Color(0.85, 0.85, 0.88))],  # body
		[Vector3(0.1, 0.1, 0.04), Vector3(0, -0.06, 0.37), _flat_mat(Color(0.03, 0.03, 0.05))],  # lens
	]
	var body := Node3D.new()
	body.rotation.x = -0.45  # tilted down
	cam.add_child(body)
	for p: Array in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[0]
		mi.mesh = bm
		mi.position = p[1]
		mi.material_override = p[2]
		body.add_child(mi)
	var led := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.018
	sm.height = 0.036
	led.mesh = sm
	led.position = Vector3(0.05, 0.02, 0.36)
	var led_mat := _flat_mat(Color(1.0, 0.1, 0.1))
	led_mat.emission_enabled = true
	led_mat.emission = Color(1.0, 0.1, 0.1)
	led_mat.emission_energy_multiplier = 3.0
	led.material_override = led_mat
	body.add_child(led)
	return cam


## Neon signs behind wall items (restroom doors) are hidden; so is everything when
## the camera is outside that wall. Cameras hang above wall items, so they stay.
func _update_sign_cover() -> void:
	_covered_signs.clear()
	_cctv = has_staff("security")
	for w in _walls:
		for e: Node3D in w.extras:
			if e.has_meta("cctv"):
				continue
			for o in objects:
				if o.def.get("wall", false) and Vector2(o.position.x - e.position.x, o.position.z - e.position.z).length() < 1.9:
					_covered_signs[e] = true


func _update_walls() -> void:
	var cp := _cam.camera.global_position
	var k := 1.0 - exp(-8.0 * get_process_delta_time() / maxf(Engine.time_scale, 0.001))
	for w in _walls:
		var outside: bool = cp.dot(w.normal) > w.plane + 0.5
		var node: Node3D = w.node
		node.scale.y = lerpf(node.scale.y, 0.08 if outside else 1.0, minf(k, 1.0))
		if _signs_dirty:
			_signs_dirty = false
			_update_sign_cover()
		for e: Node3D in w.extras:
			e.visible = node.scale.y > 0.6 and not _covered_signs.has(e) and (_cctv or not e.has_meta("cctv"))


func _update_cursor() -> void:
	_cam.zoom_blocked = _ghost != null or not _group_moving.is_empty()
	# A release over the UI never reaches _unhandled_input: drop the box or the press
	# then, or the camera would stay blocked.
	if (_box_from != null or _press_obj != null) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_box_from = null
		_box_active = false
		_press_obj = null
		_hud.show_select_box(Rect2())
		if not _drag_move:
			_cam.drag_blocked = false
	var shown: Array = []  # [cell, color]
	var hovered := get_viewport().gui_get_hovered_control()
	var floor_p: Variant = null if hovered else _mouse_on_plane(0.0)
	var c: Variant = null if floor_p == null else world_to_cell(floor_p)
	if not _group_moving.is_empty():
		if floor_p != null:
			var gp: Variant = _mouse_on_plane(0.0)
			_update_group_ghosts(Vector2((gp as Vector3).x, (gp as Vector3).z), shown)
	elif _box_active:
		# Live preview of what the box will select.
		var mp := get_viewport().get_mouse_position()
		var list := _selection() if _box_add else ([] as Array[Placeable])
		for o in _objects_in_screen_box(Rect2(_box_from, mp - (_box_from as Vector2)).abs()):
			if o not in list:
				list.append(o)
		for o in list:
			for oc in o.cells:
				shown.append([oc, COLOR_SELECT])
	elif not _group.is_empty():
		for o in _group:
			for oc in o.cells:
				shown.append([oc, COLOR_SELECT])
	elif _ghost:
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
			if _build_id == "security":
				_add_sight(_ghost.position, shown)
			for fc in _ghost.cells:
				shown.append([fc, COLOR_OK if ok else COLOR_BAD])
			for s in _ghost.seats:
				shown.append([s.access, COLOR_ACCESS])
	elif _sell_mode or _move_pick:
		var hovered_obj := _object_under_mouse() if c != null else null
		if hovered_obj:
			for oc in hovered_obj.cells:
				shown.append([oc, COLOR_BAD if _sell_mode else COLOR_SELECT])
	elif _expand_mode != "":
		_expand_cursor(c, shown)
	elif _selected:
		if _selected.id == "security":
			_add_sight(_selected.position, shown)
		for oc in _selected.cells:
			shown.append([oc, COLOR_SELECT])
		for s in _selected.seats:
			shown.append([s.access, COLOR_ACCESS])
	_show_quads(shown)


## The floor a guard at `at` watches (GUARD_SIGHT around his post).
func _add_sight(at: Vector3, shown: Array) -> void:
	var r := ceili(GUARD_SIGHT)
	var c0 := world_to_cell(at)
	for dx in range(-r, r + 1):
		for dz in range(-r, r + 1):
			var c := c0 + Vector2i(dx, dz)
			if _floor.has(c) and cell_center(c).distance_to(Vector3(at.x, 0, at.z)) <= GUARD_SIGHT:
				shown.append([c, COLOR_SIGHT])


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
			# Entries with a third `true` draw through walls (new floor behind a wall).
			var xray: bool = list[i].size() > 2 and list[i][2]
			q.material_override = _quad_mats_xray[list[i][1]] if xray else _quad_mats[list[i][1]]


# --- economy & guests --------------------------------------------------------

func attraction() -> int:
	var a := 5.0 + (reputation - 50.0) / 5.0 + float(Rating.ATTRACTION[stars - 1])
	if not live_match().is_empty():
		a += SPORTS_LIVE_ATTRACT
	elif not open_match().is_empty():
		a += SPORTS_LIVE_ATTRACT / 2
	for o in objects:
		a += float(o.def.attract)
	return maxi(1, roundi(a))


## Seats at games (ATMs don't count).
func seat_count() -> int:
	var seats := 0
	for o in objects:
		if o.def.has("game") and o.def.game.type not in Catalog.SERVICES:
			seats += o.seats.size()
	return seats


## How many guests fit: by the seats at games, plus the sportsbook's fans (a seat on
## each fan sofa and a few standing).
func capacity() -> int:
	var fans := 0
	if has_sports_hall():
		fans = 4
		for o in objects:
			if o.def.has("game") and o.def.game.type == "watch":
				fans += o.seats.size()
	return 1 + roundi(seat_count() * 1.25) + fans


func min_bet() -> int:
	var m := 1 << 30
	for o in objects:
		if o.def.has("game") and o.def.game.has("bet"):
			m = mini(m, o.def.game.bet[0])
	return m if m < (1 << 30) else 5


## Picks a free seat for `v`: kind "game" (affordable games, by liking) or a service type
## (see Catalog.SERVICES, the nearest free one).
func pick_seat(v: Visitor, kind: String, avoid: Placeable) -> Dictionary:
	var cands: Array = []
	var total := 0.0
	var nearest := {}
	var nearest_len := INF
	for o in objects:
		if not o.def.has("game"):
			continue
		var g: Dictionary = o.def.game
		if (g.type in Catalog.SERVICES) != (kind != "game") or (kind != "game" and g.type != kind):
			continue
		# A table without a dealer is closed.
		if o.def.has("dealer") and o.dealer == 0:
			continue
		if g.type == "sports" and (open_match().is_empty() or v.kind in ["cheater", "counter"] or v.sports_bet != null):
			continue
		if v.kind == "fan" and g.type != "sports":
			continue
		if g.has("bet") and int(g.bet[0]) > v.wallet:
			continue
		var bonus := hall_bonus_of(o)
		if bonus == "vip" and v.wallet < VIP_MIN_WALLET:
			continue
		var pref := _seat_preference(v, o, bonus)
		for i in o.seats.size():
			# Services (bar, restroom, ATM): the closest free one on foot.
			if kind != "game" and o.seats[i].occupant == null:
				var path := find_path(v.position, o.seats[i].access)
				var length := INF if path.is_empty() else float(path.size())
				if length < nearest_len or nearest.is_empty():
					nearest = {"obj": o, "idx": i}
					nearest_len = length
				continue
			if o.seats[i].occupant == null:
				var w := (1.0 + float(o.def.attract)) * pref
				if o == avoid:
					w *= 0.15
				cands.append([o, i, w])
				total += w
	if kind != "game":
		return nearest
	var r := randf() * total
	for cand in cands:
		r -= cand[2]
		if r <= 0.0:
			return {"obj": cand[0], "idx": cand[1]}
	return {}


## How much a guest of this kind likes a game (multiplies its pick weight).
func _seat_preference(v: Visitor, o: Placeable, bonus: String) -> float:
	var g: Dictionary = o.def.game
	if not g.has("bet"):
		return 1.0
	var w := 1.0
	if g.type == "sports":
		return SPORTS_PULL * {"student": 2.0, "tourist": 1.5, "regular": 1.3}.get(v.kind, 1.0)
	match v.kind:
		"student":
			if int(g.bet[0]) <= 15:
				w *= 3.0
			if bonus == "retro":
				w *= 3.0
		"regular":
			if g.type == "slot":
				w *= 3.0
		"high_roller", "celebrity":
			w *= maxf(1.0, int(g.bet[1]) / 30.0)
			if bonus == "vip":
				w *= 4.0
		"counter":
			if g.type == "cards":
				w *= 6.0
		"cheater":
			if g.type == "cards" or g.type == "table":
				w *= 4.0
	if bonus == "retro":
		w *= 1.5
	if g.type == "cards" and tournament_running():
		w *= TOURNAMENT_PULL
	return w


func on_round(obj: Placeable, bet: int, payout: int, v: Visitor) -> void:
	if tournament_running() and obj.def.game.type == "cards":
		_tournament_entry(v)
	money += bet - payout
	today.bets += bet
	today.payouts += payout
	if payout - bet > int(records.win):
		records.win = payout - bet
		records.win_item = obj.def.name
		records.win_week = current_week()
		_hud.set_history(history, records)
	var pos := obj.position + Vector3.UP * 2.4
	var delay: float = obj.def.game.get("reveal", 1.4 if obj.def.game.type == "slot" else 0.2)
	# The game may be sold before the result shows, so keep what the card needs.
	var item_id := obj.id
	var item_name: String = obj.def.name
	get_tree().create_timer(delay).timeout.connect(func() -> void:
		# The guest's winnings over the bet, as the casino loses them.
		if payout > 0:
			var big := payout >= bet * Placeable.BIG_WIN
			float_text(pos, tr("FLOAT_WIN") % Hud.money_str(payout - bet), Hud.RED if big else Color(1, 0.7, 0.5), 56 if big else 40)
		else:
			float_text(pos, "+" + Hud.money_str(bet), Hud.GREEN, 36)
		if payout >= bet * JACKPOT_MULT:
			_hud.notify("jackpot", Hud.GOLD, "item:" + item_id, tr("EVT_JACKPOT_TITLE"), tr("EVT_JACKPOT") % Hud.money_str(payout),
				tr(item_name), 3.5)
	)


func on_atm(obj: Placeable, cash: int) -> void:
	money += 10
	today.fees += 10
	float_text(obj.position + Vector3.UP * 2.0, tr("FLOAT_FEE"), Hud.GREEN, 32)
	float_text(obj.position + Vector3.UP * 2.4, tr("FLOAT_WITHDRAW") % Hud.money_str(cash), Hud.TEXT, 28)


func change_reputation(delta: float) -> void:
	reputation = clampf(reputation + delta, 0.0, 100.0)


## Guards near the game (and a pro dealer at it) spot a cheater on the spot; the
## security room spots him anywhere on the cameras and sends the nearest guard.
## A caught cheater loses all his chips and is taken out.
func try_catch_cheater(v: Visitor, obj: Placeable) -> bool:
	var seen := 0
	for o in objects:
		if o.id == "security" and not o.has_meta("guard_out") and o.position.distance_to(obj.position) <= GUARD_SIGHT:
			seen += 1
	var on_spot := randf() < minf(0.6, GUARD_CATCH * seen) or (obj.dealer == 2 and randf() < DEALER_PRO_CATCH)
	var on_camera := not on_spot and has_staff("security") and randf() < CAMERA_CATCH
	if not on_spot and not on_camera:
		return false
	# Security takes all of the cheater's chips: the winnings and the rest of the stake.
	var taken := v.wallet
	money += taken
	today.confiscated += taken
	today.caught += 1
	v.wallet = 0
	v.won_total = v.spent_total
	change_reputation(1.0)
	float_text(obj.position + Vector3.UP * 2.6, tr("FLOAT_CHEATER_CAM" if on_camera else "FLOAT_CHEATER"), Hud.GOLD, 44)
	_hud.notify("cheater", Hud.GOLD, "guest:security", tr("EVT_CHEATER_CAM_TITLE" if on_camera else "EVT_CHEATER_TITLE"),
		tr("EVT_CHEATER") % Hud.money_str(taken), tr("EVT_REP_UP") % "1")
	if on_camera:
		_send_guard(v)  # the nearest guard walks over; with none he is just shown out
	else:
		v.throw_out()
	return true


func on_rig_noticed(v: Visitor, obj: Placeable) -> void:
	today.rig_noticed += 1
	change_reputation(-0.5)
	float_text(v.global_position + Vector3.UP * 2.1, tr("FLOAT_RIGGED"), Color(1, 0.55, 0.3))
	if obj == _selected:
		_refresh_info()


func change_rtp(obj: Placeable, delta: float) -> void:
	if obj == null or not obj.def.has("game") or not obj.def.game.has("rtp"):
		return
	obj.rtp = clampf(snappedf(obj.rtp + delta, 0.01), RTP_MIN, RTP_MAX)
	_refresh_info()


## Picks 2-3 days of week `week_no` for inspections, always including inspection-day
## events. The very first day of the game is left alone.
func _plan_inspections(week_no: int) -> void:
	inspection_days.clear()
	var others: Array[int] = []
	for i in WEEK_DAYS:
		if DayEvents.sure_inspection(week_events[i]):
			inspection_days.append(i)
		elif not (week_no == 1 and i == 0):
			others.append(i)
	others.shuffle()
	var visits := randi_range(INSPECTIONS_PER_WEEK[0], INSPECTIONS_PER_WEEK[1])
	while inspection_days.size() < visits and not others.is_empty():
		inspection_days.append(others.pop_back())


## On an inspection day the inspector comes at a random time.
func _plan_inspection() -> void:
	_inspector_at = randf_range(0.2, 0.7) if (day - 1) % WEEK_DAYS in inspection_days else -1.0


func _send_inspector() -> void:
	_inspector_at = -1.0
	var games: Array[Placeable] = []
	for o in objects:
		if o.rtp > 0.0:
			games.append(o)
	if games.is_empty():
		return
	games.shuffle()
	# He tends to look at illegal machines first.
	var order: Array[Placeable] = []
	for o in games:
		if o.rtp < LEGAL_RTP - 0.001 and randf() < 0.6:
			order.push_front(o)
		else:
			order.append(o)
	_inspector_fined = false
	_inspector = _spawn_visitor("inspector")
	_inspector.start_inspection(order.slice(0, 3))
	_hud.notify("inspector", Color(0.55, 0.8, 1.0), "guest:inspector", tr("EVT_INSPECTOR_TITLE"), tr("EVT_INSPECTOR"),
		tr("EVT_INSPECTOR_HINT") % roundi(LEGAL_RTP * 100), 4.0)


func inspector_check(_v: Visitor, obj: Placeable) -> void:
	var pos := obj.position + Vector3.UP * 2.6
	if obj.rtp >= LEGAL_RTP - 0.001:
		float_text(pos, tr("FLOAT_INSPECT_OK"), Hud.GREEN)
		return
	_inspector_fined = true
	money -= INSPECTOR_FINE
	today.fines += INSPECTOR_FINE
	obj.rtp = obj.def.game.rtp
	change_reputation(-INSPECTOR_FINE_REP)
	float_text(pos, tr("FLOAT_FINE") % Hud.money_str(INSPECTOR_FINE), Hud.RED, 48)
	_hud.notify("fine", Hud.RED, "item:" + obj.id, tr("EVT_FINE_TITLE") % Hud.money_str(INSPECTOR_FINE),
		tr("EVT_FINE") % tr(obj.def.name), tr("EVT_REP_DOWN") % String.num(INSPECTOR_FINE_REP), 4.0)
	if obj == _selected:
		_refresh_info()


## A guest gave up waiting for a free seat. The HUD merges a crowd leaving
## at once into one card.
func visitor_turned_away(v: Visitor) -> void:
	today.lost += 1
	var before := reputation
	_count_mood(LOST_GUEST_MOOD, true)
	float_text(v.global_position + Vector3.UP * 2.1, tr("FLOAT_NO_SEATS"), Color(1, 0.4, 0.4))
	_hud.notify_guest_lost(v.model_id, maxf(before - reputation, 0.0))


func visitor_left(v: Visitor) -> void:
	visitors.erase(v)
	if v.kind == "celebrity":
		_celebrity_left(v)
	if v.kind == "inspector":
		_inspector = null
		if not _inspector_fined:
			change_reputation(2.0)
			_hud.notify("inspector_ok", Hud.GREEN, "guest:inspector:happy", tr("EVT_INSPECTOR_OK_TITLE"), tr("EVT_INSPECTOR_OK"),
				tr("EVT_REP_UP") % "2")
		return
	if v.kind == "cheater" and v.won_total > v.spent_total:
		today.cheat_loss += v.won_total - v.spent_total
	_counter_left(v)
	if v.spent_total == 0:
		return
	today.guests += 1
	# Leaving in profit pleases; losing everything doesn't.
	var mood := v.mood
	if v.won_total >= v.spent_total:
		mood += 15.0
	elif v.wallet < min_bet():
		mood -= 10.0
	_count_mood(clampf(mood, 0.0, 100.0), v.kind != "cheater" and v.kind != "counter")


## Adds a leaving guest's mood to today's stats and, unless `moves_rep` is off
## (cheaters), pulls the reputation towards it.
func _count_mood(mood: float, moves_rep: bool) -> void:
	today.mood_sum += roundi(mood)
	today.mood_n += 1
	if moves_rep:
		change_reputation((mood - reputation) * REP_FOLLOW)


## A guest bought a drink.
func on_bar(obj: Placeable, v: Visitor) -> void:
	var price := DRINK_PRICE_RICH if v.is_rich() else DRINK_PRICE
	if v.wallet < price:
		return
	v.wallet -= price
	money += price
	today.bar += price
	obj.profit += price
	obj.rounds += 1
	float_text(obj.position + Vector3.UP * 2.3, "+" + Hud.money_str(price), Hud.GREEN, 30)


func has_service(type: String) -> bool:
	for o in objects:
		if o.def.has("game") and o.def.game.type == type:
			return true
	return false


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
	_update_vault_loot()
	var minutes := int(hour() * 60)
	_hud.update_stats({
		"money": money,
		"week": (day - 1) / WEEK_DAYS + 1,
		"week_day": (day - 1) % WEEK_DAYS + 1,
		"event": day_event(),
		"clock": "%02d:%02d" % [minutes / 60, minutes % 60],
		"visitors": visitors.size(),
		"capacity": capacity(),
		"reputation": reputation,
		"attraction": attraction(),
		"today_net": _net(today),
		"mood": today.mood_sum / today.mood_n if today.mood_n > 0 else -1,
		"license": license_level,
		"goals": license_goals(),
		"stars": stars,
		"stars_tip": _stars_tip(),
	})


## Info panel for the selected object, or for the one being carried.
func _refresh_info() -> void:
	if not _group.is_empty():
		_refresh_group_info()
		return
	var carrying := _selected == null
	if carrying and _moving.is_empty():
		return
	var d: Dictionary = Catalog.ITEMS[_moving.id] if carrying else _selected.def
	var lines: Array[String] = [Catalog.describe(d)]
	if d.has("game") and d.game.type == "toilet":
		lines.append(tr("INFO_RESTROOM") % (_moving.rounds if carrying else _selected.rounds))
	if d.has("game") and d.game.type == "bar":
		lines.append(tr("INFO_BAR") % [Hud.money_str(_moving.profit if carrying else _selected.profit), _moving.rounds if carrying else _selected.rounds])
	if d.has("game") and d.game.type not in Catalog.SERVICES:
		lines.append(tr("INFO_PROFIT") % Hud.money_str(_moving.profit if carrying else _selected.profit))
		lines.append(tr("INFO_ROUNDS") % (_moving.rounds if carrying else _selected.rounds))
	if not carrying and _selected.seats.size() > 0:
		lines.append(tr("INFO_SEATS") % [_selected.occupied_seats(), _selected.seats.size()])
	lines.append(tr("HUD_APPEAL") % d.attract)
	lines.append(tr("HUD_UPKEEP") % d.upkeep)
	if d.has("dealer"):
		var level: int = _moving.dealer if carrying else _selected.dealer
		lines.append(tr("INFO_DEALER_" + ["NONE", "NOVICE", "PRO"][level]) % Hud.money_str(DEALER_WAGE[level]))
	_hud.set_info_dealer(_selected.dealer if not carrying and d.has("dealer") else -1)
	var sell_price: int = d.price / 2 if not carrying and _selected.removable else -1
	var rtp := -1.0
	if not carrying and d.has("game") and d.game.has("rtp"):
		rtp = _selected.rtp
		if rtp < LEGAL_RTP - 0.001:
			lines.append(tr("INFO_ILLEGAL") % roundi(LEGAL_RTP * 100))
		elif _selected.rigging() > 0.0 and d.game.type != "sports":
			lines.append(tr("INFO_RIGGED"))
	if not carrying and d.has("game") and d.game.type == "sports":
		lines.append_array(_match_lines(_selected.rtp))
	if not carrying and d.has("game") and d.game.type == "cards":
		var reason := _tournament_block()
		_hud.set_info_tournament(tr("HUD_TOURNAMENT_BOOK") if reason == "" else reason, reason == "")
	else:
		_hud.set_info_tournament("", false)
	if not carrying:
		var tags: Array = d.get("tags", [])
		if not tags.is_empty():
			lines.append(tr("INFO_THEME") % tr(_theme_name(tags[0])))
	_hud.show_info(tr(d.name), "\n".join(lines), sell_price, not carrying, rtp, LEGAL_RTP)


# --- saving ----------------------------------------------------------------------

## Writes the save; `announce` shows a card about it (the menu's Save button). False if it failed.
func save_game(announce: bool) -> bool:
	var ok := SaveGame.write(SaveGame.active_slot, _save_data())
	if announce and ok:
		_hud.notify("saved", Hud.GREEN, "day:%d" % ((day - 1) % WEEK_DAYS + 1), tr("EVT_SAVED_TITLE"),
			tr("SLOT_N") % SaveGame.active_slot + " · " + _date_text())
	elif announce:
		_hud.notify("saved", Hud.RED, "coin", tr("EVT_SAVE_FAILED_TITLE"), tr("EVT_SAVE_FAILED"))
	return ok


func _date_text() -> String:
	var minutes := int(hour() * 60)
	return tr("HUD_DAY") % [current_week(), tr("WEEKDAY_FULL_%d" % ((day - 1) % WEEK_DAYS + 1)), "%02d:%02d" % [minutes / 60, minutes % 60]]


## Everything needed to go on later. Guests are not kept: new ones come in.
func _save_data() -> Dictionary:
	var objs := []
	for o in objects:
		objs.append({"id": o.id, "x": o.anchor.x, "y": o.anchor.y, "rot": o.rot, "removable": o.removable,
			"rtp": o.rtp, "profit": o.profit, "rounds": o.rounds, "dealer": o.dealer})
	# Objects carried in move mode go back to where they were picked up.
	for e in _group_moving:
		var m: Dictionary = e.m
		objs.append({"id": m.id, "x": m.anchor.x, "y": m.anchor.y, "rot": m.rot, "removable": m.removable,
			"rtp": m.rtp, "profit": m.profit, "rounds": m.rounds, "dealer": m.dealer})
	if not _moving.is_empty():
		objs.append({"id": _moving.id, "x": _moving.anchor.x, "y": _moving.anchor.y, "rot": _moving.rot,
			"removable": _moving.removable, "rtp": _moving.rtp, "profit": _moving.profit, "rounds": _moving.rounds,
			"dealer": _moving.dealer})
	var hall_rects := []
	for r in halls:
		hall_rects.append([r.position.x, r.position.y, r.size.x, r.size.y])
	return {"money": money, "reputation": reputation, "day": day, "day_time": day_time,
		"today": today, "week": week, "rep_at_week_start": _rep_at_week_start,
		"week_events": week_events, "inspection_days": inspection_days, "inspector_at": _inspector_at,
		# A tournament that is on starts over after loading.
		"tournament_week": _tournament_week, "tournament_at": hour() if tournament_running() else _tournament_at,
		"license": license_level, "day_profits": _day_profits, "tournaments_held": tournaments_held, "stars": stars,
		"history": history, "records": records,
		"halls": hall_rects, "hall_themes": hall_themes, "hall_kinds": hall_kinds, "staff_rooms": staff_rooms, "expansions": expansions,
		"door_x": door_x[0], "objects": objs}


func _load_game(d: Dictionary) -> void:
	money = int(d.money)
	reputation = float(d.reputation)
	day = int(d.day)
	day_time = float(d.day_time)
	for k: String in today:
		today[k] = int(d.today.get(k, 0))
		week[k] = int(d.week.get(k, 0))
	_rep_at_week_start = float(d.rep_at_week_start)
	week_events.clear()
	for e: String in d.week_events:
		week_events.append(e if DayEvents.EVENTS.has(e) else "")
	inspection_days.clear()
	for i: float in d.inspection_days:
		inspection_days.append(int(i))
	_inspector_at = float(d.inspector_at)
	_tournament_week = int(d.get("tournament_week", 0))
	_tournament_at = float(d.get("tournament_at", -1.0))
	_day_profits.clear()
	for p: float in d.get("day_profits", []):
		_day_profits.append(int(p))
	tournaments_held = int(d.get("tournaments_held", 0))
	stars = int(d.get("stars", 1))
	history.clear()
	for h: Dictionary in d.get("history", []):
		history.append({"week": int(h.week), "net": int(h.net), "reputation": float(h.reputation), "guests": int(h.guests)})
	for k: String in d.get("records", {}):
		records[k] = d.records[k]
	_hud.set_history(history, records)
	halls.clear()
	for r: Array in d.halls:
		halls.append(Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])))
	hall_themes.assign(d.hall_themes)
	hall_kinds.clear()
	var kinds: Array = (d.get("hall_kinds", []) as Array).duplicate()
	for i in halls.size():
		hall_kinds.append(String(kinds[i]) if i < kinds.size() else "")
	staff_rooms.clear()
	for s: String in (d.get("staff_rooms", ["vault"]) as Array).duplicate():
		if STAFF_ROOMS.has(s):
			staff_rooms.append(s)
	# A security room bought as a shop item in an early build becomes the staff room.
	for o: Dictionary in d.objects:
		if o.id == "security_room" and not has_staff("security"):
			staff_rooms.append("security")
	_theme_active.clear()
	_theme_active.resize(halls.size())
	expansions = int(d.expansions)
	var door_dx := int(d.get("door_x", door_x[0])) - door_x[0]
	for k in door_x.size():
		door_x[k] += door_dx
	_entrance.position.x += door_dx
	_build_halls()
	_cam.set_bounds(_camera_bounds())
	_loading = true
	for o: Dictionary in d.objects:
		if not Catalog.ITEMS.has(o.id):
			continue
		# Restrooms from older saves may stand in the middle of a hall: refunded instead.
		var item: Dictionary = Catalog.ITEMS[o.id]
		if item.get("wall", false) and not _against_wall(item, Vector2i(int(o.x), int(o.y)), int(o.rot)):
			money += int(item.price)
			continue
		var obj := place_object(o.id, Vector2i(int(o.x), int(o.y)), int(o.rot), false, bool(o.removable))
		obj.rtp = float(o.rtp)
		obj.profit = int(o.profit)
		obj.rounds = int(o.rounds)
		obj.set_dealer(int(o.get("dealer", 1)))
	_loading = false
	# Saves from before staff rooms get the vault too (see _clear_staff_door()).
	if not d.has("staff_rooms"):
		_clear_staff_door("vault")
		_build_halls()
	_plan_matches()
	# Saves from before licenses: the level the casino has already grown into.
	license_level = int(d.get("license", 0))
	if license_level == 0:
		license_level = License.level_for_halls(halls.size())
		for o in objects:
			license_level = maxi(license_level, License.item_level(o.id))
		for theme in hall_themes:
			license_level = maxi(license_level, License.theme_level(theme))
	_build_plot()


# --- star rating ---------------------------------------------------------------

## A celebrity in the casino brings this many more guests.
const CELEBRITY_FLOW := 1.5
## Size of a tour group.
const TOUR_SIZE := [6, 10]
var stars := 1
var _tour_at := -1.0  # hour today when a tour group arrives, -1: none
var _celebrity_at := -1.0  # hour today when a celebrity comes, -1: none


func _profit_7_days() -> int:
	return _goal_value("profit")


## Reviews the stars at the end of a day (they can go up or down).
func _review_stars() -> void:
	var now := Rating.stars_for(reputation, _profit_7_days(), Rating.amenities(objects))
	if now == stars:
		return
	var up := now > stars
	stars = now
	if up:
		var perks := tr("STAR_PERKS_%d" % stars)
		_hud.notify("stars", Hud.GOLD, "hall", tr("EVT_STAR_UP_TITLE") % stars, perks, "", 6.0)
		var r := halls[0]
		Confetti.burst(self, Vector3(r.get_center().x, 3.0, r.get_center().y), Vector2(r.size), 160)
	else:
		_hud.notify("stars", Hud.RED, "hall", tr("EVT_STAR_DOWN_TITLE") % stars, tr("EVT_STAR_DOWN"), "", 6.0)


## Today's tour group and celebrity, by the chances of the current stars.
func _plan_star_guests() -> void:
	_tour_at = randf_range(10.0, 20.0) if randf() < Rating.TOUR_CHANCE[stars - 1] else -1.0
	_celebrity_at = randf_range(18.0, 23.0) if randf() < Rating.CELEBRITY_CHANCE[stars - 1] else -1.0


func _tour_group() -> void:
	var n := randi_range(TOUR_SIZE[0], TOUR_SIZE[1])
	_city.tour_bus((door_x[0] + door_x[-1] + 1) * 0.5, n, func(at: Vector3) -> void: _spawn_visitor("tourist", at))
	_hud.notify("tour", Hud.GOLD, "guest:75:happy", tr("EVT_TOUR_TITLE"), tr("EVT_TOUR") % n, "", 5.0)


## A leaving celebrity moves the reputation by how he liked it: mood 50 is neutral.
func _celebrity_left(v: Visitor) -> void:
	var delta := clampf((v.mood - 50.0) / 4.0, -8.0, 10.0)
	change_reputation(delta)
	var good := delta >= 0.0
	_hud.notify("celebrity", Hud.GREEN if good else Hud.RED, "guest:75:happy", tr("EVT_CELEBRITY_LEFT_TITLE"),
		tr("EVT_CELEBRITY_LEFT_GOOD" if good else "EVT_CELEBRITY_LEFT_BAD"),
		tr("EVT_REP_UP") % str(roundi(delta)) if good else tr("EVT_REP_DOWN") % str(roundi(-delta)), 5.0)


## Tooltip of the stars: what the rating is made of and what the next star needs.
func _stars_tip() -> String:
	var amen := Rating.amenities(objects)
	var lines: Array[String] = [tr("STARS_TIP_TITLE") % stars]
	if stars < Rating.MAX_STARS:
		var n: Array = Rating.NEEDS[stars + 1]
		lines.append(tr("STARS_TIP_NEXT") % (stars + 1))
		lines.append(tr("STARS_TIP_REP") % [roundi(reputation), n[0]])
		lines.append(tr("STARS_TIP_PROFIT") % [Hud.money_str(_profit_7_days()), Hud.money_str(n[1])])
		lines.append(tr("STARS_TIP_AMEN") % [roundi(amen * 100), roundi(n[2] * 100)])
		lines.append(tr("STAR_PERKS_%d" % (stars + 1)))
	else:
		lines.append(tr("STARS_TIP_MAX"))
	lines.append(tr("STARS_TIP_REVIEW"))
	return "\n".join(lines)


# --- history ---------------------------------------------------------------------

func _add_history(week_n: int, net: int, guests: int) -> void:
	history.append({"week": week_n, "net": net, "reputation": snappedf(reputation, 0.1), "guests": guests})
	if history.size() == 1 or net > int(records.best_week):
		records.best_week = net
		records.best_week_n = week_n
	if guests > int(records.guests):
		records.guests = guests
		records.guests_week = week_n
	records.reputation = maxf(float(records.reputation), reputation)
	_hud.set_history(history, records)


# --- license -------------------------------------------------------------------

## Goals for the next license level with progress: [{kind, target, value, done}];
## empty at the top level.
func license_goals() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for g: Array in License.GOALS.get(license_level + 1, []):
		var value := _goal_value(g[0])
		out.append({"kind": g[0], "target": g[1], "value": value, "done": value >= g[1]})
	return out


func _goal_value(kind: String) -> int:
	match kind:
		"profit":
			var sum := _net(today)
			for p in _day_profits:
				sum += p
			return sum
		"halls":
			return halls.size()
		"reputation":
			return floori(reputation)
		"theme":
			return _theme_active.count(true)
		"tournament":
			return tournaments_held
	return 0


func _check_license() -> void:
	var goals := license_goals()
	if goals.is_empty() or _loading:
		return
	for g in goals:
		if not g.done:
			return
	license_level += 1
	_hud.notify_license_up(license_level, License.unlocks(license_level))
	var r := halls[0]
	Confetti.burst(self, Vector3(r.get_center().x, 3.0, r.get_center().y), Vector2(r.size), 200)
	_build_plot()
	_refresh_hall_panel()


## The license the next hall needs, 0 if the current one allows it.
func _plot_license() -> int:
	if halls.size() < License.HALLS[license_level - 1]:
		return 0
	return License.level_for_halls(halls.size() + 1)


## Hires a dealer of `level` for a table (0 dismisses: the table closes and its players leave).
func hire_dealer(obj: Placeable, level: int) -> void:
	if obj == null or not obj.def.has("dealer") or level == obj.dealer:
		return
	if level == 0:
		obj.kick_all()
	obj.set_dealer(level)
	_refresh_info()


func _notify_locked(level: int, picture: String) -> void:
	_hud.notify("locked", Hud.RED, picture, tr("EVT_LOCKED_TITLE") % level, tr("EVT_LOCKED"), "", 3.0)


# --- card counters -------------------------------------------------------------

## Open decisions about spotted card counters: decision id -> guest (untyped: he may
## have been freed).
var _counters := {}
var _next_decision := 1
## Guards out walking a guest to the door (untyped: one may be freed on the way).
var _guards := []


## A guest played a round. A card counter at a card table may be noticed by the dealer;
## any guest who has won a lot from the casino is brought up for a decision, and again
## once he has won more after being allowed to stay.
func on_guest_round(v: Visitor, obj: Placeable) -> void:
	if v.kind == "inspector" or not obj.def.game.has("bet"):
		return
	if v.decision_id > 0:
		_hud.update_decision(v.decision_id, _counter_text(v, obj))
		return
	if v.kind == "counter" and not v.spotted and obj.def.game.type == "cards":
		if randf() < COUNTER_SPOT[obj.dealer]:
			v.mark_counter()
			_ask_about_counter(v, obj, "DEC_COUNTER_TITLE")
		return
	var first := WINNER_ASK_RICH if v.is_rich() else WINNER_ASK
	var next := first if v.kept_net == 0 else v.kept_net + (COUNTER_REASK if v.spotted else first / 2)
	if _counter_net(v) >= next:
		_ask_about_counter(v, obj, "DEC_COUNTER_AGAIN" if v.spotted else "DEC_WINNER_TITLE")


func _counter_net(v: Visitor) -> int:
	return v.won_total - v.spent_total


func _counter_text(v: Visitor, obj: Placeable) -> String:
	var net := _counter_net(v)
	var line := tr("DEC_COUNTER_WON") if net >= 0 else tr("DEC_COUNTER_LOST")
	return line % [Hud.money_str(absi(net)), v.rounds_played]


func _ask_about_counter(v: Visitor, obj: Placeable, title: String) -> void:
	var id := _next_decision
	_next_decision += 1
	v.decision_id = id
	_counters[id] = v
	# What staying means on an average bet at this game: a known counter keeps his edge,
	# anyone else (as far as the casino can tell) is just lucky and the house edge works.
	var g: Dictionary = obj.def.game
	var bet: float = (g.bet[0] + g.bet[1]) * 0.5 * bet_multiplier(obj)
	var hint: String
	if v.spotted:
		hint = tr("DEC_COUNTER_HINT") % [str(roundi(COUNTER_KICK_REP)), Hud.money_str(roundi(bet * (Placeable.COUNTER_RTP - 1.0)))]
	else:
		hint = tr("DEC_WINNER_HINT") % [str(roundi(COUNTER_KICK_REP)), Hud.money_str(maxi(1, roundi(bet * (1.0 - obj.rtp))))]
	_hud.show_decision(id, Color(1.0, 0.6, 0.25), "item:" + obj.id, tr(title), _counter_text(v, obj), hint,
		tr("DEC_KICK"), tr("DEC_KEEP"))


func _on_counter_decision(id: int, kick: bool) -> void:
	var v: Variant = _counters.get(id)
	_counters.erase(id)
	if v == null or not is_instance_valid(v):
		return
	var guest := v as Visitor
	guest.decision_id = 0
	if not kick:
		guest.kept_net = _counter_net(guest)
		return
	# Already on his way out: nothing to do, and nobody sees a scene.
	if guest.leaving:
		_hud.notify("counter", Color(1.0, 0.6, 0.25), "item:card_table", tr("EVT_COUNTER_GONE_TITLE"),
			tr("EVT_COUNTER_GONE") % Hud.money_str(maxi(_counter_net(guest), 0)))
		return
	change_reputation(-COUNTER_KICK_REP)
	float_text(guest.global_position + Vector3.UP * 2.3, tr("FLOAT_ASKED_OUT"), Color(1.0, 0.6, 0.25), 36)
	_hud.notify("counter", Color(1.0, 0.6, 0.25), "item:card_table", tr("EVT_COUNTER_KICKED_TITLE"),
		tr("EVT_COUNTER_KICKED") % Hud.money_str(maxi(_counter_net(guest), 0)), tr("EVT_REP_DOWN") % str(roundi(COUNTER_KICK_REP)))
	_send_guard(guest)


## A guard from the nearest free post walks the guest out; with none free he just goes.
func _send_guard(guest: Visitor) -> void:
	var post: Placeable = null
	for o in objects:
		if o.id == "security" and not o.has_meta("guard_out") \
				and (post == null or o.position.distance_to(guest.position) < post.position.distance_to(guest.position)):
			post = o
	if post == null or find_path(post.position, guest.reach_cell()).is_empty():
		guest.throw_out()
		return
	guest.wait_for_guard()
	post.set_npc_visible(false)
	var guard := Visitor.new()
	add_child(guard)
	guard.setup(self, post.position, "guard")
	_guards.append(guard)
	guard.escort(guest, post)


func guard_back(guard: Visitor) -> void:
	_guards.erase(guard)
	guard.queue_free()


## A guest leaves: a counter's winnings go to the stats; an open decision about him closes.
func _counter_left(v: Visitor) -> void:
	if v.kind == "counter":
		today.counter_loss += maxi(_counter_net(v), 0)
	if v.decision_id > 0:
		_counters.erase(v.decision_id)
		_hud.close_decision(v.decision_id)
		v.decision_id = 0
		_hud.notify("counter", Color(1.0, 0.6, 0.25), "item:card_table", tr("EVT_COUNTER_GONE_TITLE"),
			tr("EVT_COUNTER_GONE") % Hud.money_str(maxi(_counter_net(v), 0)))


# --- sportsbook ------------------------------------------------------------------

func has_sports_hall() -> bool:
	return "sports" in hall_kinds


func _hall_style(i: int) -> Dictionary:
	return SPORTS_STYLE if hall_kinds[i] == "sports" else THEME_STYLE[hall_themes[i]]


## Sportsbook items only in the sportsbook; casino games never there.
func _hall_kind_ok(d: Dictionary, cells: Array) -> bool:
	var sports_only: bool = d.get("sports_only", false)
	var casino_game: bool = not sports_only and d.has("game") and d.game.has("bet")
	for c: Vector2i in cells:
		var in_sports := hall_kinds[_floor[c]] == "sports"
		if (sports_only and not in_sports) or (casino_game and in_sports):
			return false
	return true


func in_sports_hall(pos: Vector3) -> bool:
	var c := world_to_cell(pos)
	return _floor.has(c) and hall_kinds[_floor[c]] == "sports"


## A free floor cell in the sportsbook to watch from (standing).
func sports_spot() -> Vector2i:
	var cells: Array[Vector2i] = []
	for c: Vector2i in _floor:
		if hall_kinds[_floor[c]] == "sports" and not _occupied.has(c) and not _reserved.has(c) and not _keep_clear.has(c):
			cells.append(c)
	return cells.pick_random() if not cells.is_empty() else random_free_cell()


## Today's three matches between random teams; a sportsbook opened during the day
## gets only those not started yet.
func _plan_matches() -> void:
	_matches.clear()
	if not has_sports_hall():
		return
	var teams: Array = SPORTS_TEAMS.duplicate()
	teams.shuffle()
	for k in MATCH_HOURS.size():
		var start: float = MATCH_HOURS[k]
		if start <= hour():
			continue
		var home := randf_range(0.6, 1.6)
		var away := randf_range(0.6, 1.6)
		var lam: Array[float] = [clampf(1.45 * home / away, 0.3, 3.5), clampf(1.15 * away / home, 0.25, 3.0)]
		_matches.append({"home": teams[k * 2], "away": teams[k * 2 + 1], "start": start, "lam": lam,
			"p": _match_chances(lam), "state": "open", "goals": [0, 0], "min": 0.0,
			"staked": [0, 0, 0], "liab": [0, 0, 0], "bets": [], "fans": -1, "next_fan": 0.0})


## Chances of a home win, a draw and an away win when each side scores goals
## (Poisson) at its rate.
static func _match_chances(lam: Array[float]) -> Array[float]:
	var home: Array[float] = []
	var away: Array[float] = []
	var fact := 1.0
	for g in 10:
		if g > 0:
			fact *= g
		home.append(exp(-lam[0]) * pow(lam[0], g) / fact)
		away.append(exp(-lam[1]) * pow(lam[1], g) / fact)
	var p: Array[float] = [0.0, 0.0, 0.0]
	for i in 10:
		for j in 10:
			p[0 if i > j else 1 if i == j else 2] += home[i] * away[j]
	var total := p[0] + p[1] + p[2]
	return [p[0] / total, p[1] / total, p[2] / total]


## Odds for the three outcomes: the fair ones times the counter's payout rate.
func match_odds(m: Dictionary, rtp: float) -> Array[float]:
	var out: Array[float] = []
	for i in 3:
		out.append(maxf(1.05, snappedf(rtp / float(m.p[i]), 0.05)))
	return out


## The match guests can bet on now: the next one whose betting window is open.
func open_match() -> Dictionary:
	for m in _matches:
		if m.state == "open" and hour() >= float(m.start) - BETTING_OPENS:
			return m
	return {}


func live_match() -> Dictionary:
	for m in _matches:
		if m.state == "live":
			return m
	return {}


func _pick_name(m: Dictionary, pick: int) -> String:
	return [m.home, tr("OUTCOME_DRAW"), m.away][pick]


## A guest at the counter bets part of his money on the open match; he leans to the
## favourite. The stake goes to the casino now, a win is paid after the match.
func place_sports_bet(v: Visitor, counter: Placeable) -> bool:
	var m := open_match()
	if m.is_empty():
		return false
	var g: Dictionary = counter.def.game
	var stake := clampi(roundi(v.wallet * randf_range(0.15, 0.4)), int(g.bet[0]), int(g.bet[1]))
	if v.is_rich():
		stake = maxi(stake, int(g.bet[1]) / 2)
	stake = mini(stake, v.wallet)
	if stake < int(g.bet[0]):
		return false
	var odds := match_odds(m, counter.rtp)
	var w: Array[float] = [pow(m.p[0], 0.7), pow(m.p[1], 0.7) * 0.8, pow(m.p[2], 0.7)]
	var r := randf() * (w[0] + w[1] + w[2])
	var pick := 0 if r < w[0] else 1 if r < w[0] + w[1] else 2
	v.wallet -= stake
	v.spent_total += stake
	v.sports_bet = m
	money += stake
	today.bets += stake
	counter.profit += stake
	counter.rounds += 1
	m.staked[pick] += stake
	m.liab[pick] += roundi(stake * odds[pick])
	m.bets.append({"v": v, "pick": pick, "stake": stake, "odds": odds[pick], "counter": counter})
	float_text(counter.position + Vector3.UP * 2.9, "+" + Hud.money_str(stake), Hud.GREEN, 34)
	float_text(v.global_position + Vector3.UP * 2.1, "%s ×%.2f" % [_pick_name(m, pick), odds[pick]], Hud.GOLD, 28)
	return true


func _update_matches() -> void:
	if _matches.is_empty():
		return
	var h := hour()
	for m in _matches:
		match m.state:
			"open":
				_send_fans(m, h)
				if h >= float(m.start):
					m.state = "live"
					_hud.notify("match", Hud.GOLD, "item:bet_counter", tr("EVT_MATCH_START_TITLE"),
						"%s – %s" % [m.home, m.away], tr("EVT_MATCH_STAKED") % Hud.money_str(_sum(m.staked)), 4.0)
			"live":
				var minute := clampf((h - float(m.start)) / MATCH_LENGTH * 90.0, 0.0, 90.0)
				var step := minute - float(m.min)
				if step > 0.0:
					for side in 2:
						if randf() < float(m.lam[side]) * step / 90.0:
							_goal(m, side)
					m.min = minute
				if minute >= 90.0:
					_finish_match(m)
	_update_sports_screen()


static func _sum(a: Array) -> int:
	var s := 0
	for x in a:
		s += int(x)
	return s


## Fans come for a match through its betting window, one by one, as long as there
## is a counter to bet at.
func _send_fans(m: Dictionary, h: float) -> void:
	var window_start := float(m.start) - BETTING_OPENS
	if h < window_start:
		return
	if int(m.fans) < 0:
		var sofa_seats := 0
		for o in objects:
			if o.def.has("game") and o.def.game.type == "watch":
				sofa_seats += o.seats.size()
		m.fans = mini(12, randi_range(MATCH_FANS.x, MATCH_FANS.y) + sofa_seats / 2)
		m.next_fan = maxf(h, window_start) + randf_range(0.1, 0.4)
	if int(m.fans) > 0 and h >= float(m.next_fan) and _has_bet_counter():
		_spawn_visitor("fan")
		m.fans -= 1
		m.next_fan = h + (float(m.start) - FANS_UNTIL - h) / maxf(1.0, float(m.fans) + 1.0)


## A new sportsbook comes with its betting counter (not for sale, like the casino's
## cashier): against the right wall facing into the hall, so the middle stays free
## for sofas in front of the video wall; anywhere it fits otherwise.
func _place_sports_counter(r: Rect2i) -> void:
	var spots: Array[Array] = [[Vector2i(r.end.x - 3, r.position.y + 4), 3]]
	for z in range(r.position.y + 3, r.end.y - 3):
		for x in range(r.position.x + 1, r.end.x - 3):
			spots.append([Vector2i(x, z), 0])
	for s: Array in spots:
		if can_place("bet_counter", s[0], s[1]):
			place_object("bet_counter", s[0], s[1], false, false)
			return


func _has_bet_counter() -> bool:
	for o in objects:
		if o.def.has("game") and o.def.game.type == "sports":
			return true
	return false


func _goal(m: Dictionary, side: int) -> void:
	m.goals[side] += 1
	if _sports_screen.has("score") and is_instance_valid(_sports_screen.score):
		var at: Vector3 = (_sports_screen.score as Node3D).global_position
		float_text(at + Vector3(0, 0.6, 0.4), tr("FLOAT_GOAL") % [m.home, m.away][side], Hud.GOLD, 64)
	# Backers of the scoring side cheer, the others groan.
	for b: Dictionary in m.bets:
		var v: Variant = b.v
		if is_instance_valid(v):
			(v as Visitor).react(b.pick == side * 2)


## Final whistle: winners are paid, everybody reacts, a card sums the match up.
func _finish_match(m: Dictionary) -> void:
	m.state = "done"
	var outcome := 0 if m.goals[0] > m.goals[1] else 1 if m.goals[0] == m.goals[1] else 2
	var paid := 0
	for b: Dictionary in m.bets:
		var v: Variant = b.v
		var won: bool = b.pick == outcome
		if won:
			var payout := roundi(int(b.stake) * float(b.odds))
			paid += payout
			money -= payout
			today.payouts += payout
			if is_instance_valid(b.counter):
				(b.counter as Placeable).profit -= payout
			if payout - int(b.stake) > int(records.win):
				records.win = payout - int(b.stake)
				records.win_item = "ITEM_BET_COUNTER"
				records.win_week = current_week()
				_hud.set_history(history, records)
			if is_instance_valid(v):
				(v as Visitor).wallet += payout
				(v as Visitor).won_total += payout
				float_text((v as Visitor).global_position + Vector3.UP * 2.3, tr("FLOAT_WIN") % Hud.money_str(payout - int(b.stake)),
					Color(1, 0.7, 0.5), 40)
		if is_instance_valid(v):
			(v as Visitor).match_over(won)
	var staked := _sum(m.staked)
	var net := staked - paid
	_hud.notify("match", Hud.GREEN if net >= 0 else Hud.RED, "item:bet_counter",
		"%s %d:%d %s" % [m.home, m.goals[0], m.goals[1], m.away],
		tr("EVT_MATCH_END") % [Hud.money_str(staked), Hud.money_str(paid)],
		tr("EVT_MATCH_NET") % (("+" if net >= 0 else "−") + Hud.money_str(absi(net))), 6.0)


## The video wall: the live score (or the next match) and the board of the day.
func _update_sports_screen() -> void:
	if not _sports_screen.has("score") or not is_instance_valid(_sports_screen.score):
		return
	var counter_rtp := 0.94
	for o in objects:
		if o.def.has("game") and o.def.game.type == "sports":
			counter_rtp = o.rtp
			break
	var score := ""
	var live := live_match()
	if not live.is_empty():
		score = "%s  %d : %d  %s   %d'" % [live.home, live.goals[0], live.goals[1], live.away, int(live.min)]
	else:
		for m in _matches:
			if m.state == "open":
				score = "%s %02d:00   %s – %s" % [tr("SPORTS_NEXT"), int(m.start), m.home, m.away]
				break
		if score == "":
			score = tr("SPORTS_TOMORROW")
	var board: Array[String] = []
	for m in _matches:
		match m.state:
			"open":
				var o := match_odds(m, counter_rtp)
				board.append("%02d:00  %s – %s\n      %.2f   %.2f   %.2f" % [int(m.start), m.home, m.away, o[0], o[1], o[2]])
			"live":
				board.append("LIVE %d'  %s %d:%d %s" % [int(m.min), m.home, m.goals[0], m.goals[1], m.away])
			"done":
				board.append("FT  %s %d:%d %s" % [m.home, m.goals[0], m.goals[1], m.away])
	var board_text := "\n".join(board)
	if (_sports_screen.score as Label3D).text != score:
		(_sports_screen.score as Label3D).text = score
	if (_sports_screen.board as Label3D).text != board_text:
		(_sports_screen.board as Label3D).text = board_text


## Lines for the betting counter's info panel: each match, its odds at this counter
## and what the casino makes or loses for each outcome of the bets taken so far.
func _match_lines(rtp: float) -> Array[String]:
	var lines: Array[String] = []
	if _matches.is_empty():
		lines.append(tr("INFO_NO_MATCHES"))
	for m in _matches:
		match m.state:
			"open":
				var o := match_odds(m, rtp)
				lines.append(tr("INFO_MATCH_OPEN") % [int(m.start), m.home, m.away, o[0], o[1], o[2]])
			"live":
				lines.append(tr("INFO_MATCH_LIVE") % [int(m.min), m.home, m.goals[0], m.goals[1], m.away])
			"done":
				lines.append(tr("INFO_MATCH_DONE") % [m.home, m.goals[0], m.goals[1], m.away])
		var staked := _sum(m.staked)
		if staked > 0 and m.state != "done":
			var results: Array[String] = []
			for i in 3:
				var r := staked - int(m.liab[i])
				results.append(("+" if r >= 0 else "−") + Hud.money_str(absi(r)))
			lines.append(tr("INFO_MATCH_RISK") % [Hud.money_str(staked), results[0], results[1], results[2]])
	return lines


## The big screen on the sportsbook's back wall: a pitch with the live score over it
## and the board of the day's matches beside it.
func _video_wall(x: float, z: float, width: float) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(x, 0, z + 0.06)
	_room_root.add_child(root)
	var glow := func(c: Color, e: float) -> StandardMaterial3D:
		var m := _flat_mat(c)
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = e
		return m
	var boxes := [
		[Vector3(width, 2.3, 0.08), Vector3(0, 1.65, 0), _flat_mat(Color(0.02, 0.02, 0.03))],
		[Vector3(width + 0.1, 0.06, 0.1), Vector3(0, 2.82, 0.01), _flat_mat(Color(0.85, 0.68, 0.3))],
		[Vector3(width + 0.1, 0.06, 0.1), Vector3(0, 0.48, 0.01), _flat_mat(Color(0.85, 0.68, 0.3))],
	]
	var pw := width * 0.55
	var px := -width * 0.5 + 0.15 + pw * 0.5
	var white: StandardMaterial3D = glow.call(Color(0.9, 0.95, 0.9), 1.2)
	boxes.append([Vector3(pw, 1.35, 0.02), Vector3(px, 1.45, 0.05), glow.call(Color(0.1, 0.45, 0.15), 0.9)])  # pitch
	boxes.append([Vector3(0.03, 1.25, 0.01), Vector3(px, 1.45, 0.065), white])  # halfway line
	for s: int in [-1, 1]:
		boxes.append([Vector3(pw - 0.1, 0.03, 0.01), Vector3(px, 1.45 + s * 0.62, 0.065), white])  # touchlines
		boxes.append([Vector3(0.03, 1.25, 0.01), Vector3(px + s * (pw * 0.5 - 0.05), 1.45, 0.065), white])  # goal lines
		boxes.append([Vector3(0.03, 0.6, 0.01), Vector3(px + s * (pw * 0.5 - 0.45), 1.45, 0.065), white])  # boxes
		boxes.append([Vector3(0.4, 0.03, 0.01), Vector3(px + s * (pw * 0.5 - 0.25), 1.45 + 0.3, 0.065), white])
		boxes.append([Vector3(0.4, 0.03, 0.01), Vector3(px + s * (pw * 0.5 - 0.25), 1.45 - 0.3, 0.065), white])
	for b: Array in boxes:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = b[0]
		mi.mesh = bm
		mi.position = b[1]
		mi.material_override = b[2]
		root.add_child(mi)
	var score := Label3D.new()
	score.font_size = 72
	score.outline_size = 12
	score.pixel_size = 0.0045
	score.modulate = Color(1.6, 1.6, 1.6)
	score.outline_modulate = Color(0, 0, 0)
	score.position = Vector3(px, 2.45, 0.07)
	root.add_child(score)
	var board := Label3D.new()
	board.font_size = 48
	board.outline_size = 8
	board.pixel_size = 0.0042
	board.modulate = Color(2.0, 1.6, 0.6)
	board.outline_modulate = Color(0, 0, 0)
	board.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var side_x := (px + pw * 0.5 + width * 0.5) * 0.5  # the middle of the part right of the pitch
	board.position = Vector3(side_x, 1.55, 0.07)
	root.add_child(board)
	var title := Label3D.new()
	title.text = "SPORTSBOOK"
	title.font_size = 64
	title.outline_size = 10
	title.pixel_size = 0.004
	title.modulate = Color(0.5, 2.4, 0.9)
	title.position = Vector3(side_x, 2.6, 0.07)
	root.add_child(title)
	_sports_screen = {"score": score, "board": board}
	return root


# --- poker tournament ----------------------------------------------------------

func tournament_running() -> bool:
	return _tournament_left > 0.0


func current_week() -> int:
	return (day - 1) / WEEK_DAYS + 1


## Why a tournament can't be announced now (a translated text), "" if it can.
func _tournament_block() -> String:
	if tournament_running():
		return tr("HUD_TOURNAMENT_RUNNING")
	if _tournament_at >= 0.0:
		return tr("HUD_TOURNAMENT_BOOKED") % TOURNAMENT_HOUR
	if _tournament_week == current_week():
		return tr("HUD_TOURNAMENT_NEXT_WEEK")
	return ""


## Announces this week's tournament: it starts at once in the evening, otherwise at TOURNAMENT_HOUR.
func book_tournament() -> void:
	if _tournament_block() != "":
		return
	_tournament_week = current_week()
	var h := hour()
	if h >= TOURNAMENT_HOUR or h < 2.0:
		_start_tournament()
	else:
		_tournament_at = TOURNAMENT_HOUR
		_hud.notify("tournament", Hud.GOLD, "item:card_table", tr("EVT_TOURNAMENT_BOOKED_TITLE"),
			tr("EVT_TOURNAMENT_BOOKED") % TOURNAMENT_HOUR)
	_refresh_info()


func _update_tournament(delta: float) -> void:
	if _tournament_at >= 0.0 and hour() >= _tournament_at:
		_tournament_at = -1.0
		_start_tournament()
	if _tournament_left > 0.0:
		_tournament_left -= delta
		if _tournament_left <= 0.0:
			_end_tournament()


## Card tables that have a dealer.
func _card_tables() -> Array[Placeable]:
	return objects.filter(func(o: Placeable) -> bool: return o.def.has("game") and o.def.game.type == "cards" and o.dealer > 0)


func _start_tournament() -> void:
	# The card tables may have been sold since it was announced.
	if _card_tables().is_empty():
		_tournament_week = 0
		_hud.notify("tournament", Hud.RED, "item:card_table", tr("EVT_TOURNAMENT_CANCELLED_TITLE"), tr("EVT_TOURNAMENT_CANCELLED"))
		return
	_tournament_left = TOURNAMENT_HOURS / 24.0 * DAY_LENGTH
	_tournament_players.clear()
	for o in _card_tables():
		_set_tournament_tag(o, true)
	_hud.notify("tournament", Hud.GOLD, "item:card_table", tr("EVT_TOURNAMENT_TITLE"),
		tr("EVT_TOURNAMENT") % Hud.money_str(TOURNAMENT_BUYIN), "", 4.5)
	_refresh_info()


## Players at a card table during the tournament pay the buy-in once.
func _tournament_entry(v: Visitor) -> void:
	if v in _tournament_players or v.kind == "inspector" or v.wallet < TOURNAMENT_BUYIN:
		return
	v.wallet -= TOURNAMENT_BUYIN
	v.spent_total += TOURNAMENT_BUYIN
	money += TOURNAMENT_BUYIN
	today.fees += TOURNAMENT_BUYIN
	_tournament_players.append(v)
	v.add_mood(8.0)


## The prize goes to one of the players; the casino keeps the rake.
func _end_tournament() -> void:
	_tournament_left = 0.0
	tournaments_held += 1
	for o in _card_tables():
		_set_tournament_tag(o, false)
	var players := _tournament_players.size()
	var pool := players * TOURNAMENT_BUYIN
	var prize := roundi(pool * (1.0 - TOURNAMENT_RAKE))
	money -= prize
	today.payouts += prize
	var present := _tournament_players.filter(func(v: Variant) -> bool: return is_instance_valid(v) and not v.leaving)
	if not present.is_empty() and prize > 0:
		var winner: Visitor = present.pick_random()
		winner.wallet += prize
		winner.won_total += prize
		float_text(winner.global_position + Vector3.UP * 2.3, tr("FLOAT_WIN") % Hud.money_str(prize), Hud.GOLD, 52)
	_tournament_players.clear()
	var rep := minf(TOURNAMENT_REP + TOURNAMENT_REP_PER_PLAYER * players, TOURNAMENT_REP_MAX)
	change_reputation(rep)
	_hud.notify("tournament_end", Hud.GREEN, "item:card_table", tr("EVT_TOURNAMENT_END_TITLE"),
		tr("EVT_TOURNAMENT_END") % [players, Hud.money_str(pool - prize), Hud.money_str(prize)],
		tr("EVT_REP_UP") % String.num(rep, 1), 5.0)
	_refresh_info()


## A sign over a card table while the tournament runs.
func _set_tournament_tag(o: Placeable, on: bool) -> void:
	var tag := o.get_node_or_null("TournamentTag") as Label3D
	if not on:
		if tag:
			tag.queue_free()
		return
	if tag:
		return
	tag = Label3D.new()
	tag.name = "TournamentTag"
	tag.text = tr("TAG_TOURNAMENT")
	tag.modulate = Hud.GOLD
	tag.font_size = 40
	tag.outline_size = 10
	tag.pixel_size = 0.008
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position = Vector3(0, 3.2, 0)
	o.add_child(tag)


## Info panel for several objects: what they are, their profit and upkeep, selling all.
func _refresh_group_info() -> void:
	var counts := {}
	var profit := 0
	var upkeep := 0
	var refund := 0
	for o in _group:
		counts[o.def.name] = counts.get(o.def.name, 0) + 1
		if o.def.has("game") and o.def.game.type not in Catalog.SERVICES:
			profit += o.profit
		upkeep += int(o.def.upkeep) + DEALER_WAGE[o.dealer]
		if o.removable:
			refund += o.def.price / 2
	var lines: Array[String] = []
	for n: String in counts:
		lines.append("%s ×%d" % [tr(n), counts[n]])
	lines.append(tr("INFO_PROFIT") % Hud.money_str(profit))
	lines.append(tr("HUD_UPKEEP") % upkeep)
	lines.append(tr("INFO_GROUP_HINT"))
	_hud.show_info(tr("INFO_GROUP") % _group.size(), "\n".join(lines), refund if refund > 0 else -1, true)
	_hud.set_info_dealer(-1)
	_hud.set_info_tournament("", false)


func _theme_name(theme: String) -> String:
	for t in Catalog.THEMES:
		if t[0] == theme:
			return t[1]
	return ""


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
