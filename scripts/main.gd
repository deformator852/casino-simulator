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
const EXPAND_STEP := Halls.EXPAND_STEP
const MAX_HALL_SIZE := Halls.MAX_SIZE
const MAX_HALLS := Halls.MAX
const NEW_HALL_WIDTH := Halls.NEW_WIDTH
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
## An unhappy guest pulls it down half as hard: a good name is slow to lose.
const REP_FOLLOW_DOWN := 0.015
## From this reputation on it moves slowly and evenly both ways, so it settles at the true
## average mood: a top name takes days of happy guests and one bad day doesn't undo it.
const REP_SLOW_FROM := 62.0
const REP_SLOW_SHARE := 0.003
const LOST_GUEST_MOOD := 10.0
## From this day's upkeep on the player is warned when the money gets below it.
const LOW_CASH_FROM := 5000
## Drinks at the bar: price for a guest, and for a high roller. The bar is there to keep
## guests happy; drinks roughly pay for it, the money is made at the games.
const DRINK_PRICE := 10
const DRINK_PRICE_RICH := 25
## Dealers at table games: daily wage by level (0 none, 1 novice, 2 pro). A pro
## deals faster (rounds take DEALER_PRO_TIME of the time) and spots cheaters.
const DEALER_WAGE := [0, 40, 150]
const DEALER_PRO_TIME := 0.87
const COLOR_SIGHT := Color(0.45, 0.75, 1.0, 0.22)
## What other guards watch, and what both this one and another do.
const COLOR_SIGHT_OTHER := Color(0.75, 0.55, 1.0, 0.16)
const COLOR_SIGHT_BOTH := Color(0.9, 0.45, 1.0, 0.34)
## Sportsbook: a hall of its own (hall_kinds "sports") with a video wall, where guests
## bet on the day's matches at the betting counter and watch them from fan sofas. The
## odds pay the counter's payout rate of the fair ones, so the casino's margin is
## priced in, but each result depends on the match: a favourite winning can cost it.
const SPORTS_LICENSE := 2
const SPORTS_HALL_EXTRA := Halls.SPORTS_EXTRA
const SPORTS_PULL := 5.0  # how much more guests want the betting counter than a game
const SPORTS_LIVE_ATTRACT := 4  # more guests come while a match is on
const SPORTS_STYLE := {"wall": Color(0.04, 0.09, 0.16), "floor": Color(0.8, 1.05, 0.9),
	"lights": [Color(0.4, 1.0, 0.6), Color(0.9, 0.95, 1.0), Color(0.4, 0.8, 1.0), Color(0.9, 0.95, 1.0), Color(0.4, 1.0, 0.6), Color(1.0, 0.9, 0.6)]}
const STAFF_UNDER := -2  # _hall_under_mouse(): a staff room or its plot (see _staff_under)
const LOT_UNDER := -3  # _hall_under_mouse(): a lot across the road (see _lot_under)
const RIVAL_UNDER := -4  # _hall_under_mouse(): the rival's casino
## Hall themes: price to redecorate and tagged items needed for the bonus.
const THEME_PRICE := Halls.THEME_PRICE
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
var _clean_days := 0  # days in a row the inspector fined nothing (a goal of the last license)
var tournament := Tournament.new()
var security := Security.new()
var challenges := Challenges.new()  # this week's tasks
var empire := Empire.new()  # the player's casinos: this one and those left to run alone
var specials := Specials.new()  # the jackpot's pool, the evening show
var _special_timer := 1.0  # counts down to the next second of the special items
var _jackpot_hit := false  # this round won the progressive jackpot: it has its own card
var marketing := ""  # the running ad campaign (Marketing.CAMPAIGNS key), paid a day at a time
var play_time := 0.0  # real seconds this save has been played, shown on its slot
var _play_tick := 0  # Time.get_ticks_msec() of the last frame counted
var guest_flow := GuestFlow.new()  # how often and which guests come  # the odds of catching cheaters, when to ask about winners  # the weekly poker tournament (see the tournament section)
## One entry per finished week: {week, net, reputation, guests}.
var history: Array[Dictionary] = []
## Personal records: best week, biggest single win of a guest, most guests in a week,
## highest reputation at a week's end.
var records := {"best_week": 0, "best_week_n": 0, "win": 0, "win_item": "", "win_week": 0,
	"guests": 0, "guests_week": 0, "reputation": 0.0, "title_week": 0, "resort_week": 0}
## Street door columns, in the first hall; they move with it when halls shift.
var door_x: Array[int] = [W / 2 - 1, W / 2]
var reputation := 50.0
var _low_cash_day := 0  # the day the player was last warned about the money
var _fame_told := false  # and once what a famous name brings
var _rep_cap_told := false  # the player was told once what the ceiling is
var day := 1
var day_time := 0.0
var today := _empty_stats()
## Event of each day of the current week ("" for an ordinary day), see DayEvents.
var week_events: Array[String] = DayEvents.plan_week(1)
## Days of this week (0-based) when the inspector comes, see _plan_inspections().
var inspection_days: Array[int] = []
## Sums of `today` over the current week; shown in the week report.
var week := _empty_stats()

var objects: Array[Placeable] = []
## The halls as data: rectangles from left to right (neighbours share a partition
## with a doorway), themes, kinds and expansions bought; see Halls.
var hall_data := Halls.new()
## Shortcuts to hall_data's arrays (the same arrays: changing one changes hall_data).
var halls: Array[Rect2i]:
	get:
		return hall_data.rects
var hall_themes: Array[String]:  # theme id per hall (see Catalog.THEMES)
	get:
		return hall_data.themes
var hall_kinds: Array[String]:  # per hall: "" (the casino) or "sports"
	get:
		return hall_data.kinds
var expansions: int:
	get:
		return hall_data.expansions
var staff_rooms: Array[String] = StaffRooms.START.duplicate()  # built staff rooms (StaffRooms.ROOMS keys)
var sportsbook := Sportsbook.new()  # today's matches and bets (see _setup_sportsbook)
var _sports_screen := {}  # the video wall's labels: score, board
var _staff_selected := ""  # the staff room whose panel is open
var _staff_under := ""  # the staff room _hall_under_mouse() last found
var resort := Resort.new()  # the lots across the road
var rival := Rival.new()  # the casino across the road, from license Rival.BUILD_LICENSE
var _rival_lead := 0.0  # your power minus the rival's, as of the last UI tick
var _lot_selected := ""  # the lot whose panel is open
var _lot_under := ""  # the lot _hall_under_mouse() last found
var _vault_loot: Node3D  # the piles of cash and gold in the vault
var _vault_piles := -1
var visitors: Array[Visitor] = []

var _astar := AStarGrid2D.new()
## The building grid and its rules (see FloorPlan); the four below are views of it.
var plan := FloorPlan.new()
var _occupied: Dictionary:  # Vector2i -> Placeable
	get:
		return plan.occupied
var _reserved: Dictionary:  # Vector2i -> int, seat access cells that must stay walkable
	get:
		return plan.reserved
var _floor: Dictionary:  # Vector2i -> hall index
	get:
		return plan.floor
var _keep_clear: Dictionary:  # floor nothing may stand on: doorways, the entrance, staff doors
	get:
		return plan.keep_clear
var _cam: CameraRig
var _hud: Hud
var audio: GameAudio
var _walls: Array[Dictionary] = []
var _grid_overlay: Node3D
var _grid_mat: ShaderMaterial
var _room_root: Node3D  # floor, walls, lights: rebuilt when the halls change
var _entrance: Node3D  # street and ropes in front of the door
var _sign: CasinoSign  # over the door, shows the rating
var _carpet: MeshInstance3D  # at the door from Rating.CARPET_STARS on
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
## Guests' bodies and looks; time guests are updated by; what the camera sees (a guest
## this close to it counts as in view, so nobody pops up on screen); who is seen to next.
var bodies := GuestBodies.new()
var guest_clock := 0.0
const VIEW_MARGIN := 2.5
const GROUP_UPGRADE_EFFECTS := 12  # games of a group that celebrate an upgrade in view
const CULL_MARGIN := 7.0  # the shadows of objects just out of view still fall into it
var _env: Environment
var _sun: DirectionalLight3D
var _view_lights: Array = []  # halls' and the street's lights (see _build_halls())
const FAR_STEPS := 10
var _view_rect := Rect2(-10000, -10000, 20000, 20000)
var _view_i := 0
var _quads: Array[MeshInstance3D] = []
var _quads_shown := []  # what they show now, so an unchanged picture costs nothing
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
var _speed_before_modal := 1.0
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
	_setup_sportsbook()
	_city = City.new()
	add_child(_city)
	_setup_entrance()
	_astar.cell_size = Vector2.ONE
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_build_halls()

	_cam = CameraRig.new()
	add_child(_cam)
	_cam.setup(Vector3(W * 0.5, 0, H * 0.5 + 1), Rect2(0, 0, W, H), maxf(W, H) * 0.9 + 4.0)
	_cam.high_from_z = H + Resort.LOT_ROW - 10.5

	_hud = Hud.new()
	add_child(_hud)
	audio = GameAudio.new()
	_hud.radio_next.connect(audio.next_station)
	audio.track_started.connect(func(station: String, title: String) -> void:
		_hud.set_radio(GameAudio.STATIONS[station].name, title, GameAudio.STATIONS[station].color))
	add_child(audio)
	_hud.volume_changed.connect(GameAudio.set_volume)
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
	_hud.modal_toggled.connect(_on_modal_toggled)
	_hud.next_day_requested.connect(_start_next_day)
	_hud.hall_theme_chosen.connect(func(theme: String) -> void: apply_upgrade("theme:%d:%s" % [_selected_hall, theme]))
	_hud.hall_expand_pressed.connect(func() -> void: _start_expand_mode("expand"))
	_hud.hall_new_pressed.connect(func() -> void:
		if _lot_selected != "":
			buy_lot(_lot_selected)
		elif _staff_selected != "":
			buy_staff_room(_staff_selected)
		else:
			apply_upgrade("new_hall"))
	_hud.hall_panel_closed.connect(func() -> void: _select_hall(-1))
	_hud.hall_sports_pressed.connect(func() -> void: apply_upgrade("new_sports"))
	_hud.rtp_change_requested.connect(func(delta: float) -> void: change_rtp(_selected, delta))
	_hud.rtp_watch_reset.connect(_reset_rtp)
	_hud.rtp_watch_focus.connect(_focus_game)
	_hud.tournament_requested.connect(book_tournament)
	_hud.decision_made.connect(_on_counter_decision)
	_hud.casino_switch_requested.connect(switch_casino)
	_hud.casino_open_requested.connect(open_casino)
	_hud.dealer_requested.connect(func(level: int) -> void: hire_dealer(_selected, level))
	_hud.upgrade_requested.connect(func() -> void:
		if _group.is_empty():
			upgrade_object(_selected)
		else:
			upgrade_group())
	_hud.graphics_chosen.connect(_set_graphics)
	_hud.ad_chosen.connect(func(id: String) -> void: marketing = id)
	_hud.rival_action.connect(rival_act)
	_hud.rival_buy_requested.connect(buy_rival)
	challenges.completed.connect(_on_task_done)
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
	if saved.get("new_casino", false):
		_start_new_casino(saved)
	elif saved.is_empty():
		_place_starter()
		_hud.notify("welcome", Hud.GOLD, "hall", tr("EVT_WELCOME_TITLE"), tr("EVT_WELCOME"), tr("MSG_HELP_WHERE"), 6.0)
		_plan_inspections(1)
		_plan_tasks({})
		# The slot holds this game from the start.
		save_game(false)
	else:
		_load_game(saved)
		_hud.notify("loaded", Hud.GOLD, "day:%d" % ((day - 1) % WEEK_DAYS + 1), tr("EVT_LOADED_TITLE"), _date_text())
	_announce_day()


# --- world setup -------------------------------------------------------------

func _setup_environment() -> void:
	var env := Environment.new()
	_env = env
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
	# One pass over everything in view, instead of one per distance band.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	_sun = sun
	Graphics.apply(Graphics.current(), get_viewport(), _env, _sun)


## The player picked a graphics preset on the settings page.
func _set_graphics(level: int) -> void:
	Settings.set_value("graphics", level)
	Graphics.apply(level, get_viewport(), _env, _sun)



## Velvet ropes in front of the door; they move with the door (see _shift_side()).
func _setup_entrance() -> void:
	_entrance = Node3D.new()
	add_child(_entrance)
	for x in [door_x[0] - 0.4, door_x[-1] + 1.4]:
		for dz in [0.6, 1.55, 2.5]:
			_spawn_asset("Fence_07", Vector3(x, 0, H + dz), 0.0, _entrance)
		for dz in [1.08, 2.03]:
			_spawn_asset("Fence_08", Vector3(x, 0, H + dz), PI * 0.5, _entrance)
	var middle := (door_x[0] + door_x[-1] + 1) * 0.5
	_sign = CasinoSign.new()
	_sign.position = Vector3(middle, 0, H + 0.45)
	_entrance.add_child(_sign)
	_carpet = Props.red_carpet(_entrance, door_x[0] - 0.3, door_x[-1] + 1.3, H, H + 2.7)
	_show_star_marks()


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
	plan.clear_floor()
	for i in halls.size():
		var r := halls[i]
		for x in range(r.position.x, r.end.x):
			for z in range(r.position.y, r.end.y):
				_floor[Vector2i(x, z)] = i
	for i in range(1, halls.size()):
		var x := halls[i].position.x
		for z in HALL_DOOR_ROWS:
			for c: Vector2i in [Vector2i(x - 1, z), Vector2i(x, z)]:
				_keep_clear[c] = true
				plan.doorways[c] = true
	# The way in from the street.
	for x in door_x:
		_keep_clear[Vector2i(x, H - 1)] = true
		_keep_clear[Vector2i(x, H - 2)] = true
	# The spot in front of every staff room's door stays free, even before the room is
	# built, so buying it is never blocked by something standing there.
	for type: String in StaffRooms.ROOMS:
		_keep_clear[_staff_door_cell(type)] = true
	for c in _grid_overlay.get_children():
		c.free()
	for i in halls.size():
		_build_hall_floor(halls[i], _hall_style(i))
	_build_walls()
	_build_grid()
	_build_plot()
	_build_staff_rooms()
	_rebuild_city()


## The city around the casino, and which lights the camera turns on and off.
func _rebuild_city() -> void:
	_city.rebuild(_floor_bounds().merge(staff_area()), _plot_rect() if halls.size() < MAX_HALLS else _floor_bounds(), H,
		_door_middle(), _city_lots())
	_view_lights = _room_root.find_children("*", "OmniLight3D", true, false)
	_view_lights.append_array(_city.find_children("*", "OmniLight3D", true, false))
	_view_rect = Rect2(-10000, -10000, 20000, 20000)  # looked at again next frame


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
				var mid := (run.x + run.y) * 0.5
				var width := minf(7.0, length - 1.5)
				var screen := Props.video_wall(_room_root, mid, line, width)
				for x in range(floori(mid - width * 0.5), ceili(mid + width * 0.5)):
					plan.wall_taken[Vector2i(x, line - 1)] = true
				_sports_screen = screen
				wall.extras.append(screen.root)
			else:
				var n := maxi(1, length / 6)
				for i in n:
					var x := run.x + length * (i + 0.5) / n
					wall.extras.append(_spawn_asset("Neon_Sign_01", Vector3(x, 1.7, line + 0.05), 0.0, _room_root))
			wall.extras.append(Props.cctv_camera(_room_root, Vector3(run.x + 0.4, 2.6, line + 0.15), 0.6))
			wall.extras.append(Props.cctv_camera(_room_root, Vector3(run.y - 0.4, 2.6, line + 0.15), -0.6))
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
		if not FloorPlan._walkable(_occupied[c]):
			_astar.set_point_solid(c, true)
	for s in staff_rooms:
		_astar.set_point_solid(_staff_door_cell(s), true)


## Area the camera may look at: the halls, the staff room and the plot for the next hall.
func _camera_bounds() -> Rect2i:
	var b := _floor_bounds().merge(staff_area())
	if _shown_lots().size() > 0:
		# As far as the lots' near edge: a camera over them would stand inside the buildings.
		var lots := Resort.area(_door_middle(), H)
		lots.size.y = 1
		b = b.merge(lots)
	if rival.stage != Rival.Stage.NONE:
		var r := Rival.rect(_door_middle(), H)
		r.size.y = 1
		b = b.merge(r)
	return b.merge(_plot_rect()) if halls.size() < MAX_HALLS else b


func _floor_bounds() -> Rect2i:
	return hall_data.bounds()


func floor_area() -> int:
	return _floor.size()


## Rent grows with the floor area.
func rent() -> int:
	return roundi(RENT * float(floor_area()) / (W * H))


## Hall upgrades: see Halls.
func upgrade_price(id: String) -> int:
	return hall_data.price(id)


## Whether an upgrade is possible: the halls' own rules, then the license's.
func upgrade_allowed(id: String) -> bool:
	if not hall_data.fits(id, License.HALLS[license_level - 1]):
		return false
	if id == "new_sports":
		return license_level >= SPORTS_LICENSE
	if id.begins_with("theme:"):
		return License.theme_level(id.get_slice(":", 2)) <= license_level
	return true


## Buys and applies an upgrade; false if it isn't possible or affordable.
func apply_upgrade(id: String) -> bool:
	if not upgrade_allowed(id):
		return false
	var price := upgrade_price(id)
	if money < price:
		_notify_no_money("coin", price)
		return false
	var change := hall_data.change(id)
	var added := hall_data.added(id)
	# A hall in the middle pushes its neighbours aside, with everything in them.
	var moved := hall_data.apply(id)
	if not moved.is_empty():
		_shift_side(moved.boundary, moved.dx)
	while _theme_active.size() < halls.size():
		_theme_active.append(false)
	money -= price
	audio.play("buy")
	_build_halls()
	_resettle_misplaced()
	for v in _walkers():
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


## Moves what is in the halls on one side of column `boundary` by `dx` cells (left
## of it for dx < 0, from it on for dx > 0) after Halls moved the halls themselves:
## objects, guests, and the street door with the first hall. The caller rebuilds
## the halls afterwards.
func _shift_side(boundary: int, dx: int) -> void:
	var moves := func(x: int) -> bool: return x < boundary if dx < 0 else x >= boundary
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
	for v in _walkers():
		if moves.call(world_to_cell(v.position).x):
			v.shift(dx, moves)


## Everybody walking the floor: guests, the inspector and guards out of their posts.
func _walkers() -> Array[Visitor]:
	var out: Array[Visitor] = visitors.duplicate()
	if _inspector and is_instance_valid(_inspector):
		out.append(_inspector)
	for g: Variant in _guards:
		if is_instance_valid(g):
			out.append(g)
	return out


# --- hall selection and expansion mode ------------------------------------------

func _select_hall(i: int) -> void:
	_staff_selected = ""
	_lot_selected = ""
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
	if _lot_selected != "":
		_hud.show_hall_panel(_lot_panel_data(_lot_selected))
	elif _staff_selected != "":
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
	for id in Halls.expansions_of(i):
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
	for id in Halls.expansions_of(i):
		can_expand = can_expand or upgrade_allowed(id)
	return {
		"title": tr("HALL_N") % (i + 1), "size": halls[i].size, "max_size": MAX_HALL_SIZE, "theme": hall_themes[i],
		"theme_name": tr(_theme_name(hall_themes[i])), "items": theme_items(i), "need": THEME_MIN_ITEMS,
		"active": hall_bonus(i) != "", "themes": themes,
		"expand_price": upgrade_price("back:%d" % i), "can_expand": can_expand,
	}


## The plot where the next hall can be built, right of the last hall.
func _plot_rect() -> Rect2i:
	return hall_data.plot()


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
	_plot = Props.dashed_plot(_room_root, _plot_rect(), text)


# --- staff rooms -----------------------------------------------------------------

func staff_rect(type: String) -> Rect2i:
	return StaffRooms.rect(type, halls[0])


func staff_area() -> Rect2i:
	return StaffRooms.area(halls[0])


func has_staff(type: String) -> bool:
	return type in staff_rooms


func _staff_at(c: Vector2i) -> String:
	return StaffRooms.at(c, halls[0])


func _staff_door_cell(type: String) -> Vector2i:
	return StaffRooms.door_cell(type, halls[0])


func _staff_door_rows() -> Array[int]:
	var rows: Array[int] = []
	for s in staff_rooms:
		rows.append(StaffRooms.ROOMS[s].door_row)
	return rows


## Each staff room with its walls, floor and furniture, or the plot to build it on.
func _build_staff_rooms() -> void:
	_vault_loot = null
	_vault_piles = -1
	for type: String in StaffRooms.ROOMS:
		var r := staff_rect(type)
		var room: Dictionary = StaffRooms.ROOMS[type]
		if not has_staff(type):
			Props.dashed_plot(_room_root, r, "%s\n%s" % [tr(room.name), Hud.money_str(room.price)])
			continue
		var floor_mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(r.size)
		floor_mi.mesh = pm
		floor_mi.material_override = Props.flat_mat(Color(0.34, 0.35, 0.39))
		floor_mi.position = Vector3(r.position.x + r.size.x * 0.5, 0.005, r.position.y + r.size.y * 0.5)
		_room_root.add_child(floor_mi)
		# Outer walls; the hall's own left wall closes the room. A room in front of a
		# built one shares that room's front wall.
		var t := 0.3
		var mat := Props.flat_mat(Color(0.17, 0.19, 0.24))
		var mid_x := (r.position.x - t + r.end.x) * 0.5
		var len_x := r.size.x + t
		var behind := StaffRooms.in_slot(int(room.slot) - 1)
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
				_room_root.add_child(desk)
				desk.build("security_desk")
				desk.set_placement(Vector2i(r.position.x + 1, r.position.y), 0)
				_spawn_asset("Couch_05", Vector3(r.position.x + 0.8, 0, r.position.y + 4.2), PI * 0.5, _room_root)
			"vault":
				_vault_loot = Props.vault(_room_root, r)
				_update_vault_loot()
		var door_row: int = room.door_row
		Props.staff_door(_room_root, r.end.x, door_row, door_row + 1)
		var light := OmniLight3D.new()
		light.position = Vector3(r.position.x + r.size.x * 0.5, 2.6, r.position.y + r.size.y * 0.5)
		light.light_color = Color(1.0, 0.85, 0.6) if type == "vault" else Color(0.8, 0.9, 1.0)
		light.light_energy = 1.4
		light.omni_range = 6.5
		_room_root.add_child(light)


## Shows a pile of cash or gold in the vault per doubling of the money.
func _update_vault_loot() -> void:
	if _vault_loot == null or not is_instance_valid(_vault_loot):
		return
	var piles := StaffRooms.vault_piles(money)
	if piles != _vault_piles:
		_vault_piles = piles
		Props.vault_loot(_vault_loot, piles)


## Puts a picked object on the nearest spot where it may stand, turned any way; false
## when there is none.
func _restore_nearby(m: Dictionary) -> bool:
	var cells: Array = _floor.keys()
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a - m.anchor).length_squared() < (b - m.anchor).length_squared())
	for c: Vector2i in cells:
		for k in 4:
			var rot: int = (m.rot + k) % 4
			if can_place(m.id, c, rot):
				_restore(m, c, rot)
				return true
	return false


## Whether the halls changed so that `o` can't stand where it is: its wall went away
## with an expansion, or a new doorway opened on it.
func _misplaced(o: Placeable) -> bool:
	if o.def.get("wall", false) and not plan.against_wall(o.cells, o.rot):
		return true
	for c: Vector2i in o.cells:
		if not plan.buildable(c):
			return true
	return o.seats.any(func(st: Dictionary) -> bool: return not plan.can_stand(st.access))


## After the halls changed: what is left misplaced goes to a place of its own. A wall
## item first follows its wall, without a word; anything else moves to the nearest
## free spot and the player is told, or it is sold back at full price if there is none.
func _resettle_misplaced() -> void:
	for o: Placeable in objects.filter(_misplaced):
		var m := _picked(o)
		var wall: bool = o.def.get("wall", false)
		_detach(o)
		if wall and _follow_wall(m):
			continue
		var item: String = tr(Catalog.ITEMS[m.id].name)
		if _restore_nearby(m):
			_hud.notify("resettled", Hud.GOLD, "item:" + m.id, tr("EVT_RESETTLED_TITLE"), tr("EVT_RESETTLED") % item, "", 6.0)
		else:
			var price: int = Catalog.ITEMS[m.id].price
			money += price
			_hud.notify("resettled", Hud.GOLD, "item:" + m.id, tr("EVT_RESETTLED_TITLE"), tr("EVT_RESETTLED_REFUNDED") % [item, Hud.money_str(price)], "", 6.0)


## Puts a picked wall item back further along where it faces away from: an expansion
## moves the wall by Halls.EXPAND_STEP and leaves that strip empty.
func _follow_wall(m: Dictionary) -> bool:
	var b := Basis(Vector3.UP, m.rot * PI * 0.5) * Vector3(0, 0, -1)
	var behind := Vector2i(roundi(b.x), roundi(b.z))
	for n in range(1, Halls.EXPAND_STEP + 1):
		if can_place(m.id, m.anchor + behind * n, m.rot):
			_restore(m, m.anchor + behind * n, m.rot)
			return true
	return false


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
		var placed := _restore_nearby(m)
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


func _select_lot(lot: String) -> void:
	_select_hall(-1)
	_lot_selected = lot
	_refresh_hall_panel()


func _staff_panel_data(type: String) -> Dictionary:
	var room: Dictionary = StaffRooms.ROOMS[type]
	var built := has_staff(type)
	var line: String = (tr("STAFF_BUILT") if built else tr("STAFF_UPKEEP")) % room.upkeep
	if built and room.upkeep == 0:
		line = tr("STAFF_BUILT_FREE")
	return {"plot": true, "title": tr(room.name), "size": StaffRooms.SIZE, "max_size": StaffRooms.SIZE,
		"status": tr(room.desc) + "\n" + line,
		"buy": tr("STAFF_BUY"), "price": room.price, "locked": 0, "can_buy": not built}


func buy_staff_room(type: String) -> bool:
	var room: Dictionary = StaffRooms.ROOMS[type]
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
	var lot := _lot_on_ray(from, dir)
	if lot.lot != "" and lot.dist < best_dist:
		best_dist = lot.dist
		best = LOT_UNDER
		_lot_under = lot.lot
	if rival.stage != Rival.Stage.NONE:
		var r := Rival.rect(_door_middle(), H)
		var box := AABB(Vector3(r.position.x, 0, r.position.y), Vector3(r.size.x, Rival.HEIGHT, r.size.y))
		var hit: Variant = box.intersects_ray(from, dir)
		if hit != null and from.distance_to(hit) < best_dist:
			best_dist = from.distance_to(hit)
			best = RIVAL_UNDER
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
		_hall_highlight.material_override = Props.flat_mat(Color(1.0, 0.8, 0.3, 0.16), true)
		add_child(_hall_highlight)
	_hall_highlight.visible = _selected_hall >= 0 or _staff_selected != "" or _lot_selected != ""
	if _hall_highlight.visible:
		var r := _lot_rect(_lot_selected) if _lot_selected != "" else staff_rect(_staff_selected) if _staff_selected != "" else halls[_selected_hall] if _selected_hall < halls.size() else _plot_rect()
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
	_drop_selection()
	_expand_mode = mode
	_grid_overlay.visible = true
	_hud.set_mode(mode, "")


## The upgrades the expansion mode offers right now.
func _expand_candidates() -> Array[String]:
	return Halls.expansions_of(_selected_hall)


## Cells to tint for the expansion mode: every offered strip faintly, the one
## under the cursor green (or red when it can't be bought), plus a price sign.
func _expand_cursor(c: Variant, shown: Array) -> void:
	_expand_hover = ""
	var hover_rect := Rect2i()
	# A strip may lie over a neighbouring hall: that hall moves aside when it is bought.
	for id in _expand_candidates():
		var area := hall_data.added(id)
		if c != null and area.has_point(c) and _floor.get(c, -1) != _selected_hall:
			_expand_hover = id
			hover_rect = area
	for id in _expand_candidates():
		if id == _expand_hover:
			continue
		var area := hall_data.added(id)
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
		elif not hall_data.push(_expand_hover).is_empty():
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


## Bets at `obj` are this many times the guest's own: a VIP hall doubles them, upgrades raise them.
func bet_multiplier(obj: Placeable) -> float:
	if obj == null:
		return 1.0
	return (2.0 if hall_bonus_of(obj) == "vip" else 1.0) * Upgrades.bet(obj.level)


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

	for c in [COLOR_OK, COLOR_BAD, COLOR_ACCESS, COLOR_SELECT, COLOR_SIGHT, COLOR_SIGHT_OTHER, COLOR_SIGHT_BOTH]:
		_quad_mats[c] = Props.flat_mat(c, true)
		var xray := Props.flat_mat(c, true)
		xray.no_depth_test = true
		_quad_mats_xray[c] = xray
	_ghost_mat_ok = Props.flat_mat(Color(0.4, 1.0, 0.5, 0.5), true)
	_ghost_mat_bad = Props.flat_mat(Color(1.0, 0.3, 0.3, 0.5), true)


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
	if not _astar.is_in_boundsv(to_cell) or _astar.is_point_solid(to_cell):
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

## Whether item `item_id` can stand at anchor `a` turned by `r` (see placement_problem).
func can_place(item_id: String, a: Vector2i, r: int) -> bool:
	return placement_problem(item_id, a, r) == ""


## Why an item can't stand there (a FloorPlan reason, or "path" when a seat would be
## cut off from the door), or "" if it can.
func placement_problem(item_id: String, a: Vector2i, r: int) -> String:
	var d: Dictionary = Catalog.ITEMS[item_id]
	var fp := Placeable.footprint(d, a, r)
	var problem := plan.check(d, fp, r, hall_kinds)
	if problem != "":
		return problem
	# Every seat (existing and new) must stay reachable from the door.
	if d.get("walkable", false):
		return ""
	for c: Vector2i in fp.cells:
		_astar.set_point_solid(c, true)
	var targets: Array[Vector2i] = fp.access.duplicate()
	targets.append(Vector2i(door_x[0], H + 1))
	for o in objects:
		for s in o.seats:
			targets.append(s.access)
	var reachable := _reachable_cells()
	for t in targets:
		if not reachable.has(t):
			problem = "path"
			break
	for c: Vector2i in fp.cells:
		_astar.set_point_solid(c, false)
	return problem


## Whoever `obj` was just placed on, or whom it walled in, moves to the nearest free
## cell that still leads to the door. People at a game are safe: its seats are reserved.
func _move_people_off(cells: Array) -> void:
	var walkers := _walkers()
	if walkers.is_empty():
		return
	var reachable := _reachable_cells()
	# Only what people can't pass changes where they are going.
	var solid := cells.filter(func(c: Vector2i) -> bool: return _astar.is_point_solid(c))
	for v in walkers:
		if not v.can_be_pushed():
			continue
		var c := v.standing_cell()
		if not plan.floor.has(c):
			continue
		if not reachable.has(c):
			v.push_to(cell_center(nearest_free_cell(c, reachable)))
		v.avoid_cells(solid)


## Every cell that can be walked to from inside the door. Pathfinding only cuts a corner
## between two free cells, so this is the same set it can reach; one pass over the floor
## answers for all cells at once, which a path per cell would not.
func _reachable_cells() -> Dictionary:
	var seen := {}
	var start := _door_inside()
	if _astar.is_point_solid(start):
		return seen
	seen[start] = true
	var queue: Array[Vector2i] = [start]
	var i := 0
	while i < queue.size():
		var c := queue[i]
		i += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + d
			if not seen.has(n) and _astar.is_in_boundsv(n) and not _astar.is_point_solid(n):
				seen[n] = true
				queue.append(n)
	return seen


## The free cell closest to `c` from which the door can be reached (`reachable`:
## _reachable_cells(), if the caller has it already).
func nearest_free_cell(c: Vector2i, reachable := {}) -> Vector2i:
	var cells := reachable if not reachable.is_empty() else _reachable_cells()
	var best := _door_inside()
	var best_dist := INF
	for f: Vector2i in plan.floor:
		var d := Vector2(f - c).length_squared()
		if d < best_dist and cells.has(f):
			best = f
			best_dist = d
	return best


## What follows anything being placed; once for a whole group.
func _settle_after_placing(cells: Array) -> void:
	_move_people_off(cells)
	for v in _walkers():
		v.repath()
	_check_themes()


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
		audio.play("buy")
	_settle_after_placing(obj.cells)
	return obj


func sell_object(obj: Placeable) -> void:
	if not obj.removable:
		_hud.notify("cant_sell", Hud.RED, "item:" + obj.id, tr("EVT_CANT_SELL_TITLE"), tr(obj.def.name), "", 2.5)
		return
	var refund := sell_price(obj)
	money += refund
	audio.play("buy")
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
	plan.occupy(obj, obj.cells, obj.seats.map(func(st: Dictionary) -> Vector2i: return st.access))
	if update_grid and not obj.def.get("walkable", false):
		for c in obj.cells:
			_astar.set_point_solid(c, true)


func _vacate(obj: Placeable, update_grid := true) -> void:
	plan.vacate(obj.cells, obj.seats.map(func(st: Dictionary) -> Vector2i: return st.access))
	if update_grid:
		for c in obj.cells:
			_astar.set_point_solid(c, false)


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


## The cell an object of rotated size `rs` starts on, with its center nearest `center`.
static func _anchor_at(center: Vector3, rs: Vector2i) -> Vector2i:
	return Vector2i(roundi(center.x - rs.x * 0.5), roundi(center.z - rs.y * 0.5))


## A wall item over a wall turns its back to it by itself; true when it had to turn
## (it then follows the cursor itself: the grab offset no longer means anything).
func _turn_ghost_to_wall(d: Dictionary, center: Vector3) -> bool:
	for k in 4:
		var r := (_build_rot + k) % 4
		var cells: Array = Placeable.footprint(d, _anchor_at(center, Placeable.rotated_size(d, r)), r).cells
		if not cells.all(func(c: Vector2i) -> bool: return _floor.has(c)) or not plan.against_wall(cells, r):
			continue
		if k > 0:
			_build_rot = r
			_grab_offset = null
		return k > 0
	return false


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
	_moving = _picked(obj)
	_detach(obj)
	# Try the centered spot first, then the neighbouring ones.
	var a := a0
	var ok := false
	for off in [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1),
			Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		if can_place(_moving.id, a0 + off, r):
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
	obj.set_level(m.level)
	return obj


## What an object is apart from its node: id, place and what it has earned. The
## same record moves it (_restore()) and, through _save_record(), saves it.
func _picked(obj: Placeable) -> Dictionary:
	return {"id": obj.id, "anchor": obj.anchor, "rot": obj.rot, "removable": obj.removable,
		"profit": obj.profit, "rounds": obj.rounds, "rtp": obj.rtp, "dealer": obj.dealer, "level": obj.level}


## A picked record as the save stores it (JSON: no Vector2i).
static func _save_record(m: Dictionary) -> Dictionary:
	return {"id": m.id, "x": m.anchor.x, "y": m.anchor.y, "rot": m.rot, "removable": m.removable,
		"rtp": m.rtp, "profit": m.profit, "rounds": m.rounds, "dealer": m.dealer, "level": m.level}


## The catalog's payout rates are of this version (saved as "pay_rates").
const PAY_RATES := 2


## A game from a save before the rates were lowered: still at the old rate, it moves
## to the new one; a rate the player set himself stays.
static func new_pay_rate(id: String, rtp: float) -> float:
	if absf(rtp - float(Catalog.RTP_BEFORE.get(id, -1.0))) < 0.001:
		return Catalog.ITEMS[id].game.rtp
	return rtp


## Back from the save; keys missing in older saves get their defaults.
static func _from_record(o: Dictionary) -> Dictionary:
	var rtp: float = Catalog.ITEMS[o.id].get("game", {}).get("rtp", 1.0)
	return {"id": String(o.id), "anchor": Vector2i(int(o.x), int(o.y)), "rot": int(o.rot),
		"removable": bool(o.get("removable", true)), "profit": int(o.get("profit", 0)), "rounds": int(o.get("rounds", 0)),
		"rtp": float(o.get("rtp", rtp)), "dealer": int(o.get("dealer", 1)),
		"level": clampi(int(o.get("level", 0)), 0, Upgrades.MAX)}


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
	_group_layout = []
	_group.clear()
	_selected = null
	for o: Placeable in objs:
		_group_moving.append({"m": _picked(o), "off": Vector2(o.position.x, o.position.z) - pivot, "rot": o.rot, "ghost": o, "ok": true})
		_lift(o)
	_check_themes()
	_hud.hide_info()
	_hud.set_mode("group", "", _group_moving.size())


## Takes `obj` off the floor to be carried. It stays the same object, only tinted, so
## nothing is built or freed however big the group is (see _land()).
func _lift(obj: Placeable) -> void:
	obj.removed = true
	_group.erase(obj)
	obj.kick_all()
	_vacate(obj)
	objects.erase(obj)
	_signs_dirty = true
	# A guard out walking somebody to the door doesn't come back to a post on the move.
	for g: Variant in _guards:
		if is_instance_valid(g):
			(g as Visitor).forget_post(obj)
	obj.set_npc_visible(true)
	obj.set_carry_tint(_ghost_mat_ok)


## Puts a carried object down at `a`, as it was. People around it: _settle_after_placing().
func _land(obj: Placeable, a: Vector2i, r: int) -> void:
	obj.end_carry_tint()
	obj.removed = false
	obj.set_placement(a, r)
	obj.update_bounds()
	objects.append(obj)
	_occupy(obj)
	_signs_dirty = true


func _update_group_ghosts(cursor: Vector2, shown: Array) -> void:
	var members: Array = _group_moving.map(func(e: Dictionary) -> Dictionary: return {"id": e.m.id, "off": e.off, "rot": e.rot})
	var layout := FloorPlan.arrange(members, cursor, _group_grab, _group_rot)
	# Checked only when it lands on other cells: nothing else changes while it is carried.
	if layout != _group_layout:
		_check_group_layout(layout)
	for e in _group_moving:
		for fc in (e.ghost as Placeable).cells:
			shown.append([fc, COLOR_OK if e.ok else COLOR_BAD])


## Puts the ghosts where `layout` says and finds out if they fit. Each is checked with
## the ones before it standing (as they will when dropped), so one can't block another's
## cells or seats; they are taken off again afterwards.
func _check_group_layout(layout: Array) -> void:
	_group_layout = layout
	_group_valid = true
	var standing: Array[Placeable] = []
	var seats_to_reach: Array[Vector2i] = [Vector2i(door_x[0], H + 1)]
	for i in _group_moving.size():
		var e := _group_moving[i]
		var a: Vector2i = layout[i][0]
		var r: int = layout[i][1]
		var ghost: Placeable = e.ghost
		ghost.visible = true
		ghost.set_placement(a, r)
		var d: Dictionary = Catalog.ITEMS[e.m.id]
		var fp := Placeable.footprint(d, a, r)
		e.ok = plan.check(d, fp, r, hall_kinds) == ""
		if e.ok:
			_occupy(ghost)
			standing.append(ghost)
			seats_to_reach.append_array(fp.access)
		_group_valid = _group_valid and e.ok
	# Every seat must stay reachable with all of them standing.
	if _group_valid:
		for o in objects:
			for st in o.seats:
				seats_to_reach.append(st.access)
		var reachable := _reachable_cells()
		for t in seats_to_reach:
			if not reachable.has(t):
				_group_valid = false
				for e in _group_moving:
					e.ok = false
				break
	for ghost in standing:
		_vacate(ghost)
	for e in _group_moving:
		(e.ghost as Placeable).set_carry_tint(_ghost_mat_ok if e.ok else _ghost_mat_bad)


func _rotate_group(dir: int) -> void:
	_group_rot = posmod(_group_rot + dir, 4)


## Puts the carried group down where it is shown; false if any object doesn't fit.
func _drop_group() -> bool:
	if not _group_valid or _group_layout.size() != _group_moving.size():
		return false
	var placed: Array[Placeable] = []
	var cells := []
	for i in _group_moving.size():
		var e: Dictionary = _group_moving[i]
		var a: Vector2i = _group_layout[i][0]
		var r: int = _group_layout[i][1]
		# Something may have taken the spot since the last check: keep carrying then.
		var d: Dictionary = Catalog.ITEMS[e.m.id]
		if plan.check(d, Placeable.footprint(d, a, r), r, hall_kinds) != "":
			for o in placed:
				_lift(o)
			return false
		var obj: Placeable = e.ghost
		_land(obj, a, r)
		placed.append(obj)
		cells.append_array(obj.cells)
	_settle_after_placing(cells)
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
	_drop_selection()
	_build_id = item_id
	_ghost = Placeable.new()
	_ghost.main = self
	add_child(_ghost)
	_ghost.build(item_id, true)
	_ghost.set_tint(_ghost_mat_ok)
	_grid_overlay.visible = true


## Placing, selling and moving work on what is under the mouse, not on the selection.
func _drop_selection() -> void:
	_group.clear()
	_selected = null
	_hud.hide_info()


func _toggle_sell_mode() -> void:
	var was := _sell_mode
	_cancel_modes()
	_drop_selection()
	_sell_mode = not was
	_grid_overlay.visible = _sell_mode
	_hud.set_mode("sell" if _sell_mode else "", "")


func _toggle_move_mode() -> void:
	var was := _move_pick or not _moving.is_empty()
	_cancel_modes()
	_drop_selection()
	_move_pick = not was
	_grid_overlay.visible = _move_pick
	_hud.set_mode("move_pick" if _move_pick else "", "")


func _cancel_modes() -> void:
	_hud.set_place_problem("")
	if _ghost:
		_ghost.queue_free()
		_ghost = null
	if not _moving.is_empty():
		# Put the picked-up object back where it was.
		_select(_finish_move(_moving.anchor, _moving.rot))
	if not _group_moving.is_empty():
		var back: Array[Placeable] = []
		var cells := []
		for e in _group_moving:
			var obj: Placeable = e.ghost
			_land(obj, e.m.anchor, e.m.rot)
			back.append(obj)
			cells.append_array(obj.cells)
		_settle_after_placing(cells)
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
	_announce_ads()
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


## A banner that waits for a click (a new license) pauses the game while it is open.
func _on_modal_toggled(open: bool) -> void:
	_cam.input_enabled = not open
	if open:
		_cancel_modes()
		_speed_before_modal = Engine.time_scale
		Engine.time_scale = 0.0
	else:
		Engine.time_scale = _speed_before_modal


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
			var grouped := obj in _group
			if grouped:
				start_group_move(_press_point)
			else:
				start_move(obj, _press_point)
			_drag_move = true
			_drag_button = _press_button
			if grouped:
				_hud.set_mode("group_drag", "", _group_moving.size())
			else:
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
				if _hud.is_rival_open():
					_hud.close_rival()
				elif _any_mode():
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
			KEY_3:
				_set_speed(3.0)
			KEY_F11:
				var fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN)


## Ctrl shortcuts. In debug builds Ctrl+M then K (within a second) adds CHEAT_MONEY.
## Dev cheats (debug builds only): Ctrl+M then K gives money, Ctrl+M then D the next license.
func _on_ctrl_key(e: InputEventKey) -> void:
	if not Settings.dev_mode():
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
		KEY_D:
			if Time.get_ticks_msec() - _cheat_m_ms < 1000:
				_cheat_m_ms = -100000
				if license_level < License.MAX_LEVEL:
					_raise_license()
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
			# A press on the selected group keeps it: a drag then carries them all.
			if obj in _group:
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
		elif under == LOT_UNDER:
			_select_lot(_lot_under)
		elif under == RIVAL_UNDER:
			_select_hall(-1)
			_hud.open_rival()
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


func _exit_tree() -> void:
	bodies.free_all()


# --- per frame ---------------------------------------------------------------

## The crowd's level of detail. Guests in view get a body and an update every frame;
## the others have neither and are updated in big steps, a share of them per frame, with
## the time gone by. All are seen again at once when the camera has moved.
func _update_crowd(delta: float) -> void:
	guest_clock += delta
	bodies.work()
	var rect := _view_on_floor().grow(VIEW_MARGIN)
	var moved := rect.position.distance_to(_view_rect.position) > 0.5 or rect.end.distance_to(_view_rect.end) > 0.5
	if moved:
		_view_rect = rect
		_cull_out_of_view()
	var walkers := _walkers()
	var n := walkers.size()
	if n == 0:
		return
	var count := n if moved else ceili(float(n) / FAR_STEPS)
	for k in count:
		_view_i = (_view_i + 1) % n
		var v: Visitor = walkers[_view_i]
		v.update_view(_view_rect.has_point(Vector2(v.position.x, v.position.z)))


## Objects and lights the camera can't see aren't drawn, however many halls there are.
## Only worth looking at when the camera moved: new objects start visible.
func _cull_out_of_view() -> void:
	var for_objects := _view_rect.grow(CULL_MARGIN)
	for o in objects:
		o.visible = for_objects.has_point(Vector2(o.position.x, o.position.z))
	for l: Variant in _view_lights:
		if is_instance_valid(l):
			var light := l as OmniLight3D
			light.visible = _view_rect.grow(light.omni_range).has_point(Vector2(light.global_position.x, light.global_position.z))


## The part of the floor plane the camera sees, as a box around it.
func _view_on_floor() -> Rect2:
	var size := get_viewport().get_visible_rect().size
	var box := Rect2()
	var first := true
	for corner: Vector2 in [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]:
		var from := _cam.camera.project_ray_origin(corner)
		var dir := _cam.camera.project_ray_normal(corner)
		var t := -from.y / minf(dir.y, -0.05)
		var p := from + dir * t
		var at := Vector2(p.x, p.z)
		box = Rect2(at, Vector2.ZERO) if first else box.expand(at)
		first = false
	return box


func _process(delta: float) -> void:
	_count_play_time()
	_update_crowd(delta)
	_update_day(delta)
	rival.sample(_rival_lead, delta / DAY_LENGTH * 24.0)
	_update_tournament(delta)
	_update_matches()
	_update_specials(delta)
	_update_spawning(delta)
	_update_walls()
	_update_cursor()
	_ui_timer -= delta / maxf(Engine.time_scale, 0.001)
	if _ui_timer <= 0.0 or Engine.time_scale == 0.0:
		_ui_timer = 0.2
		_check_license()
		_show_pending_star()
		_announce_lots()
		_check_rival()
		_warn_low_cash()
		challenges.update(_task_stats())
		_show_jackpot_pool()
		_refresh_stats()
		if _selected or not _moving.is_empty() or not _group.is_empty():
			_refresh_info()


func _update_day(delta: float) -> void:
	day_time += delta
	if day_time >= DAY_LENGTH:
		day_time -= DAY_LENGTH
		_end_day()


## What the casino pays at the end of a day: rent, staff rooms, items, dealers, the lots.
func day_upkeep() -> int:
	var upkeep := rent()
	for s in staff_rooms:
		upkeep += int(StaffRooms.ROOMS[s].upkeep)
	for o in objects:
		upkeep += object_upkeep(o)
	return upkeep + resort.upkeep()


## Too little left to pay for the day? Small casinos live like that and need no reminding.
static func low_on_cash(cash: int, upkeep: int) -> bool:
	return upkeep >= LOW_CASH_FROM and cash < upkeep


## Once a day: a casino this big swings by tens of thousands a day, and the bill comes at midnight.
func _warn_low_cash() -> void:
	if _low_cash_day == day:
		return
	var upkeep := day_upkeep() + Marketing.day_price(marketing)
	if low_on_cash(money, upkeep):
		_low_cash_day = day
		_hud.notify("low_cash", Hud.RED, "coin", tr("EVT_LOW_CASH_TITLE"),
			tr("EVT_LOW_CASH") % [Hud.money_str(money), Hud.money_str(upkeep)], "", 6.0)


func _end_day() -> void:
	var upkeep := day_upkeep()
	money -= upkeep
	today.expenses += upkeep
	_pay_ads()
	for k: String in today:
		week[k] += today[k]
	var net := _net(today)
	_day_profits.append(net)
	if _day_profits.size() > WEEK_DAYS - 1:
		_day_profits.pop_front()
	_clean_days = _clean_days + 1 if today.fines == 0 else 0
	_review_stars()
	var guests: int = today.guests
	var weekday := (day - 1) % WEEK_DAYS + 1
	var last_of_week := weekday == WEEK_DAYS
	day += 1
	today = _empty_stats()
	if not last_of_week:
		_hud.notify("day_done", Hud.GREEN if net >= 0 else Hud.RED, "day:%d" % weekday,
			tr("EVT_DAY_DONE_TITLE") % tr("WEEKDAY_FULL_%d" % weekday), "", "", 3.0,
			[["trend", ("+" if net >= 0 else "") + Hud.money_str(net), Hud.GREEN if net >= 0 else Hud.RED], ["guests", str(guests)]])
		_begin_day()
		# After _begin_day, so the day's plans are in the save. Silent unless it fails.
		if not save_game(false) and SaveGame.enabled:
			_hud.notify("saved", Hud.RED, "coin", tr("EVT_SAVE_FAILED_TITLE"), tr("EVT_SAVE_FAILED"))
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
	report.net = _net(week)
	report.tasks = challenges.rows(_task_stats())
	report.ad_choice = {"current": marketing, "options": Marketing.options(license_level)}
	# The other casinos' week, earned while nobody ran them.
	report.passive = empire.weekly_income()
	money += report.passive
	var last := week.duplicate()
	last.net = report.net
	_plan_tasks(last)
	_add_history(report.week, _net(week), week.guests)
	report.rep_delta = reputation - _rep_at_week_start
	week_events = DayEvents.plan_week(report.week + 1)
	_plan_inspections(report.week + 1)
	report.forecast = week_events
	report.rival = rival.end_week(_resort_clock())
	report.rival_plan = rival.plan.duplicate(true)
	_rep_at_week_start = reputation
	week = _empty_stats()
	# Autosave to the game's slot; at the end of a week the report says where it went.
	report.autosave_slot = SaveGame.active_slot if save_game(false) else 0
	_hud.show_day_report(report)


static func _empty_stats() -> Dictionary:
	return {"counter_loss": 0, "bets": 0, "payouts": 0, "fees": 0, "bar": 0, "mood_sum": 0, "mood_n": 0, "lost": 0, "guests": 0, "expenses": 0,
		"fines": 0, "confiscated": 0, "caught": 0, "cheat_loss": 0, "rig_noticed": 0,
		"high_rollers": 0, "sports_bets": 0, "tournaments": 0, "rewards": 0, "ads": 0, "resort": 0, "rival_spent": 0}


## Casino profit from the given stats; expenses are rent, upkeep (added at the
## end of the day) and advertising. Task rewards are not profit (see "rewards").
static func _net(s: Dictionary) -> int:
	return s.bets - s.payouts + s.fees + s.bar + s.resort + s.confiscated - s.fines - s.expenses - s.ads - s.get("rival_spent", 0)


func _update_spawning(delta: float) -> void:
	if _inspector_at >= 0.0 and day_time >= DAY_LENGTH * _inspector_at and _inspector == null:
		_send_inspector()
	if _tour_at >= 0.0 and hour() >= _tour_at:
		_tour_at = -1.0
		_tour_group()
	if _celebrity_at >= 0.0 and hour() >= _celebrity_at:
		_celebrity_at = -1.0
		_arrive("celebrity", func(star: Visitor) -> void:
			_hud.notify("celebrity", Color(1.0, 0.55, 0.9), "guest:75:happy", tr("EVT_CELEBRITY_TITLE"), tr("EVT_CELEBRITY"),
				tr("EVT_CELEBRITY_HINT"), 6.0)
			star.add_mood(10.0))
	if _millionaire_at >= 0.0 and hour() >= _millionaire_at:
		_millionaire_at = -1.0
		millionaire_week = current_week()
		_arrive("millionaire", func(_v: Visitor) -> void:
			audio.play("win_big")
			_hud.notify("millionaire", Hud.GOLD, "guest:75:happy", tr("EVT_MILLIONAIRE_TITLE"), tr("EVT_MILLIONAIRE"), "", 7.0))
	_guests_back_from_resort()
	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return
	var flow := DayEvents.spawn_multiplier(day_event()) * (Tournament.FLOW if tournament_running() else 1.0) * resort.flow()
	if specials.show_running:
		flow *= Specials.SHOW_FLOW
	if visitors.any(func(g: Visitor) -> bool: return g.kind == "celebrity"):
		flow *= CELEBRITY_FLOW
	_spawn_timer = GuestFlow.interval(hour(), attraction(), flow, visitors.size(), seat_count())
	if GuestFlow.room_for_one_more(visitors.size(), guest_room()):
		var kind := _roll_guest_kind()
		if rival.takes(kind, _rival_lead):
			_send_to_rival(kind)
		else:
			_arrive(kind)


## A guest of `kind` comes: VIPs (VIP_CAR_KINDS) by car to the door when the curb is
## free, everyone else on foot. `then(guest)` runs once he is there.
func _arrive(kind: String, then := Callable()) -> void:
	var door := (door_x[0] + door_x[-1] + 1) * 0.5
	var by_car := kind in VIP_CAR_KINDS and _city.vip_car(door, func(at: Vector3) -> void:
		var v := _spawn_visitor(kind, at)
		if then.is_valid():
			then.call(v))
	if not by_car:
		var v := _spawn_visitor(kind)
		if then.is_valid():
			then.call(v)


## A guest walks in along the sidewalk, or from `from` (e.g. off the tour bus);
## `returning`: he has been here before today (see Resort), nobody announces him again.
func _spawn_visitor(kind := "", from: Variant = null, returning := false) -> Visitor:
	var v := Visitor.new()
	var x: int = door_x.pick_random()
	add_child(v)
	v.setup(self, from if from != null else sidewalk_point(x + 0.5), kind if kind != "" else _roll_guest_kind())
	v.enter(Vector2i(x, H + 1), Vector3(x + 0.5 + randf_range(-0.3, 0.3), 0, H + 2.8))
	if v.kind == "inspector":
		return v
	visitors.append(v)
	v.add_mood(_guest_mood_bonus())
	v.wallet = Rating.wallet_for(v.wallet, v.kind, stars)
	if v.kind == "high_roller" and not returning:
		today.high_rollers += 1
		_hud.notify("high_roller", Hud.GOLD, "guest:75:happy", tr("EVT_HIGH_ROLLER_TITLE"), "", "", 3.0,
			[["crown", "VIP"], ["coin", Hud.money_str(v.wallet)]])
	return v


## How much better a mood guests come in: the decor and the loyalty program.
func _guest_mood_bonus() -> float:
	var decor := 0
	for o in objects:
		if o.def.category == "decor":
			decor += Upgrades.attract(o.def, o.level)
	return GuestFlow.comfort(decor, seat_count()) + Marketing.mood(marketing)


## Who walks in next (see GuestFlow.kind_weights).
func _roll_guest_kind() -> String:
	var vip_halls := 0
	for i in halls.size():
		if hall_bonus(i) == "vip":
			vip_halls += 1
	var event := day_event()
	var rollers := float(Rating.HIGH_ROLLERS[stars - 1]) + Marketing.rollers(marketing) + resort.rollers() \
		+ Rating.fame_rollers(reputation) + rival.rollers(_rival_lead)
	if specials.show_running:
		rollers += Specials.SHOW_ROLLERS
	var weights := GuestFlow.kind_weights(reputation, vip_halls, rollers, day,
		func(kind: String) -> float: return DayEvents.kind_multiplier(event, kind))
	return guest_flow.pick_kind(weights)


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
		if c == null:
			_hud.set_place_problem("")
		else:
			var d: Dictionary = Catalog.ITEMS[_build_id]
			var rs := Placeable.rotated_size(d, _build_rot)
			# The object's center follows the cursor (plus the grab offset) and snaps to the grid.
			var center: Vector3 = floor_p
			if _grab_offset != null:
				var gp: Variant = _mouse_on_plane(_grab_y)
				if gp != null:
					center = (gp as Vector3) + (_grab_offset as Vector3)
			if d.get("wall", false) and _turn_ghost_to_wall(d, center):
				rs = Placeable.rotated_size(d, _build_rot)
				center = floor_p
			var a := _anchor_at(center, rs)
			_ghost.set_placement(a, _build_rot)
			var problem := placement_problem(_build_id, a, _build_rot)
			_ghost_valid = problem == ""
			var ok: bool = _ghost_valid and (money >= d.price or not _moving.is_empty())
			if problem == "" and not ok:
				problem = "money"
			_hud.set_place_problem(tr("PLACE_" + problem.to_upper()) if problem != "" else "")
			_ghost.set_tint(_ghost_mat_ok if ok else _ghost_mat_bad)
			if _build_id == "security":
				_add_sights(_ghost.position, null, shown)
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
			_add_sights(_selected.position, _selected, shown)
		for oc in _selected.cells:
			shown.append([oc, COLOR_SELECT])
		for s in _selected.seats:
			shown.append([s.access, COLOR_ACCESS])
	_show_quads(shown)


## The floor a guard at `at` watches, and the other guards in view (`own`: the guard
## himself if he is placed), each cell once: gaps and overlaps are what the player is
## looking for.
func _add_sights(at: Vector3, own: Placeable, shown: Array) -> void:
	var mine := _sight_cells(at)
	var others := {}
	for o in objects:
		if o.id == "security" and o != own and _view_rect.has_point(Vector2(o.position.x, o.position.z)):
			for c: Vector2i in _sight_cells(o.position):
				others[c] = true
	for c: Vector2i in mine:
		shown.append([c, COLOR_SIGHT_BOTH if others.has(c) else COLOR_SIGHT])
	for c: Vector2i in others:
		if not mine.has(c):
			shown.append([c, COLOR_SIGHT_OTHER])


## A guard watches games close to his post, in his own hall: walls stop him.
func _guard_sees(guard: Placeable, game: Placeable) -> bool:
	return hall_of(guard) == hall_of(game) and Security.sees(guard.position, game.position)


## The floor cells a guard at `at` watches (Security.GUARD_SIGHT around his post, in his
## hall), as the keys of a dictionary.
func _sight_cells(at: Vector3) -> Dictionary:
	var cells := {}
	var r := ceili(Security.GUARD_SIGHT)
	var c0 := world_to_cell(at)
	var hall: int = _floor.get(c0, -1)
	for dx in range(-r, r + 1):
		for dz in range(-r, r + 1):
			var c := c0 + Vector2i(dx, dz)
			if _floor.get(c, -2) == hall and cell_center(c).distance_to(Vector3(at.x, 0, at.z)) <= Security.GUARD_SIGHT:
				cells[c] = true
	return cells


func _show_quads(list: Array) -> void:
	if list == _quads_shown:
		return
	_quads_shown = list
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
	var items := 0
	for o in objects:
		items += Upgrades.attract(o.def, o.level)
	items += Marketing.attract(marketing) + rival.attract()
	if objects.any(func(o: Placeable) -> bool: return o.def.has("game") and o.def.game.get("progressive", false)):
		items += specials.jackpot_attract()
	return GuestFlow.attraction(reputation, int(Rating.ATTRACTION[stars - 1]), items, live_match() != null,
		open_match() != null, SPORTS_LIVE_ATTRACT)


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
	return GuestFlow.capacity(seat_count(), fans)


## How many guests the casino takes now: its capacity, less the share of it the rival
## draws while he is stronger. Taking guests at the door alone does nothing to a full
## casino: the next ones in line fill their places at once.
func guest_room() -> int:
	return capacity() - rival_room()


## The places the rival draws away now (see guest_room()).
func rival_room() -> int:
	if not rival.is_open():
		return 0
	return roundi(capacity() * Rival.guest_share(_rival_lead))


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
		if g.type == "sports" and (open_match() == null or v.kind in ["cheater", "counter"] or v.sports_bet != null):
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
				var w := (1.0 + float(Upgrades.attract(o.def, o.level))) * pref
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
		"high_roller", "celebrity", "millionaire":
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
		w *= Tournament.PULL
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
	var game_type: String = obj.def.game.type
	audio.play(_round_sound(obj), obj.position)
	var delay: float = obj.def.game.get("reveal", 1.4 if game_type == "slot" else 0.2)
	# The game may be sold before the result shows, so keep what the card needs.
	var item_id := obj.id
	var item_name: String = obj.def.name
	var jackpot_card := _jackpot_hit
	_jackpot_hit = false
	get_tree().create_timer(delay).timeout.connect(func() -> void:
		# The guest's winnings over the bet, as the casino loses them.
		if jackpot_card:
			pass
		elif payout >= bet * JACKPOT_MULT:
			audio.play("jackpot")
		elif payout >= bet * Placeable.BIG_WIN:
			audio.play("win_big", pos)
		elif payout > 0:
			audio.play("win_small" if game_type == "slot" else "chips", pos)
		if payout > 0:
			var big := payout >= bet * Placeable.BIG_WIN
			float_text(pos, tr("FLOAT_WIN") % Hud.money_str(payout - bet), Hud.RED if big else Color(1, 0.7, 0.5), 56 if big else 40)
		else:
			float_text(pos, "+" + Hud.money_str(bet), Hud.GREEN, 36)
		if payout >= bet * JACKPOT_MULT and not jackpot_card:
			_hud.notify("jackpot", Hud.GOLD, "item:" + item_id, tr("EVT_JACKPOT_TITLE"), tr(item_name), "", 3.5,
				[["trophy", "-" + Hud.money_str(payout), Hud.RED]])
	)


## A round at a progressive machine: feeds the pool and returns the prize (nearly always 0).
func progressive_round(obj: Placeable, bet: int) -> int:
	var prize := specials.jackpot_round(bet)
	if prize == 0:
		return 0
	_jackpot_hit = true
	var pos := obj.position
	var item_id := obj.id
	get_tree().create_timer(1.4).timeout.connect(func() -> void:
		audio.play("jackpot")
		Confetti.burst(self, pos + Vector3.UP * 2.5, Vector2(4, 4), 120)
		_hud.notify("progressive", Hud.GOLD, "item:" + item_id, tr("EVT_PROGRESSIVE_TITLE"), tr("EVT_PROGRESSIVE"), "", 6.0,
			[["trophy", "-" + Hud.money_str(prize), Hud.RED]]))
	change_reputation(Specials.JACKPOT_REP)
	for v in visitors:
		v.add_mood(Specials.JACKPOT_MOOD)
	return prize


## The pool's sum over every progressive machine.
func _show_jackpot_pool() -> void:
	for o in objects:
		if o.def.has("game") and o.def.game.get("progressive", false):
			o.show_pool(Hud.money_str(specials.pool))


## Once a second of game time: the piano's halls, the fountains, the stage's show.
func _update_specials(delta: float) -> void:
	_special_timer -= delta
	if _special_timer > 0.0:
		return
	_special_timer += 1.0
	var piano_halls := {}
	var show_halls := {}
	var fountains: Array[Placeable] = []
	var stages: Array[Placeable] = []
	for o in objects:
		match o.def.get("special", ""):
			"piano":
				piano_halls[hall_of(o)] = true
			"fountain":
				fountains.append(o)
			"stage":
				stages.append(o)
				show_halls[hall_of(o)] = true
	if specials.update_show(hour(), day, not stages.is_empty()):
		_start_show(stages)
	for o in stages:
		o.set_show(specials.show_running)
	for v in visitors:
		var hall: int = _floor.get(Vector2i(floori(v.position.x), floori(v.position.z)), -1)
		if piano_halls.has(hall):
			v.add_mood(Specials.PIANO_MOOD)
			if v.state == Visitor.State.PLAY and specials.rng.randf() < Specials.PIANO_STAY:
				v.rounds_left += 1
		if specials.show_running and show_halls.has(hall):
			v.add_mood(Specials.SHOW_MOOD)
		if not v.wished and not v.leaving and v.state == Visitor.State.WALK:
			for f in fountains:
				if v.position.distance_to(f.position) <= Specials.WISH_RADIUS:
					_toss_coin(v, f)
					break


## A guest walking past a fountain makes a wish: a coin for the casino, more play.
func _toss_coin(v: Visitor, fountain: Placeable) -> void:
	v.wished = true
	var coin := mini(specials.wish_coin(v.is_rich()), v.wallet)
	if coin <= 0:
		return
	v.wallet -= coin
	v.rounds_left += Specials.WISH_ROUNDS
	v.add_mood(Specials.WISH_MOOD)
	money += coin
	today.fees += coin
	audio.play("coins", fountain.position)
	float_text(fountain.position + Vector3.UP * 2.4, "+" + Hud.money_str(coin), Hud.GOLD, 36)


## The evening show starts: everyone in the casino who can afford it buys a ticket.
func _start_show(stages: Array[Placeable]) -> void:
	var takings := 0
	for v in visitors:
		var ticket := Specials.ticket(v.is_rich())
		if v.wallet >= ticket:
			v.wallet -= ticket
			takings += ticket
	money += takings
	today.fees += takings
	audio.play("license_up")
	for o in stages:
		Confetti.burst(self, o.position + Vector3.UP * 3.0, Vector2(o.def.size), 120)
	_hud.notify("show", Color(1.0, 0.55, 0.9), "item:" + stages[0].id, tr("EVT_SHOW_TITLE"), tr("EVT_SHOW"), "", 6.0,
		[["coin", "+" + Hud.money_str(takings), Hud.GREEN]])


## What a round at `obj` sounds like: reels, cards, the roulette ball, dice or chips.
func _round_sound(obj: Placeable) -> String:
	var g: Dictionary = obj.def.game
	match g.type:
		"slot":
			return "slot_spin"
		"cards":
			return "cards"
	match g.get("fx", ""):
		"roulette":
			return "roulette"
		"dice":
			return "dice"
	return "chips"


func on_atm(obj: Placeable, cash: int) -> void:
	money += 10
	today.fees += 10
	audio.play("coins", obj.position)
	float_text(obj.position + Vector3.UP * 2.0, tr("FLOAT_FEE"), Hud.GREEN, 32)
	float_text(obj.position + Vector3.UP * 2.4, tr("FLOAT_WITHDRAW") % Hud.money_str(cash), Hud.TEXT, 28)


## Good news lifts it only up to the ceiling; above it (the campaign that held it there has
## ended) only guests' moods move it, slowly down (see _count_mood).
func change_reputation(delta: float) -> void:
	var top := maxf(reputation, Marketing.rep_cap(marketing))
	reputation = clampf(reputation + delta, 0.0, top)
	if delta > 0.0 and reputation >= Marketing.REP_CAP and not _rep_cap_told:
		_rep_cap_told = true
		_hud.notify("rep_cap", Hud.GOLD, "megaphone", tr("EVT_REP_CAP_TITLE"), tr("EVT_REP_CAP"), "", 7.0)
	if delta > 0.0 and reputation >= Rating.FAME_REP and Marketing.rep_cap(marketing) >= Rating.FAME_REP and not _fame_told:
		_fame_told = true
		_hud.notify("fame", Hud.GOLD, "crown", tr("EVT_FAME_TITLE"), tr("EVT_FAME"), "", 7.0)


## Guards near the game (and a pro dealer at it) spot a cheater on the spot; the
## security room spots him anywhere on the cameras and sends the nearest guard.
## A caught cheater loses all his chips and is taken out.
func try_catch_cheater(v: Visitor, obj: Placeable) -> bool:
	var seen := 0
	for o in objects:
		if o.id == "security" and not o.has_meta("guard_out") and _guard_sees(o, obj):
			seen += 1
	var caught := security.catch_roll(seen, obj.dealer == 2, has_staff("security"))
	var on_camera := caught == "camera"
	if caught == "":
		return false
	# Security takes all of the cheater's chips: the winnings and the rest of the stake.
	var taken := v.wallet
	money += taken
	today.confiscated += taken
	today.caught += 1
	v.wallet = 0
	v.won_total = v.spent_total
	# Near the top it can't be earned by catching cheaters alone.
	change_reputation(1.0 if reputation < REP_SLOW_FROM else 0.1)
	float_text(obj.position + Vector3.UP * 2.6, tr("FLOAT_CHEATER_CAM" if on_camera else "FLOAT_CHEATER"), Hud.GOLD, 44)
	_hud.notify("cheater", Hud.GOLD, "guest:security", tr("EVT_CHEATER_CAM_TITLE" if on_camera else "EVT_CHEATER_TITLE"),
		"", "", 3.0, [["coin", "+" + Hud.money_str(taken), Hud.GREEN], ["medal", "+1", Hud.GREEN]])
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
	_refresh_rtp_watch()


## Tells the HUD which games pay other than their catalog rate.
func _refresh_rtp_watch() -> void:
	var rows := []
	for o in objects:
		if not o.def.has("game") or not o.def.game.has("rtp"):
			continue
		var norm: float = o.def.game.rtp
		if absf(o.rtp - norm) < 0.001:
			continue
		rows.append({"id": o.get_instance_id(), "item": o.id, "name": o.def.name, "hall": hall_of(o) + 1,
			"rtp": roundi(o.rtp * 100), "norm": roundi(norm * 100), "above": o.rtp > norm,
			"illegal": o.rtp < LEGAL_RTP - 0.001})
	_hud.set_rtp_watch(rows)


func _placed_by_id(id: int) -> Placeable:
	for o in objects:
		if o.get_instance_id() == id:
			return o
	return null


## The rate watch's button: this game goes back to its catalog rate.
func _reset_rtp(id: int) -> void:
	var o := _placed_by_id(id)
	if o == null:
		return
	o.rtp = o.def.game.rtp
	if o == _selected:
		_refresh_info()
	_refresh_rtp_watch()


## The rate watch's row: shows this game and selects it, for its own controls.
func _focus_game(id: int) -> void:
	var o := _placed_by_id(id)
	if o == null:
		return
	_cancel_modes()
	_select(o)
	_cam.focus_on(o.position)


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
		tr("EVT_FINE") % tr(obj.def.name), "", 4.0, [["medal", "-" + String.num(INSPECTOR_FINE_REP), Hud.RED]])
	if obj == _selected:
		_refresh_info()


## A guest gave up waiting for a free seat. The HUD merges a crowd leaving
## at once into one card.
func visitor_turned_away(v: Visitor) -> void:
	today.lost += 1
	var before := reputation
	_count_mood(LOST_GUEST_MOOD, true)
	float_text(v.global_position + Vector3.UP * 2.1, tr("FLOAT_NO_SEATS"), Color(1, 0.4, 0.4))
	_hud.notify_guest_lost(v.portrait(), maxf(before - reputation, 0.0))


func visitor_left(v: Visitor) -> void:
	visitors.erase(v)
	if v.kind == "celebrity":
		_celebrity_left(v)
	if v.kind == "millionaire":
		_millionaire_left(v)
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
	if not v.returning:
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
		var goal := mood + Marketing.rep_lift(marketing)
		var share := REP_FOLLOW if goal > reputation else REP_FOLLOW_DOWN
		if reputation >= REP_SLOW_FROM:
			share = REP_SLOW_SHARE
		var delta := (goal - reputation) * share
		# Above the ceiling even a delighted guest doesn't hold it up.
		var cap := Marketing.rep_cap(marketing)
		if reputation > cap:
			delta = minf(delta, (cap - reputation) * share)
		change_reputation(delta)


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
	if not _view_rect.has_point(Vector2(pos.x, pos.z)):
		return  # nobody would see it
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
	_refresh_rtp_watch()
	var minutes := int(hour() * 60)
	_hud.update_stats({
		"money": money,
		"week": (day - 1) / WEEK_DAYS + 1,
		"week_day": (day - 1) % WEEK_DAYS + 1,
		"event": day_event(),
		"clock": "%02d:%02d" % [minutes / 60, minutes % 60],
		"visitors": visitors.size(),
		"capacity": guest_room(),
		"rival_room": rival_room(),
		"reputation": reputation,
		"rep_cap": Marketing.rep_cap(marketing),
		"attraction": attraction(),
		"today_net": _net(today),
		"week_net": _net(week) + _net(today),
		"mood": today.mood_sum / today.mood_n if today.mood_n > 0 else -1,
		"license": license_level,
		"goals": license_goals(),
		"stars": stars,
		"stars_tip": _stars_tip(),
		"tasks": challenges.rows(_task_stats()),
		"casinos": _casinos_data(),
		"rival": _rival_data(),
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
	# A game shows its picture and its bets; other items say what they are for.
	var betting: bool = d.has("game") and d.game.has("bet")
	var lines: Array[String] = []
	if not betting:
		lines.append(Catalog.describe(d))
	# Numbers go to the icon grid (stats), words to the text below it.
	var stats := []
	var o: Variant = _moving if carrying else _selected
	if betting:
		stats.append(["chip", "$%d–%d" % [d.game.bet[0], d.game.bet[1]],
			tr("DESC_BETS") % [d.game.bet[0], d.game.bet[1], roundi(d.game.rtp * 100)]])
	if d.has("game") and d.game.type == "toilet":
		stats.append(["guests", str(o.rounds), tr("INFO_RESTROOM") % o.rounds])
	if d.has("game") and d.game.type == "bar":
		stats.append(["coin", Hud.money_str(o.profit), tr("INFO_BAR") % [Hud.money_str(o.profit), o.rounds]])
		stats.append(["glass", str(o.rounds), tr("INFO_BAR") % [Hud.money_str(o.profit), o.rounds]])
	if d.has("game") and d.game.type not in Catalog.SERVICES:
		stats.append(["coin", Hud.money_str(o.profit), tr("INFO_PROFIT") % Hud.money_str(o.profit), Hud.GREEN if o.profit >= 0 else Hud.RED])
		stats.append(["dice", str(o.rounds), tr("INFO_ROUNDS") % o.rounds])
	if not carrying and _selected.seats.size() > 0:
		stats.append(["seat", "%d / %d" % [_selected.occupied_seats(), _selected.seats.size()],
			tr("INFO_SEATS") % [_selected.occupied_seats(), _selected.seats.size()]])
	var level: int = _moving.level if carrying else _selected.level
	if Upgrades.upgradable(d):
		var tip := tr("INFO_LEVEL") % [tr("UPGRADE_%d" % level), roundi((Upgrades.bet(level) - 1.0) * 100)] if level > 0 \
			else tr("INFO_LEVEL_0")
		stats.append(["star", tr("UPGRADE_%d" % level) if level > 0 else "—", tip, Upgrades.COLORS[level] if level > 0 else Hud.HINT])
	stats.append(["sparkle", "+%d" % Upgrades.attract(d, level), tr("HUD_APPEAL") % Upgrades.attract(d, level)])
	stats.append(["wrench", tr("UNIT_PER_DAY") % Hud.money_str(Upgrades.upkeep(d, level)), tr("HUD_UPKEEP") % Upgrades.upkeep(d, level)])
	_hud.set_info_upgrade(_upgrade_button_text(d, level) if not carrying and Upgrades.upgradable(d) else "",
		not carrying and Upgrades.upgrade_problem(d, level, license_level, money) == "")
	if d.has("dealer"):
		var staff: int = _moving.dealer if carrying else _selected.dealer
		var dealer_line := tr("INFO_DEALER_" + ["NONE", "NOVICE", "PRO"][staff])
		lines.append(dealer_line % Hud.money_str(DEALER_WAGE[staff]) if staff > 0 else dealer_line)
	_hud.set_info_dealer(_selected.dealer if not carrying and d.has("dealer") else -1)
	var refund := sell_price(_selected) if not carrying and _selected.removable else -1
	var rtp := -1.0
	if not carrying and d.has("game") and d.game.has("rtp"):
		rtp = _selected.rtp
		if rtp < LEGAL_RTP - 0.001:
			lines.append(tr("INFO_ILLEGAL") % roundi(LEGAL_RTP * 100))
		elif _selected.rigging() > 0.0 and d.game.type != "sports":
			lines.append(tr("INFO_RIGGED"))
	if not carrying and d.has("game") and d.game.type == "sports":
		lines.append_array(sportsbook.info_lines(_selected.rtp))
	if not carrying and d.has("game") and d.game.type == "cards":
		var reason := _tournament_block()
		_hud.set_info_tournament(tr("HUD_TOURNAMENT_BOOK") if reason == "" else reason, reason == "")
	else:
		_hud.set_info_tournament("", false)
	if not carrying:
		var tags: Array = d.get("tags", [])
		if not tags.is_empty():
			lines.append(tr("INFO_THEME") % tr(_theme_name(tags[0])))
	_hud.show_info(tr(d.name), "\n".join(lines), refund, not carrying, rtp, LEGAL_RTP, stats)
	if betting:
		_hud.set_info_picture(o.id, Catalog.describe(d))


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
		objs.append(_save_record(_picked(o)))
	# Objects carried in move mode go back to where they were picked up.
	for e in _group_moving:
		objs.append(_save_record(e.m))
	if not _moving.is_empty():
		objs.append(_save_record(_moving))
	var guests: Array[Dictionary] = []
	for v in visitors:
		var g := v.to_save()
		if not g.is_empty():
			guests.append(g)
	var d := {"guests": guests, "play_time": snappedf(play_time, 0.1), "money": money, "reputation": reputation, "rep_cap_told": _rep_cap_told, "fame_told": _fame_told, "day": day, "day_time": day_time,
		"today": today, "week": week, "rep_at_week_start": _rep_at_week_start,
		"week_events": week_events, "inspection_days": inspection_days, "inspector_at": _inspector_at,
		# A tournament that is on starts over after loading.
		"tournament_week": tournament.week, "tournament_at": hour() if tournament.running() else tournament.at,
		"license": license_level, "pay_rates": PAY_RATES, "day_profits": _day_profits, "clean_days": _clean_days, "tournaments_held": tournament.held, "stars": stars,
		"best_stars": best_stars, "top_days": top_days, "millionaire_week": millionaire_week,
		"history": history, "records": records,
		"staff_rooms": staff_rooms, "door_x": door_x[0], "objects": objs,
		"challenges": challenges.to_save(), "specials": specials.to_save(), "marketing": marketing, "empire": empire.to_save(),
		"resort": resort.to_save(), "rival": rival.to_save()}
	d.merge(hall_data.to_save())
	return d


## Replaces the game with a save. It starts from an empty casino: whatever stands or
## walks in it now goes first, so loading never doubles anything.
## Real time, whatever the game speed; a frame longer than a second (a hitch, the
## window in the background) counts as one.
func _count_play_time() -> void:
	var now := Time.get_ticks_msec()
	if _play_tick > 0:
		play_time += minf((now - _play_tick) / 1000.0, 1.0)
	_play_tick = now


func _load_game(d: Dictionary) -> void:
	_cancel_modes()
	play_time = float(d.get("play_time", 0.0))
	for v in _walkers():
		v.queue_free()
	visitors.clear()
	_guards.clear()
	_inspector = null
	for o in objects.duplicate():
		_detach(o)
	money = int(d.money)
	reputation = float(d.reputation)
	_rep_cap_told = bool(d.get("rep_cap_told", false))
	_fame_told = bool(d.get("fame_told", false))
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
	tournament.week = int(d.get("tournament_week", 0))
	tournament.at = float(d.get("tournament_at", -1.0))
	_day_profits.clear()
	for p: float in d.get("day_profits", []):
		_day_profits.append(int(p))
	_clean_days = int(d.get("clean_days", 0))
	tournament.held = int(d.get("tournaments_held", 0))
	stars = int(d.get("stars", 1))
	# A save from before star prizes has been paid nothing, but gets none for the past.
	best_stars = int(d.get("best_stars", stars))
	top_days = int(d.get("top_days", 0))
	resort.from_save(d.get("resort", {}))
	rival.from_save(d.get("rival", {}))
	_lot_selected = ""
	millionaire_week = int(d.get("millionaire_week", 0))
	_pending_star = 0
	_millionaire_at = -1.0
	_show_star_marks()
	history.clear()
	for h: Dictionary in d.get("history", []):
		history.append({"week": int(h.week), "net": int(h.net), "reputation": float(h.reputation), "guests": int(h.guests)})
	for k: String in d.get("records", {}):
		records[k] = d.records[k]
	_hud.set_history(history, records)
	hall_data.from_save(d, THEME_STYLE.keys())
	staff_rooms.clear()
	for s: String in (d.get("staff_rooms", ["vault"]) as Array).duplicate():
		if StaffRooms.ROOMS.has(s):
			staff_rooms.append(s)
	# A security room bought as a shop item in an early build becomes the staff room.
	for o: Dictionary in d.objects:
		if o.id == "security_room" and not has_staff("security"):
			staff_rooms.append("security")
	_theme_active.clear()
	_theme_active.resize(halls.size())
	var door_dx := int(d.get("door_x", door_x[0])) - door_x[0]
	for k in door_x.size():
		door_x[k] += door_dx
	_entrance.position.x += door_dx
	_build_halls()
	_cam.set_bounds(_camera_bounds())
	_loading = true
	var old_rates := int(d.get("pay_rates", 1)) < PAY_RATES
	for o: Dictionary in d.objects:
		if not Catalog.ITEMS.has(o.id):
			money += int(Catalog.REMOVED_ITEMS.get(o.id, 0))
			continue
		var m := _from_record(o)
		if old_rates:
			m.rtp = new_pay_rate(m.id, m.rtp)
		_restore(m, m.anchor, m.rot)
	_loading = false
	# Saves from before staff rooms get the vault too (see _clear_staff_door()).
	if not d.has("staff_rooms"):
		_clear_staff_door("vault")
		_build_halls()
	# Saves from before this rule may hold restrooms left in the middle of a hall.
	_resettle_misplaced()
	_plan_matches()
	# Saves from before licenses: the level the casino has already grown into.
	license_level = int(d.get("license", 0))
	if license_level == 0:
		license_level = License.level_for_halls(halls.size())
		for o in objects:
			license_level = maxi(license_level, License.item_level(o.id))
		for theme in hall_themes:
			license_level = maxi(license_level, License.theme_level(theme))
	empire.from_save(d.get("empire", {}))
	specials.from_save(d.get("specials", {}))
	challenges.from_save(d.get("challenges", {}))
	if challenges.tasks.is_empty():
		_plan_tasks({})
	marketing = String(d.get("marketing", ""))
	if not Marketing.CAMPAIGNS.has(marketing):
		marketing = ""
	_build_plot()
	_restore_guests(d.get("guests", []))


## Guests are still there after a load: an empty casino takes about two days to fill up again.
func _restore_guests(saved: Array) -> void:
	for s: Dictionary in saved:
		if not Visitor.KINDS.has(s.get("kind", "")):
			continue
		var v := Visitor.new()
		add_child(v)
		v.setup(self, Vector3(float(s.x), 0.0, float(s.z)), s.kind)
		v.restore(s)
		visitors.append(v)


# --- star rating ---------------------------------------------------------------

## Guests who come by car (City.vip_car).
const VIP_CAR_KINDS := ["high_roller", "celebrity", "millionaire"]
## A celebrity in the casino brings this many more guests.
const CELEBRITY_FLOW := 2.0
## Size of a tour group.
const TOUR_SIZE := [6, 10]
var stars := 1
var _tour_at := -1.0  # hour today when a tour group arrives, -1: none
var _celebrity_at := -1.0  # hour today when a celebrity comes, -1: none
var _millionaire_at := -1.0  # hour today when the millionaire comes, -1: none
var millionaire_week := 0  # the last week he came
var best_stars := 1  # the most this casino has ever had: a star pays once
var top_days := 0  # days on the way to the first top star (see Rating.top_days_after)
var _pending_star := 0  # a star won and its banner not shown yet (the report comes first)


func _profit_7_days() -> int:
	return _goal_value("profit")


## Reviews the stars at the end of a day (they can go up or down).
func _review_stars() -> void:
	var earned := Rating.stars_for(reputation, _profit_7_days(), Rating.amenities(objects))
	top_days = Rating.top_days_after(top_days, earned)
	var now := Rating.next_stars(earned, stars, best_stars, top_days)
	if now == stars:
		return
	var up := now > stars
	var from := stars
	var lots_before := _shown_lots()
	stars = now
	_show_star_marks()
	if _shown_lots() != lots_before:
		_rebuild_city()
		_cam.set_bounds(_camera_bounds())
	if up:
		var r := halls[0]
		Confetti.burst(self, Vector3(r.get_center().x, 3.0, r.get_center().y), Vector2(r.size), 160)
		if now > best_stars:
			var prize := Rating.reward(best_stars, now)
			money += prize
			today.rewards += prize
			_pending_star = maxi(best_stars, from) + 1
			best_stars = now
		else:
			# Won back: no prize, and the card says what's back.
			var texts: Array[String] = []
			for p: Array in Rating.perks_up_to(now, from + 1):
				texts.append(tr(p[1]))
			_hud.notify("stars", Hud.GOLD, "hall", tr("EVT_STAR_UP_TITLE") % now, tr("EVT_STAR_BACK") % ", ".join(texts), "", 6.0)
	else:
		_hud.notify("stars", Hud.RED, "hall", tr("EVT_STAR_DOWN_TITLE") % stars, tr("EVT_STAR_DOWN"), "", 6.0)


## The banner of a new star, once nothing else is on the screen (it waits for the week
## report and other banners). `_pending_star`: the first star it speaks of.
func _show_pending_star() -> void:
	if _pending_star == 0 or _day_break or _loading or _hud._banner_modal:
		return
	var perks: Array[Dictionary] = [{"text": tr("STAR_PERK_BONUS"), "picture": "icon:coin"}]
	for p: Array in Rating.perks_up_to(best_stars, _pending_star):
		perks.append({"text": tr(p[1]), "picture": "icon:" + String(p[0])})
	_pending_star = 0
	audio.play("license_up")
	_hud.notify_star_up(best_stars, perks)


## What shows the rating outside: the sign, the carpet.
func _show_star_marks() -> void:
	_sign.set_stars(stars)
	_carpet.visible = stars >= Rating.CARPET_STARS


## The week's millionaire has gone: what he left behind.
func _millionaire_left(v: Visitor) -> void:
	var net := v.spent_total - v.won_total
	_hud.notify("millionaire", Hud.GOLD if net >= 0 else Hud.RED, "guest:75:happy", tr("EVT_MILLIONAIRE_LEFT_TITLE"),
		tr("EVT_MILLIONAIRE_LEFT_LOST" if net >= 0 else "EVT_MILLIONAIRE_LEFT_WON"), "", 6.0,
		[["coin", ("+" if net >= 0 else "-") + Hud.money_str(absi(net)), Hud.GREEN if net >= 0 else Hud.RED]])


## Today's tour group, celebrity and millionaire, by the chances of the current stars.
func _plan_star_guests() -> void:
	_tour_at = randf_range(10.0, 20.0) if randf() < Rating.TOUR_CHANCE[stars - 1] else -1.0
	var celebrity := Rating.celebrity_chance(stars, reputation) + resort.celebrity_chance()
	_celebrity_at = randf_range(18.0, 23.0) if randf() < celebrity else -1.0
	var due := stars >= Rating.MILLIONAIRE_STARS and millionaire_week != current_week() \
		and Rating.millionaire_due((day - 1) % WEEK_DAYS + 1, randf())
	_millionaire_at = randf_range(14.0, 22.0) if due else -1.0


func _tour_group() -> void:
	var n := randi_range(TOUR_SIZE[0], TOUR_SIZE[1])
	_city.tour_bus((door_x[0] + door_x[-1] + 1) * 0.5, n, func(at: Vector3) -> void: _spawn_visitor("tourist", at))
	_hud.notify("tour", Hud.GOLD, "guest:75:happy", tr("EVT_TOUR_TITLE"), "", "", 5.0, [["bus", "+%d" % n], ["guests", str(n)]])


## A leaving celebrity moves the reputation by how he liked it: mood 50 is neutral.
func _celebrity_left(v: Visitor) -> void:
	var delta := clampf((v.mood - 50.0) / 4.0, -8.0, 10.0)
	change_reputation(delta)
	var good := delta >= 0.0
	_hud.notify("celebrity", Hud.GREEN if good else Hud.RED, "guest:75:happy", tr("EVT_CELEBRITY_LEFT_TITLE"),
		tr("EVT_CELEBRITY_LEFT_GOOD" if good else "EVT_CELEBRITY_LEFT_BAD"), "", 5.0,
		[["medal", ("+%d" if good else "%d") % roundi(delta), Hud.GREEN if good else Hud.RED]])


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
		if stars + 1 == Rating.MAX_STARS and best_stars < Rating.MAX_STARS:
			lines.append(tr("STARS_TIP_HOLD") % [top_days, Rating.TOP_DAYS])
		for p: Array in Rating.PERKS[stars + 1]:
			lines.append(tr("STARS_TIP_PERK") % tr(p[1]))
	else:
		lines.append(tr("STARS_TIP_MAX"))
	if stars > 1:
		lines.append(tr("STARS_TIP_NOW"))
		for p: Array in Rating.perks_up_to(stars):
			lines.append("· " + tr(p[1]))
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


# --- upgrades, tasks, advertising ----------------------------------------------

## What selling `o` gives back: half of its price and of its upgrades.
func sell_price(o: Placeable) -> int:
	return (int(o.def.price) + Upgrades.invested(o.def, o.level)) / 2


## A day's upkeep of `o`: the item (more for an upgraded game) and its dealer.
func object_upkeep(o: Placeable) -> int:
	return Upgrades.upkeep(o.def, o.level) + DEALER_WAGE[o.dealer]


## Raises a game one level (see Upgrades) if the license and the money allow.
func upgrade_object(obj: Placeable) -> void:
	if obj == null:
		return
	match Upgrades.upgrade_problem(obj.def, obj.level, license_level, money):
		Upgrades.NO_LICENSE:
			_notify_locked(Upgrades.LICENSE[obj.level + 1], "item:" + obj.id)
			return
		Upgrades.NO_MONEY:
			_notify_no_money("item:" + obj.id, Upgrades.price(obj.def, obj.level))
			return
		"":
			pass
		_:
			return
	var price := Upgrades.price(obj.def, obj.level)
	money -= price
	audio.play("buy")
	obj.set_level(obj.level + 1)
	obj.update_bounds()
	float_text(obj.position + Vector3.UP * 2.6, tr("FLOAT_UPGRADED") % tr("UPGRADE_%d" % obj.level), Upgrades.COLORS[obj.level], 40)
	Confetti.burst(self, obj.position + Vector3.UP * 1.5, Vector2(obj.def.size), 40)
	_refresh_info()


## Raises every game of the selected group one level, as far as the license and the
## money allow (see Upgrades.group_plan()).
func upgrade_group() -> void:
	var plan := _group_upgrade_plan()
	var first := _group.filter(func(o: Placeable) -> bool: return Upgrades.upgradable(o.def) and o.level < Upgrades.MAX)
	if first.is_empty():
		return
	if plan.pick.is_empty():
		if plan.allowed.is_empty():
			_notify_locked(plan.license, "item:" + first[0].id)
		else:
			_notify_no_money("item:" + first[0].id, plan.allowed_cost)
		return
	money -= plan.cost
	audio.play("buy")
	var effects := GROUP_UPGRADE_EFFECTS
	for i: int in plan.pick:
		var o := _group[i]
		o.set_level(o.level + 1)
		o.update_bounds()
		# Dozens of games at once: the frames and stars show it, the fanfare only on a few.
		if effects > 0 and _view_rect.has_point(Vector2(o.position.x, o.position.z)):
			effects -= 1
			float_text(o.position + Vector3.UP * 2.6, tr("FLOAT_UPGRADED") % tr("UPGRADE_%d" % o.level), Upgrades.COLORS[o.level], 40)
			Confetti.burst(self, o.position + Vector3.UP * 1.5, Vector2(o.def.size), 40)
	_refresh_info()


func _group_upgrade_plan() -> Dictionary:
	var games := _group.map(func(o: Placeable) -> Array: return [o.def, o.level])
	return Upgrades.group_plan(games, license_level, money)


## The upgrade button of a selected group: "" hides it (no game in the group).
func _group_upgrade_text(plan: Dictionary) -> String:
	if plan.games == 0:
		return ""
	if plan.open == 0:
		return tr("HUD_UPGRADE_GROUP_MAX")
	if plan.allowed.is_empty():
		return tr("HUD_UPGRADE_GROUP") % [plan.open, tr("LICENSE_N") % plan.license]
	if plan.pick.is_empty():
		return tr("HUD_UPGRADE_GROUP") % [plan.allowed.size(), Hud.money_str(plan.allowed_cost)]
	if plan.pick.size() == plan.open:
		return tr("HUD_UPGRADE_GROUP") % [plan.open, Hud.money_str(plan.cost)]
	return tr("HUD_UPGRADE_GROUP_SOME") % [plan.pick.size(), plan.open, Hud.money_str(plan.cost)]


func _upgrade_button_text(d: Dictionary, level: int) -> String:
	if level >= Upgrades.MAX:
		return tr("HUD_UPGRADE_MAX")
	var need: int = Upgrades.LICENSE[level + 1]
	var cost := tr("LICENSE_N") % need if need > license_level else Hud.money_str(Upgrades.price(d, level))
	return tr("HUD_UPGRADE") % [tr("UPGRADE_%d" % (level + 1)), cost]


## The week so far (finished days and today) with its profit: what tasks count.
func _task_stats() -> Dictionary:
	var s := week.duplicate()
	for k: String in today:
		s[k] += today[k]
	s.net = _net(s)
	return s


## New tasks for the coming week; `last` is the week that ended (empty at the start).
func _plan_tasks(last: Dictionary) -> void:
	var has: Array[String] = []
	if has_service("bar"):
		has.append("bar")
	if has_sports_hall():
		has.append("sports")
	if not _card_tables().is_empty():
		has.append("cards")
	challenges.plan(license_level, last, has)


func _on_task_done(t: Dictionary) -> void:
	money += int(t.reward)
	today.rewards += int(t.reward)
	audio.play("task_done")
	change_reputation(Challenges.REP)
	_hud.notify("task", Hud.GOLD, "coin", tr("EVT_TASK_DONE_TITLE"), tr("TASK_" + String(t.kind).to_upper()) % _task_target_text(t),
		"", 5.0, [["gift", "+" + Hud.money_str(int(t.reward)), Hud.GREEN], ["medal", "+%d" % roundi(Challenges.REP), Hud.GREEN]])


func _task_target_text(t: Dictionary) -> String:
	return Hud.money_str(int(t.target)) if t.kind in ["profit", "bar"] else str(t.target)


## The week starts with a campaign running: what it costs a day.
func _announce_ads() -> void:
	if marketing == "":
		return
	_hud.notify("ads", Hud.GOLD, "hall", tr("EVT_ADS_TITLE"), "", "", 4.0,
		[["megaphone", tr(Marketing.CAMPAIGNS[marketing].name)],
		["coin", "-" + Hud.money_str(Marketing.day_price(marketing)) + tr("REPORT_ADS_DAY"), Hud.RED]])


## At midnight: pays for the day's advertising, or stops it when there is no money for it.
func _pay_ads() -> void:
	if marketing == "":
		return
	var price := Marketing.day_price(marketing)
	if money < price:
		_hud.notify("ads", Hud.RED, "coin", tr("EVT_ADS_STOPPED_TITLE"),
			tr("EVT_ADS_STOPPED") % [tr(Marketing.CAMPAIGNS[marketing].name), Hud.money_str(price) + tr("REPORT_ADS_DAY")], "", 5.0)
		marketing = ""
		return
	money -= price
	today.ads += price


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
			return tournament.held
		"stars":
			return stars
		"tasks":
			return challenges.done_total
		"clean":
			# Today counts once it ends without a fine.
			return _clean_days if today.fines == 0 else 0
	return 0


func _check_license() -> void:
	var goals := license_goals()
	if goals.is_empty() or _loading:
		return
	for g in goals:
		if not g.done:
			return
	_raise_license()


## The next license: its banner, confetti, the plot and panels that depend on it.
func _raise_license() -> void:
	license_level += 1
	audio.play("license_up")
	if License.TITLES.has(license_level):
		records[License.TITLES[license_level][2]] = current_week()
		_hud.set_history(history, records)
	_hud.notify_license_up(license_level, License.unlocked(license_level))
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
## When the last card about a guest came up (game seconds since day 1).
var _last_winner_card_at := -Security.WINNER_CARD_GAP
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
		if security.counter_noticed(obj.dealer):
			v.mark_counter()
			_ask_about_counter(v, obj, "DEC_COUNTER_TITLE")
		return
	if _counter_net(v) >= Security.ask_at(v.is_rich(), v.kept_net, v.spotted, _avg_bet(obj)):
		var now := (day - 1) * DAY_LENGTH + day_time
		# Not now? He stays above the line and comes up on a later round.
		if Security.winner_card_allowed(_counters.size(), now, _last_winner_card_at):
			_ask_about_counter(v, obj, "DEC_COUNTER_AGAIN" if v.spotted else "DEC_WINNER_TITLE")


func _counter_net(v: Visitor) -> int:
	return v.won_total - v.spent_total


## The average bet at game `obj`.
func _avg_bet(obj: Placeable) -> float:
	var g: Dictionary = obj.def.game
	return (g.bet[0] + g.bet[1]) * 0.5 * bet_multiplier(obj)


func _counter_text(v: Visitor, obj: Placeable) -> String:
	var net := _counter_net(v)
	var line := tr("DEC_COUNTER_WON") if net >= 0 else tr("DEC_COUNTER_LOST")
	return line % [Hud.money_str(absi(net)), v.rounds_played]


func _ask_about_counter(v: Visitor, obj: Placeable, title: String) -> void:
	var id := _next_decision
	_next_decision += 1
	v.decision_id = id
	_counters[id] = v
	_last_winner_card_at = (day - 1) * DAY_LENGTH + day_time
	# What staying means on an average bet at this game: a known counter keeps his edge,
	# anyone else (as far as the casino can tell) is just lucky and the house edge works.
	var bet := _avg_bet(obj)
	var hint: String
	if v.spotted:
		hint = tr("DEC_COUNTER_HINT") % [str(roundi(Security.KICK_REP)), Hud.money_str(roundi(bet * (Placeable.COUNTER_RTP - 1.0)))]
	else:
		hint = tr("DEC_WINNER_HINT") % [str(roundi(Security.KICK_REP)), str(roundi(Security.KEEP_REP)), Hud.money_str(maxi(1, roundi(bet * (1.0 - obj.rtp))))]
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
		if not guest.spotted:
			change_reputation(Security.KEEP_REP)
		return
	# Already on his way out: nothing to do, and nobody sees a scene.
	if guest.leaving:
		_hud.notify("counter", Color(1.0, 0.6, 0.25), "item:card_table", tr("EVT_COUNTER_GONE_TITLE"),
			tr("EVT_COUNTER_GONE") % Hud.money_str(maxi(_counter_net(guest), 0)))
		return
	change_reputation(-Security.KICK_REP)
	float_text(guest.global_position + Vector3.UP * 2.3, tr("FLOAT_ASKED_OUT"), Color(1.0, 0.6, 0.25), 36)
	_hud.notify("counter", Color(1.0, 0.6, 0.25), "item:card_table", tr("EVT_COUNTER_KICKED_TITLE"),
		tr("EVT_COUNTER_KICKED") % Hud.money_str(maxi(_counter_net(guest), 0)), tr("EVT_REP_DOWN") % str(roundi(Security.KICK_REP)))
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


func _setup_sportsbook() -> void:
	sportsbook.match_started.connect(_on_match_started)
	sportsbook.goal_scored.connect(_on_goal)
	sportsbook.match_finished.connect(_on_match_finished)
	sportsbook.fan_due.connect(func(_m: Sportsbook.Match) -> void: _spawn_visitor("fan"))


## Today's matches, if there is a sportsbook (those not started yet).
func _plan_matches() -> void:
	if has_sports_hall():
		sportsbook.plan(hour())
	else:
		sportsbook.clear()


func open_match() -> Sportsbook.Match:
	return sportsbook.open_match(hour())


func live_match() -> Sportsbook.Match:
	return sportsbook.live_match()


## A guest at the counter bets part of his money on the open match. The stake goes
## to the casino now; a win is paid after the match (_on_match_finished).
func place_sports_bet(v: Visitor, counter: Placeable) -> bool:
	var m := open_match()
	if m == null:
		return false
	var stake := sportsbook.stake_for(v.wallet, v.is_rich(), counter.def.game.bet)
	if stake == 0:
		return false
	var bet := sportsbook.take_bet(m, v, counter, sportsbook.choose_pick(m), stake, counter.rtp)
	v.wallet -= stake
	v.spent_total += stake
	v.sports_bet = m
	today.sports_bets += 1
	money += stake
	today.bets += stake
	counter.profit += stake
	counter.rounds += 1
	float_text(counter.position + Vector3.UP * 2.9, "+" + Hud.money_str(stake), Hud.GREEN, 34)
	float_text(v.global_position + Vector3.UP * 2.1, "%s ×%.2f" % [m.pick_name(bet.pick), bet.odds], Hud.GOLD, 28)
	return true


func _update_matches() -> void:
	if sportsbook.matches.is_empty():
		return
	sportsbook.tick(hour(), _fan_bonus())
	_update_sports_screen()


## One more fan per match for every two seats on fan sofas; -1 (no fans) without a counter.
func _fan_bonus() -> int:
	if not _has_bet_counter():
		return -1
	var sofa_seats := 0
	for o in objects:
		if o.def.has("game") and o.def.game.type == "watch":
			sofa_seats += o.seats.size()
	return sofa_seats / 2


func _on_match_started(m: Sportsbook.Match) -> void:
	_hud.notify("match", Hud.GOLD, "item:bet_counter", tr("EVT_MATCH_START_TITLE"),
		"%s – %s" % [m.home, m.away], tr("EVT_MATCH_STAKED") % Hud.money_str(m.total_staked()), 4.0)


func _on_goal(m: Sportsbook.Match, side: int) -> void:
	if _sports_screen.has("score") and is_instance_valid(_sports_screen.score):
		var at: Vector3 = (_sports_screen.score as Node3D).global_position
		float_text(at + Vector3(0, 0.6, 0.4), tr("FLOAT_GOAL") % [m.home, m.away][side], Hud.GOLD, 64)
	# Backers of the scoring side cheer, the others groan.
	for b in m.bets:
		if is_instance_valid(b.guest):
			(b.guest as Visitor).react(b.pick == (Sportsbook.Outcome.HOME if side == 0 else Sportsbook.Outcome.AWAY))


## Final whistle: winners are paid, everybody reacts, a card sums the match up.
func _on_match_finished(m: Sportsbook.Match, wins: Array[Sportsbook.Bet]) -> void:
	var paid := 0
	for b in wins:
		paid += b.payout
		money -= b.payout
		today.payouts += b.payout
		if is_instance_valid(b.counter):
			(b.counter as Placeable).profit -= b.payout
		if b.payout - b.stake > int(records.win):
			records.win = b.payout - b.stake
			records.win_item = "ITEM_BET_COUNTER"
			records.win_week = current_week()
			_hud.set_history(history, records)
		if is_instance_valid(b.guest):
			var v := b.guest as Visitor
			v.wallet += b.payout
			v.won_total += b.payout
			float_text(v.global_position + Vector3.UP * 2.3, tr("FLOAT_WIN") % Hud.money_str(b.payout - b.stake), Color(1, 0.7, 0.5), 40)
	for b in m.bets:
		if is_instance_valid(b.guest):
			(b.guest as Visitor).match_over(b in wins)
	var net := m.total_staked() - paid
	_hud.notify("match", Hud.GREEN if net >= 0 else Hud.RED, "item:bet_counter",
		"%s %d:%d %s" % [m.home, m.goals[0], m.goals[1], m.away],
		tr("EVT_MATCH_END") % [Hud.money_str(m.total_staked()), Hud.money_str(paid)],
		tr("EVT_MATCH_NET") % (("+" if net >= 0 else "−") + Hud.money_str(absi(net))), 6.0)


## The video wall: the live score (or the next match) and the board of the day at the
## first counter's odds.
func _update_sports_screen() -> void:
	if not _sports_screen.has("score") or not is_instance_valid(_sports_screen.score):
		return
	var rtp := 0.94
	for o in objects:
		if o.def.has("game") and o.def.game.type == "sports":
			rtp = o.rtp
			break
	var score := sportsbook.score_line()
	var board := sportsbook.board_text(rtp)
	if (_sports_screen.score as Label3D).text != score:
		(_sports_screen.score as Label3D).text = score
	if (_sports_screen.board as Label3D).text != board:
		(_sports_screen.board as Label3D).text = board


func _has_bet_counter() -> bool:
	for o in objects:
		if o.def.has("game") and o.def.game.type == "sports":
			return true
	return false


# --- poker tournament ----------------------------------------------------------

func tournament_running() -> bool:
	return tournament.running()


# --- several casinos (Empire) ---------------------------------------------------

## "My casinos" in the license panel: each casino, where the player is, what the others earn,
## whether another can be opened.
func _casinos_data() -> Dictionary:
	var list := []
	for i in empire.casinos.size():
		var c: Dictionary = empire.casinos[i]
		list.append({"name": int(c.name), "here": i == empire.active, "income": int(c.income),
			"built": i == empire.active or not (c.save as Dictionary).is_empty()})
	return {"casinos": list, "problem": empire.open_problem(license_level, money), "price": Empire.OPEN_PRICE,
		"license": Empire.LICENSE, "shown": license_level >= Empire.LICENSE or empire.casinos.size() > 1}


## Buys a plot for a new casino and goes there.
func open_casino() -> void:
	match empire.open_problem(license_level, money):
		"license":
			_notify_locked(Empire.LICENSE, "hall")
			return
		"money":
			_notify_no_money("hall", Empire.OPEN_PRICE)
			return
		"":
			pass
		_:
			return
	money -= Empire.OPEN_PRICE
	switch_casino(empire.add())


## Leaves this casino to run alone and goes to casino `to`: the game is saved with
## `to` as the casino played, then the scene starts over from that save.
func switch_casino(to: int) -> void:
	if to == empire.active or to < 0 or to >= empire.casinos.size() or _day_break:
		return
	_cancel_modes()
	var next := empire.switch(_save_data(), history, to)
	var data := next if not next.is_empty() else {"new_casino": true}
	# Time went on here while that casino ran alone: its week starts afresh.
	if not next.is_empty() and int(next.day) != day:
		data.today = {}
		data.week = {}
		data.day_profits = []
		data.week_events = DayEvents.plan_week(current_week())
		data.inspection_days = []
		data.inspector_at = -1.0
	data.money = money
	data.play_time = play_time
	data.day = day
	data.day_time = day_time
	data.empire = empire.to_save()
	SaveGame.write(SaveGame.active_slot, data)
	SaveGame.next_start = SaveGame.active_slot
	get_tree().reload_current_scene()


## A casino not built yet: the starter casino, with the bank, the day and the
## other casinos carried over from `d` (see switch_casino()).
func _start_new_casino(d: Dictionary) -> void:
	empire.from_save(d.get("empire", {}))
	play_time = float(d.get("play_time", 0.0))
	money = int(d.money)
	day = int(d.day)
	day_time = float(d.day_time)
	week_events = DayEvents.plan_week(current_week())
	_place_starter()
	_plan_inspections(current_week())
	_plan_tasks({})
	_hud.notify("welcome", Hud.GOLD, "hall", tr("EVT_CASINO_OPENED_TITLE") % int(empire.casinos[empire.active].name),
		tr("EVT_CASINO_OPENED"), tr("MSG_HELP_WHERE"), 8.0)
	save_game(false)


func current_week() -> int:
	return (day - 1) / WEEK_DAYS + 1


# --- the lots across the road ---------------------------------------------------

func _door_middle() -> float:
	return (door_x[0] + door_x[-1] + 1) * 0.5


func _lot_rect(lot: String) -> Rect2i:
	return Resort.rect(lot, _door_middle(), H)


## The lots that show now, in the catalog's order.
func _shown_lots() -> Array[String]:
	var out: Array[String] = []
	for lot: String in Resort.LOTS:
		if resort.shows(lot, stars):
			out.append(lot)
	return out


## What City draws: built lots and, with a sign on them, the ones for sale.
func _city_lots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for lot in _shown_lots():
		var d: Dictionary = Resort.LOTS[lot]
		out.append({"id": lot, "rect": _lot_rect(lot), "built": resort.has(lot),
			"text": "%s\n%s" % [tr(d.name), Hud.money_str(d.price)]})
	if rival.stage != Rival.Stage.NONE:
		out.append({"id": "rival", "rect": Rival.rect(_door_middle(), H), "built": rival.stage != Rival.Stage.BUILDING,
			"text": tr("RIVAL_SITE") % rival.name, "name": rival.name, "bought": rival.stage == Rival.Stage.BOUGHT})
	return out


func _lot_panel_data(lot: String) -> Dictionary:
	var d: Dictionary = Resort.LOTS[lot]
	var r := _lot_rect(lot)
	var line: String = (tr("STAFF_BUILT") if resort.has(lot) else tr("STAFF_UPKEEP")) % d.upkeep
	return {"plot": true, "title": tr(d.name), "size": r.size, "max_size": r.size,
		"status": tr(d.desc) + "\n" + line, "buy": tr("LOT_BUY"), "price": d.price, "locked": 0,
		"can_buy": not resort.has(lot)}


func buy_lot(lot: String) -> bool:
	var d: Dictionary = Resort.LOTS[lot]
	match resort.buy_problem(lot, stars, money):
		"money":
			_notify_no_money("hall", d.price)
			return false
		"":
			pass
		_:
			return false
	money -= d.price
	resort.build(lot)
	audio.play("buy")
	_rebuild_city()
	var r := _lot_rect(lot)
	Confetti.burst(self, Vector3(r.get_center().x, 4.0, r.get_center().y), Vector2(r.size), 90)
	_hud.notify("lot", Hud.GREEN, "hall", tr("EVT_LOT_BUILT_TITLE") % tr(d.name), tr(d.built), "", 6.0)
	_refresh_hall_panel()
	_refresh_stats()
	return true


## The nearest shown lot along a ray, counting what stands on it: {lot, dist}.
func _lot_on_ray(from: Vector3, dir: Vector3) -> Dictionary:
	var best := {"lot": "", "dist": INF}
	for lot in _shown_lots():
		var r := _lot_rect(lot)
		var box := AABB(Vector3(r.position.x, 0, r.position.y), Vector3(r.size.x, Resort.LOTS[lot].height, r.size.y))
		var hit: Variant = box.intersects_ray(from, dir)
		if hit != null and from.distance_to(hit) < best.dist:
			best = {"lot": lot, "dist": from.distance_to(hit)}
	return best


## Tells the player once that the lots are on sale, whenever they first see them.
func _announce_lots() -> void:
	if resort.announced or _loading or stars < Resort.STARS or _hud._banner_modal:
		return
	resort.announced = true
	_hud.notify("lots", Hud.GOLD, "hall", tr("EVT_LOTS_TITLE"), tr("EVT_LOTS"), tr("EVT_LOTS_HINT"), 9.0)


# --- the rival across the road -----------------------------------------------------

## What your power against the rival is made of now (see Rival.your_parts()).
func rival_parts() -> Array[Dictionary]:
	var vip_halls := 0
	for i in halls.size():
		if hall_bonus(i) == "vip":
			vip_halls += 1
	return Rival.your_parts(reputation, stars, marketing, vip_halls, resort.built)


## Your power minus his, now.
func rival_lead() -> float:
	var clock := _resort_clock()
	return rival.your_power(rival_parts(), clock) - rival.his_power(clock)


## The clock (see _resort_clock()) when this week ends.
func _week_end_clock() -> float:
	var weekday := (day - 1) % WEEK_DAYS + 1
	return float(day - weekday + WEEK_DAYS) * 24.0


## Every UI tick: his building site and opening come with the license, his moves with
## the days; the lead is counted again.
func _check_rival() -> void:
	_rival_lead = rival_lead()
	if _loading or _day_break or _hud._banner_modal:
		return
	var changed := rival.update_stage(license_level, day)
	if changed == Rival.Stage.OPEN:
		rival.plan_week((day - 1) % WEEK_DAYS + 2)  # from tomorrow: no move the hour he opens
	if changed >= 0:
		_rebuild_city()
		_cam.set_bounds(_camera_bounds())
	if rival.told != rival.stage:
		rival.told = rival.stage
		match rival.stage:
			Rival.Stage.BUILDING:
				_hud.notify("rival_site", Hud.RED, "hall", tr("EVT_RIVAL_SITE_TITLE") % rival.name,
					tr("EVT_RIVAL_SITE") % Rival.OPEN_LICENSE, tr("EVT_RIVAL_SITE_HINT"), 12.0)
			Rival.Stage.OPEN:
				audio.play("license_up")
				_hud.notify_rival_open(rival.name, Rival.GUEST_SHARE_MAX, Rival.VIP_SHARE_MAX)
	for id in rival.start_day((day - 1) % WEEK_DAYS + 1, _resort_clock()):
		_rival_move_card(id)
	_rival_lead = rival_lead()


## One of his moves starts: what it does and what answers it.
func _rival_move_card(id: String) -> void:
	var move: Dictionary = Rival.MOVES[id]
	var chips := []
	match id:
		"promo":
			chips = [["trend", "+%d" % roundi(move.his), Hud.RED], ["clock", tr("RIVAL_HOURS") % roundi(move.hours)]]
		"rumors":
			change_reputation(float(move.rep))
			chips = [["trend", "%d" % roundi(move.you), Hud.RED], ["medal", "%d" % roundi(move.rep), Hud.RED]]
		"expand":
			chips = [["trend", "+%d" % roundi(move.grow), Hud.RED]]
	_hud.notify("rival_move", Hud.RED, "hall", tr("RIVAL_MOVE_" + id.to_upper()) % rival.name,
		tr("RIVAL_MOVE_%s_DESC" % id.to_upper()), tr("RIVAL_MOVE_%s_ANSWER" % id.to_upper()), 9.0, chips)


## From the casino's door, over the crossing, to his.
func rival_way() -> PackedVector3Array:
	var r := Rival.rect(_door_middle(), H)
	var door := _door_middle()
	var far := H + Resort.LOT_ROW - 1.2
	return PackedVector3Array([Vector3(door + randf_range(-0.6, 0.6), 0, H + 2.8), Vector3(door, 0, far),
		Vector3(r.get_center().x, 0, far), Vector3(r.get_center().x + randf_range(-1.5, 1.5), 0, r.position.y + 0.3)])


## A guest who was coming here goes to him: walks up the sidewalk and over the road.
func _send_to_rival(kind: String) -> void:
	var v := Visitor.new()
	add_child(v)
	v.setup(self, sidewalk_point(_door_middle()), kind)
	visitors.append(v)
	v.walk_away(rival_way())


## The player's answer to the rival (see Rival.ACTIONS).
func rival_act(id: String) -> void:
	var clock := _resort_clock()
	var a: Dictionary = Rival.ACTIONS[id]
	match rival.action_problem(id, clock, money):
		"money":
			_notify_no_money("hall", int(a.price))
			return
		"":
			pass
		_:
			return
	money -= int(a.price)
	today.rival_spent += int(a.price)
	var res := rival.act(id, clock, _week_end_clock())
	audio.play("buy")
	match id:
		"promo":
			_hud.notify("rival_act", Hud.GREEN, "hall", tr("RIVAL_DONE_PROMO_TITLE"), tr("RIVAL_DONE_PROMO") % rival.name, "", 6.0,
				[["trend", "+%d" % roundi(a.you), Hud.GREEN], ["clock", tr("RIVAL_HOURS") % roundi(a.hours)]])
		"poach":
			_poach_from_rival(int(a.guests))
			_hud.notify("rival_act", Hud.GREEN, "guest:75:happy", tr("RIVAL_DONE_POACH_TITLE"), tr("RIVAL_DONE_POACH") % [int(a.guests), rival.name],
				"", 6.0, [["crown", "+%d VIP" % int(a.guests), Hud.GOLD], ["trend", "%d" % roundi(a.his), Hud.GREEN]])
		"complaint":
			if res.ok:
				_hud.notify("rival_act", Hud.GREEN, "guest:inspector:happy", tr("RIVAL_DONE_COMPLAINT_TITLE"),
					tr("RIVAL_DONE_COMPLAINT") % rival.name, "", 7.0,
					[["trend", "%d" % roundi(a.his), Hud.GREEN], ["clock", tr("RIVAL_HOURS") % roundi(a.hours)]])
			else:
				change_reputation(float(a.rep))
				_hud.notify("rival_act", Hud.RED, "guest:inspector:angry", tr("RIVAL_FAILED_COMPLAINT_TITLE"),
					tr("RIVAL_FAILED_COMPLAINT") % rival.name, "", 7.0, [["medal", "%d" % roundi(a.rep), Hud.RED]])
	_rival_lead = rival_lead()
	_refresh_stats()


## High rollers walk out of his door, over the road and into the casino, one after another.
func _poach_from_rival(n: int) -> void:
	for i in n:
		get_tree().create_timer(0.1 + i * 1.5).timeout.connect(func() -> void:
			var way := rival_way()
			way.reverse()
			var v := _spawn_visitor("high_roller", way[0])
			v.walk_in(way.slice(1)))


## Buys the rival out: his casino closes and his high rollers are yours.
func buy_rival() -> void:
	match rival.buy_problem(license_level, money):
		"money":
			_notify_no_money("hall", Rival.BUYOUT_PRICE)
			return
		"":
			pass
		_:
			return
	money -= Rival.BUYOUT_PRICE  # bought like a building: not the day's expenses
	rival.buy()
	rival.told = rival.stage
	audio.play("license_up")
	_rebuild_city()
	var r := Rival.rect(_door_middle(), H)
	Confetti.burst(self, Vector3(r.get_center().x, 6.0, r.get_center().y), Vector2(r.size), 200)
	_hud.close_rival()
	_hud.notify_rival_bought(rival.name, Rival.BOUGHT_ROLLERS, Rival.BOUGHT_ATTRACT)
	_rival_lead = rival_lead()
	_refresh_stats()


## What the HUD shows about the rival: the license panel's lines and his window.
func _rival_data() -> Dictionary:
	if rival.stage == Rival.Stage.NONE:
		return {}
	var clock := _resort_clock()
	var parts := rival_parts()
	var you := rival.your_power(parts, clock)
	var his := rival.his_power(clock)
	var lead := you - his
	var actions: Array[Dictionary] = []
	for id: String in Rival.ACTION_ORDER:
		var a: Dictionary = Rival.ACTIONS[id]
		actions.append({"id": id, "price": int(a.price), "problem": rival.action_problem(id, clock, money),
			"hours": ceili(rival.cooldown_left(id, clock))})
	var round_effects := func(list: Array[Dictionary]) -> Array:
		return list.map(func(e: Dictionary) -> Dictionary:
			return {"from": e.from, "value": roundi(e.value), "hours": ceili(e.hours)})
	return {"stage": rival.stage, "name": rival.name, "days_to_open": rival.days_to_open(day),
		"open_license": Rival.OPEN_LICENSE, "license": license_level,
		"you": roundi(you), "his": roundi(his), "lead": roundi(lead),
		"guest_share": roundi(Rival.guest_share(lead) * 100.0), "vip_share": roundi(Rival.vip_share(lead) * 100.0),
		"vip_gain": snappedf(rival.rollers(lead), 0.1),
		"parts": parts.map(func(p: Dictionary) -> Dictionary: return {"key": p.key, "value": roundi(p.value), "max": roundi(p.max)}),
		"you_effects": round_effects.call(rival.effects_of("you", clock)),
		"his_base": roundi(rival.base_power()), "his_max": roundi(Rival.MAX_POWER), "growth": roundi(Rival.GROWTH),
		"his_effects": round_effects.call(rival.effects_of("his", clock)),
		"plan": rival.plan.duplicate(true), "weekday": (day - 1) % WEEK_DAYS + 1,
		"actions": actions, "week_lead": roundi(rival.week_lead()), "streak": rival.streak,
		"wins_needed": Rival.BUYOUT_WINS, "buy_problem": rival.buy_problem(license_level, money),
		"buy_price": Rival.BUYOUT_PRICE, "buy_license": Rival.BUYOUT_LICENSE,
		"buy_weeks": Rival.BUYOUT_WEEKS, "weeks_open": rival.weeks_open,
		"bought_rollers": roundi(Rival.BOUGHT_ROLLERS), "bought_attract": Rival.BOUGHT_ATTRACT}


## Hours since the game began: when guests away at the lots come back.
func _resort_clock() -> float:
	return (day - 1) * 24.0 + hour()


## Where guest `v` stops by on his way home (see Resort.stop()).
func resort_stop(v: Visitor) -> Dictionary:
	return resort.stop(v.kind, v.wallet, v.mood, hour(), _resort_clock())


## From the casino's door to the lot's: over the crossing, along the far sidewalk.
func resort_way(lot: String) -> PackedVector3Array:
	var r := _lot_rect(lot)
	var door := _door_middle()
	var far := H + Resort.LOT_ROW - 1.2
	return PackedVector3Array([Vector3(door, 0, H + 2.8), Vector3(door, 0, far),
		Vector3(r.get_center().x, 0, far), Vector3(r.get_center().x, 0, r.position.y + 0.3)])


## He got there: the money goes in, and he is off the floor until he comes back.
func visitor_checked_in(v: Visitor, s: Dictionary) -> void:
	v.wallet -= int(s.pay)
	money += int(s.pay)
	today.resort += int(s.pay)
	resort.check_in(s)


## Those whose meal or night is over walk back in, one at a time, if there is room.
func _guests_back_from_resort() -> void:
	if not GuestFlow.room_for_one_more(visitors.size(), guest_room()):
		return
	var s := resort.next_back(_resort_clock())
	if s.is_empty():
		return
	var way := resort_way(s.lot)
	way.reverse()
	var v := _spawn_visitor(s.kind, way[0], true)
	v.come_back(s, way.slice(1, way.size()))


## Why a tournament can't be announced now (a translated text), "" if it can.
func _tournament_block() -> String:
	var reason := tournament.block_reason(current_week())
	if reason == "HUD_TOURNAMENT_BOOKED":
		return tr(reason) % Tournament.HOUR
	return tr(reason) if reason != "" else ""


## Announces this week's tournament: it starts at once in the evening, otherwise at Tournament.HOUR.
func book_tournament() -> void:
	if _tournament_block() != "":
		return
	if tournament.book(current_week(), hour()):
		_start_tournament()
	else:
		_hud.notify("tournament", Hud.GOLD, "item:card_table", tr("EVT_TOURNAMENT_BOOKED_TITLE"),
			tr("EVT_TOURNAMENT_BOOKED") % Tournament.HOUR)
	_refresh_info()


func _update_tournament(delta: float) -> void:
	match tournament.tick(delta, hour()):
		"start":
			_start_tournament()
		"end":
			_end_tournament()


## Card tables that have a dealer.
func _card_tables() -> Array[Placeable]:
	return objects.filter(func(o: Placeable) -> bool: return o.def.has("game") and o.def.game.type == "cards" and o.dealer > 0)


func _start_tournament() -> void:
	# The card tables may have been sold since it was announced.
	if _card_tables().is_empty():
		tournament.cancel()
		_hud.notify("tournament", Hud.RED, "item:card_table", tr("EVT_TOURNAMENT_CANCELLED_TITLE"), tr("EVT_TOURNAMENT_CANCELLED"))
		return
	tournament.start(Tournament.HOURS / 24.0 * DAY_LENGTH)
	audio.play("shuffle", _card_tables()[0].position)
	for o in _card_tables():
		_set_tournament_tag(o, true)
	_hud.notify("tournament", Hud.GOLD, "item:card_table", tr("EVT_TOURNAMENT_TITLE"),
		tr("EVT_TOURNAMENT") % Hud.money_str(Tournament.BUYIN), "", 4.5)
	_refresh_info()


## Players at a card table during the tournament pay the buy-in once.
func _tournament_entry(v: Visitor) -> void:
	if v.kind == "inspector" or not tournament.can_join(v, v.wallet):
		return
	v.wallet -= Tournament.BUYIN
	v.spent_total += Tournament.BUYIN
	money += Tournament.BUYIN
	today.fees += Tournament.BUYIN
	tournament.join(v)
	v.add_mood(8.0)


## The prize goes to one of the players still here; the casino keeps the rake (and
## the whole pool when everybody has left).
func _end_tournament() -> void:
	for o in _card_tables():
		_set_tournament_tag(o, false)
	var present := tournament.players.filter(func(v: Variant) -> bool: return is_instance_valid(v) and not (v as Visitor).leaving)
	var r := tournament.finish(present)
	today.tournaments += 1
	if r.winner != null:
		var winner := r.winner as Visitor
		money -= r.prize
		today.payouts += r.prize
		winner.wallet += r.prize
		winner.won_total += r.prize
		float_text(winner.global_position + Vector3.UP * 2.3, tr("FLOAT_WIN") % Hud.money_str(r.prize), Hud.GOLD, 52)
	change_reputation(r.reputation)
	_hud.notify("tournament_end", Hud.GREEN, "item:card_table", tr("EVT_TOURNAMENT_END_TITLE"), "", "", 5.0,
		[["guests", str(r.players)], ["coin", "+" + Hud.money_short(r.pool - r.prize), Hud.GREEN],
			["trophy", Hud.money_short(r.prize)], ["medal", "+" + String.num(r.reputation, 1), Hud.GREEN]])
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
		counts[o.id] = counts.get(o.id, 0) + 1
		if o.def.has("game") and o.def.game.type not in Catalog.SERVICES:
			profit += o.profit
		upkeep += object_upkeep(o)
		if o.removable:
			refund += sell_price(o)
	var lines: Array[String] = []
	lines.append(tr("INFO_PROFIT") % Hud.money_str(profit))
	lines.append(tr("HUD_UPKEEP") % upkeep)
	lines.append(tr("INFO_GROUP_HINT"))
	_hud.show_info(tr("INFO_GROUP") % _group.size(), "\n".join(lines), refund if refund > 0 else -1, true)
	_hud.set_info_group(counts)
	_hud.set_info_dealer(-1)
	_hud.set_info_tournament("", false)
	var plan := _group_upgrade_plan()
	_hud.set_info_upgrade(_group_upgrade_text(plan), not plan.pick.is_empty())


func _theme_name(theme: String) -> String:
	for t in Catalog.THEMES:
		if t[0] == theme:
			return t[1]
	return ""


# --- utils -------------------------------------------------------------------

func _spawn_asset(asset: String, pos: Vector3, yaw := 0.0, parent: Node = self) -> Node3D:
	return Props.spawn_asset(parent, asset, pos, yaw)


