class_name Hud
extends CanvasLayer
## All 2D UI, built in code: stats bar, build menu with model previews,
## info panel, notification cards and the pause/settings menu. Texts are translation keys.

signal build_requested(item_id: String)
signal speed_requested(scale: float)
signal sell_selected_requested
signal move_selected_requested
signal menu_toggled(open: bool)
## "My casinos" page: go to casino `index`, or open a new one (see Empire).
signal casino_switch_requested(index: int)
signal casino_open_requested
## The radio switch was clicked: the next station, please.
signal radio_next
## A volume slider moved: bus ("Master", "Music", "SFX") and its volume 0..1.
signal volume_changed(bus: String, value: float)
## A banner that waits for a click opened or closed (Main pauses the game meanwhile).
signal modal_toggled(open: bool)
## The player finished the day break (report or "start day" button).
signal next_day_requested
## Hall panel (shown instead of the shop when a hall is selected).
signal hall_theme_chosen(theme: String)
signal hall_expand_pressed
signal hall_new_pressed
signal hall_sports_pressed
signal hall_panel_closed
signal rtp_change_requested(delta: float)
## Rate watch panel: back to the catalog rate / show this game (see set_rtp_watch()).
signal rtp_watch_reset(id: int)
signal rtp_watch_focus(id: int)
signal tournament_requested
## The selected game goes up a level (see Upgrades).
signal upgrade_requested
signal graphics_chosen(level: int)
## The ad campaign for the coming weeks ("" none, see Marketing).
signal ad_chosen(id: String)
## The rival window's answers (see Rival.ACTIONS) and buying him out.
signal rival_action(id: String)
signal rival_buy_requested
## A decision card was answered: `yes` is its first button.
signal decision_made(id: int, yes: bool)
## Info panel of a table: hire a dealer of this level (0 = none).
signal dealer_requested(level: int)
## Pause menu: save to a slot, load a slot, start a new game in a slot, save and quit.
signal save_requested(slot: int)
signal load_requested(slot: int)
signal new_game_requested(slot: int)
signal quit_requested

const GOLD := Color(1.0, 0.8, 0.35)
const TEXT := Color(0.95, 0.92, 0.86)
const GREEN := Color(0.45, 1.0, 0.55)
const RED := Color(1.0, 0.42, 0.42)
const HINT := Color(0.72, 0.73, 0.78)
const THUMB_SIZE := Vector2i(96, 60)
## A game's picture in the info panel; the shop's thumbnail is this scaled down.
const ITEM_PICTURE_SIZE := Vector2i(480, 300)
const THEME_THUMB_SIZE := Vector2i(130, 78)
## Items shown in each theme's preview: [item id, position, yaw].
const THEME_PREVIEW_ITEMS := {
	"": [["slot_classic", Vector3(-0.4, 0, -0.5)], ["plant", Vector3(0.8, 0, -0.6)]],
	"vip": [["couch", Vector3(-0.3, 0, -1.0)], ["screen_column", Vector3(0.9, 0, -1.0)], ["armchair", Vector3(-1.0, 0, 0.3), PI * 0.5]],
	"retro": [["arcade_machine", Vector3(-0.8, 0, -0.6)], ["vending_machine", Vector3(0.9, 0, -1.0)], ["fortune_teller", Vector3(0.2, 0, -0.8)]],
	"oriental": [["gong", Vector3(-0.2, 0, -1.0)], ["bamboo", Vector3(0.9, 0, -1.0)], ["red_lantern", Vector3(-1.0, 0, 0.5), PI * 0.5]],
}
## Event cards (left column) and the hall opening banner.
const EVENT_WIDTH := 340.0
const EVENT_MAX := 5
const PORTRAIT_SIZE := Vector2i(96, 96)
const HALL_PICTURE_SIZE := Vector2i(320, 180)
## What a new license opens: picture size and tiles per row.
const UNLOCK_TILE := Vector2i(120, 75)
const UNLOCK_COLUMNS := 5
## Width of each of the week report's two columns.
const REPORT_COLUMN := 430
const BANNER_TIME := 2.0
const SLOTS_TITLES := {"save": "MENU_SAVE", "load": "MENU_LOAD", "new": "MENU_NEW_GAME"}
## Portraits for cards ("guest:<key>"): key, character model, animation pose.
const PORTRAITS := [["36", "36", "_Sad"], ["75", "75", "_Sad"], ["75:happy", "75", "_Happy"],
	["inspector", "1_Cashier", "_TalkGestureActive"], ["inspector:happy", "1_Cashier", "_Clap"],
	["security", "18_Security", "_Security_Call"], ["showgirl", "20_Showgirl", "_Happy"]]
## "How to play" page of the menu: columns of [section title, [[keys, action], ...]].
## All texts are translation keys; plain key names like "WASD" translate to themselves.
const HELP := [
	[
		["HELP_CAMERA", [["WASD", "HELP_CAM_MOVE"], ["Q / E", "HELP_CAM_ROTATE"], ["HELP_KEY_WHEEL", "HELP_CAM_ZOOM"],
			["HELP_KEY_DRAG_FLOOR", "HELP_CAM_PAN"]]],
		["HELP_OBJECTS", [["HELP_KEY_LMB", "HELP_OBJ_SELECT"], ["HELP_KEY_HOLD", "HELP_OBJ_DRAG"],
			["HELP_KEY_DOUBLE", "HELP_OBJ_PICK"], ["R", "HELP_OBJ_ROTATE"], ["M", "HELP_OBJ_MOVE"], ["X", "HELP_OBJ_SELL"],
			["HELP_KEY_SHIFT_DRAG", "HELP_OBJ_BOX"], ["HELP_KEY_SHIFT_CLICK", "HELP_OBJ_ADD"]]],
	],
	[
		["HELP_HALLS", [["HELP_KEY_CLICK_HALL", "HELP_HALL_PANEL"], ["HELP_KEY_CLICK_PLOT", "HELP_HALL_BUY"],
			["HELP_KEY_CLICK_RIVAL", "HELP_RIVAL"]]],
		["HELP_GAME", [["HELP_KEY_SPACE", "HELP_GAME_PAUSE"], ["1 / 2 / 3", "HELP_GAME_SPEED"], ["Esc", "HELP_GAME_MENU"],
			["F11", "HELP_GAME_FULLSCREEN"]]],
	],
]
## The dev speed field's range.
const DEV_SPEED_MIN := 1.0
const DEV_SPEED_MAX := 10.0
## Icons of license goals and weekly tasks (UiSkin.LINE_ICONS), by kind.
const GOAL_ICONS := {"profit": "trend", "halls": "building", "reputation": "medal", "theme": "palette",
	"tournament": "cards", "stars": "star", "tasks": "check", "clean": "shield"}
## Week report rows: icon by row key (the short name is the key + "_S", the full one is the tooltip).
const REPORT_ICONS := {"REPORT_BETS": "chip", "REPORT_PAYOUTS": "trophy", "REPORT_FEES": "atm", "REPORT_BAR": "glass", "REPORT_RESORT": "building",
	"REPORT_EXPENSES": "wrench", "REPORT_ADS": "megaphone", "REPORT_FINES": "gavel", "REPORT_CAUGHT": "cuffs",
	"REPORT_CHEAT_LOSS": "thief", "REPORT_COUNTER_LOSS": "cards", "REPORT_NET": "trend", "REPORT_GUESTS": "guests",
	"REPORT_LOST": "door", "REPORT_REP": "medal", "REPORT_STARS": "star", "REPORT_REWARDS": "gift",
	"REPORT_PASSIVE": "bank", "REPORT_MOOD": "smile", "REPORT_RIG": "warning", "REPORT_RIVAL": "swords"}
## Hall themes' icons on shop items (UiSkin.LINE_ICONS).
const THEME_ICONS := {"vip": "crown", "retro": "joystick", "oriental": "lantern"}
const TASK_ICONS := {"guests": "guests", "profit": "trend", "high_rollers": "crown", "caught": "cuffs", "bar": "glass",
	"sports": "ball", "tournament": "cards"}
## Seconds before the week report closes by itself when "auto next week" is on.
const AUTO_NEXT_DAY_DELAY := 5.0
## The look (colors, fonts, frames) is UiSkin's; the palette is the "ui_theme" setting.

var _money: Label
var _day: Label
var _clock: Label
## Today's event in the top bar (hidden on ordinary days); its tooltip explains it.
var _event_chip: PanelContainer
var _event_label: Label
var _visitors: Label
var _rep: Label
var _appeal: Label  # appeal has its own tooltip: what brings guests
var _stars: StarRow
var _today: Label
var _week_net: Label  # beside today's: one bad day of a good week isn't a loss
var _hint: Label
var _bottom_bar: Control
## License panel above the shop, bottom right: level and goals for the next one.
var _license_panel: PanelContainer
var _license_title: Label
var _license_next: Label
var _license_rows: VBoxContainer
var _tasks_title: Label  # this week's tasks, under the license goals
var _license_casino: Button  # "Open a second casino" once the license allows it
var _task_rows: VBoxContainer
var _license_level := 0  # level the shop and the panel were last laid out for
var _items_row: HBoxContainer
var _category_buttons := {}
var _item_buttons := {}
var _speed_buttons := {}
var _radio: Button  # the casino radio: station name; a click switches it
var _radio_meter: RadioMeter  # what the radio button shows
var _radio_switched := false  # the player just switched: the next track gets a card
var _dev_speed: SpinBox  # dev mode only: any speed from DEV_SPEED_MIN to DEV_SPEED_MAX
var _shop_row: HBoxContainer
var _hall_row: HBoxContainer
var _hall_title: Label
var _hall_status: Label
var _hall_theme_buttons := {}  # theme id -> Button
var _hall_expand: Button
var _hall_new: Button
var _hall_sports: Button  # the plot's second button: a sportsbook instead of a hall
var _hall_close: Button
var _hall_data := {}
var _menu_button: Button
var _info: PanelContainer
var _info_title: Label
var _info_picture: TextureRect
var _info_group: GridContainer  # a selected group: picture and count per kind
var _info_group_counts := {}  # what it shows now
var _item_pictures := {}  # item id -> big picture (see _render_thumbnails())
var _info_body: Label
var _info_stats: GridContainer  # icon + number pairs, two to a row (see show_info())
var _info_sell: Button
var _info_move: Button
var _info_sell_price := 0
var _info_tournament: Button
var _info_upgrade: Button
var _select_box: Panel  # the box drawn while selecting with the mouse
var _info_dealer_row: VBoxContainer
var _info_dealer_buttons: Array[Button] = []
var _info_rtp_row: HBoxContainer
var _info_rtp: Label
var _rtp_button: Button
var _rtp_label: Label
var _rtp_up: Label
var _rtp_up_icon: TextureRect
var _rtp_down: Label
var _rtp_down_icon: TextureRect
var _rtp_panel: PanelContainer
var _rtp_title: Label
var _rtp_scroll: ScrollContainer
var _rtp_list: VBoxContainer
var _rtp_empty: Label
var _rtp_rows := []
var _events: VBoxContainer
## Notification key -> its card (see notify()).
var _cards := {}
## Decision cards waiting for the player: id -> card parts (see show_decision()).
var _decisions := {}
## The "no free seats" card while it is shown: {slot, card, count, ...}, see notify_guest_lost().
var _banner: Control
var _banner_tween: Tween
var _banner_modal := false  # the banner waits for a click (see _open_banner)
## Rendered guest faces by character model id, and the hall picture for hall events.
var _portraits := {}
var _hall_picture: Texture2D
var _menu: ColorRect
var _menu_title: Label
var _menu_main: VBoxContainer
var _menu_settings: VBoxContainer
var _menu_help: VBoxContainer
var _menu_history: VBoxContainer
var _menu_credits: VBoxContainer  # authors and licenses (Credits)
var _credits_text: RichTextLabel
var _credits_button: Button
## "My casinos" in the license panel: one row per casino (go there), then "open another".
var _casino_title: Label
var _casino_rows: VBoxContainer
## The rival in the license panel: who leads and by how much, the button to his window.
var _rival_box: VBoxContainer
var _rival_title: Label
var _rival_tug: HBoxContainer
var _rival_you: Label
var _rival_bar: ProgressBar
var _rival_his: Label
var _rival_status: Label
var _rival_open_button: Button
## The rival window (Rival): what each side's power is made of, his moves, your answers.
var _rival_window: Control
var _rival_body: VBoxContainer
var _rival_shown := {}  # the data the window was last filled with
var _report_rival: VBoxContainer  # the week report's rival lines
var _casinos_key := ""  # the data the rows were built from (rebuilt only when it changes)
var _credits_back_button: Button
var _history_button: Button
var _history_back_button: Button
var _history_records: GridContainer
var _history_empty: Label
var _history_profit_title: Label
var _history_rep_title: Label
var _profit_chart: WeekChart
var _rep_chart: WeekChart
var _history: Array[Dictionary] = []
var _records := {}
var _help_grid: HBoxContainer
var _help_button: Button
var _help_back_button: Button
var _resume_button: Button
var _settings_button: Button
var _quit_button: Button
var _save_button: Button
var _load_button: Button
var _new_game_button: Button
## Save slots page, opened by Save, Load and New game ("save" | "load" | "new").
var _menu_slots: VBoxContainer
var _slot_buttons: Array[Button] = []
var _slots_back_button: Button
var _slots_mode := ""
var _slot_armed := 0  # an occupied slot clicked once, waiting for a second click to overwrite
var _back_button: Button
var _language_label: Label
var _language_option: OptionButton
var _theme_label: Label
var _volume_labels := {}  # bus -> Label
var _volume_values := {}  # bus -> Label with the percent
var _theme_option: OptionButton
var _graphics_label: Label
var _graphics_option: OptionButton
var _report: ColorRect
var _report_title: Label
var _report_saved: Label  # where the weekly autosave went
var _report_rows: GridContainer
var _report_tip: Label
## Next week's events, see Main.week_events.
var _report_forecast: VBoxContainer
var _report_tasks: VBoxContainer  # the week's tasks, done or not
var _report_ads: VBoxContainer  # advertising for the next weeks
var _report_next: Button
var _report_stay: Button
var _start_day_button: Button
var _next_week := 0
var _report_auto: CheckBox
var _auto_week_toggle: CheckButton  # the same setting in the menu's settings page
var _report_data := {}
var _report_deadline_ms := 0  # 0 when the report waits for the player
var _root: Control
var _skin := UiSkin.DEFAULT  # palette id
var _category := "game"
var _mode := ""
var _place_problem := ""  # see set_place_problem
var _mode_item := ""
var _mode_count := 0
var _stats := {}
var _title_font: Font


## Money in a few characters for tight spots: $950, $42.5k, $1.2M.
static func money_short(n: int) -> String:
	var a := absi(n)
	var sign := "-" if n < 0 else ""
	if a < 1000:
		return sign + "$%d" % a
	if a < 1_000_000:
		return sign + ("$%.1fk" % (a / 1000.0) if a < 100_000 else "$%dk" % (a / 1000)).replace(".0k", "k")
	return sign + ("$%.1fM" % (a / 1_000_000.0)).replace(".0M", "M")


static func money_str(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = " " + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + "$" + s + out


func _ready() -> void:
	var root := Control.new()
	_root = root
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skin = Settings.get_value("ui_theme", UiSkin.DEFAULT)
	_title_font = UiSkin.title_font()
	root.theme = UiSkin.make(_skin)
	# All texts are translated by hand in _retranslate().
	root.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(root)
	_build_top_bar(root)
	_build_bottom_bar(root)
	# Built after the license panel: the info panel of a table is tall and goes over it.
	_build_license_panel(root)
	_build_info_panel(root)
	_build_rtp_watch(root)
	_select_box = Panel.new()
	var box_style := StyleBoxFlat.new()
	box_style.bg_color = Color(GOLD, 0.12)
	box_style.border_color = Color(GOLD, 0.9)
	box_style.set_border_width_all(1)
	_select_box.add_theme_stylebox_override("panel", box_style)
	_select_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_select_box.visible = false
	root.add_child(_select_box)

	_events = VBoxContainer.new()
	_events.position = Vector2(12, 68)
	_events.custom_minimum_size.x = EVENT_WIDTH
	_events.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_events.add_theme_constant_override("separation", 8)
	root.add_child(_events)

	_build_rival_window(root)
	_build_day_report(root)
	_build_menu(root)
	_select_category("game")
	set_speed(1.0)
	_retranslate()
	_render_thumbnails()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_retranslate()


# --- public API --------------------------------------------------------------

func update_stats(s: Dictionary) -> void:
	_stats = s
	_money.text = money_str(s.money)
	_money.add_theme_color_override("font_color", GOLD if s.money >= 0 else RED)
	_day.text = tr("HUD_DAY_SHORT") % [s.week, tr("WEEKDAY_%d" % s.week_day)]
	_tip(_day, tr("TIP_DAY") % [s.week, tr("WEEKDAY_FULL_%d" % s.week_day)])
	_clock.text = s.clock
	_tip(_clock, tr("TIP_CLOCK"))
	_event_chip.visible = s.event != ""
	if s.event != "":
		var accent := DayEvents.color(s.event)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(accent, 0.18)
		sb.border_color = accent
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(12)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 2
		sb.content_margin_bottom = 3
		_event_chip.add_theme_stylebox_override("panel", sb)
		_event_label.text = tr("EVENT_" + String(s.event).to_upper())
		_event_label.add_theme_color_override("font_color", accent)
		_event_chip.tooltip_text = tr("EVENT_%s_DESC" % String(s.event).to_upper())
	_visitors.text = "%d / %d" % [s.visitors, s.capacity]
	var guests_tip := tr("HUD_GUESTS") % [s.visitors, s.capacity] + "\n" + tr("TIP_GUESTS")
	if int(s.get("rival_room", 0)) > 0:
		guests_tip += "\n" + tr("TIP_GUESTS_RIVAL") % int(s.rival_room)
	_tip(_visitors, guests_tip)
	_rep.text = str(roundi(s.reputation))
	_appeal.text = str(s.attraction)
	_tip(_appeal, tr("HUD_APPEAL_TOP") % s.attraction + "\n" + tr("APPEAL_TIP"))
	_stars.count = s.stars
	_stars.tooltip_text = s.stars_tip
	_stars.queue_redraw()
	_tip(_rep, tr("HUD_REP") % roundi(s.reputation) + "\n"
		+ (tr("REP_TIP") % s.mood if s.mood >= 0 else tr("REP_TIP_NONE")) + "\n" + tr("REP_CAP_TIP") % roundi(s.rep_cap))
	var net: int = s.today_net
	_today.text = ("+" if net >= 0 else "") + money_str(net)
	var week_net: int = s.week_net
	var week_text := ("+" if week_net >= 0 else "") + money_str(week_net)
	_week_net.text = tr("HUD_WEEK_SHORT") % week_text
	_week_net.add_theme_color_override("font_color", GREEN.darkened(0.25) if week_net >= 0 else RED.darkened(0.25))
	_tip(_today, tr("HUD_TODAY") % _today.text + "\n" + tr("TIP_TODAY") + "\n" + tr("HUD_WEEK_NET") % week_text)
	_today.add_theme_color_override("font_color", GREEN if net >= 0 else RED)
	_update_rival(s.get("rival", {}))
	_update_license_panel(s.license, s.goals)
	for item_id: String in _item_buttons:
		var b: Button = _item_buttons[item_id]
		b.disabled = Catalog.ITEMS[item_id].price > s.money and not (_mode == "build" and item_id == _mode_item)
	if not _hall_data.is_empty():
		_update_hall_buttons()


## Replaces the shop with the panel of a selected hall. data: see Main._hall_panel_data.
func show_hall_panel(data: Dictionary) -> void:
	_hall_data = data
	_shop_row.visible = false
	_hall_row.visible = true
	_fill_hall_panel()


func hide_hall_panel() -> void:
	_hall_data = {}
	_shop_row.visible = true
	_hall_row.visible = false


func _fill_hall_panel() -> void:
	var d := _hall_data
	_hall_title.text = "%s  ·  %d×%d m" % [d.title, d.size.x, d.size.y]
	_hall_title.tooltip_text = tr("HALL_MAX_SIZE") % [d.max_size.x, d.max_size.y]
	_hall_title.mouse_filter = Control.MOUSE_FILTER_PASS
	_hall_close.text = tr("HUD_CLOSE")
	# The plot of the next hall: only the buy button.
	var plot: bool = d.get("plot", false)
	var sports: bool = d.get("sports", false)
	for b: Button in _hall_theme_buttons.values():
		b.visible = not plot and not sports
	_hall_sports.visible = plot and d.has("sports_price") and not d.get("sports_built", true)
	if _hall_sports.visible:
		_hall_sports.text = "%s\n%s" % [tr("PLOT_BUY_SPORTS"), money_str(d.sports_price)]
		if d.get("sports_locked", 0) > 0:
			_hall_sports.text = "%s\n%s" % [tr("PLOT_BUY_SPORTS"), tr("LICENSE_N") % d.sports_locked]
	_hall_expand.visible = not plot
	_hall_new.visible = plot
	if plot:
		# A staff room brings its own status line and button (and hides it once built).
		_hall_status.text = d.get("status", tr("PLOT_STATUS") % d.get("hall_number", 0) + "\n" \
			+ tr("HALL_MAX_SIZE") % [d.max_size.x, d.max_size.y])
		_hall_status.add_theme_color_override("font_color", HINT)
		_hall_new.visible = d.get("can_buy", true)
		_hall_new.text = "%s\n%s" % [d.get("buy", tr("PLOT_BUY")), money_str(d.price)]
		if d.locked > 0:
			_hall_new.text = tr("EVT_LOCKED_TITLE") % d.locked
		_update_hall_buttons()
		return
	if sports:
		_hall_status.text = d.status
		_hall_status.add_theme_color_override("font_color", HINT)
	elif d.theme == "":
		_hall_status.text = tr("HALL_STATUS_NONE")
		_hall_status.add_theme_color_override("font_color", HINT)
	else:
		_hall_status.text = tr("HALL_STATUS") % [d.theme_name, d.items, d.need] + "\n" \
			+ tr("HALL_BONUS_ON" if d.active else "HALL_BONUS_OFF")
		_hall_status.add_theme_color_override("font_color", GREEN if d.active else Color(1, 0.6, 0.4))
	for t: Dictionary in d.themes:
		var b: Button = _hall_theme_buttons[t.id]
		b.set_pressed_no_signal(t.current)
		var price: String = tr("THEME_CURRENT") if t.current else tr("LICENSE_N") % t.locked if t.locked > 0 else money_str(t.price)
		b.text = "%s\n%s\n%s" % [t.name, t.desc, price]
	var expand_line: String = money_str(d.expand_price) if d.can_expand else tr("HALL_MAX_SIZE") % [d.max_size.x, d.max_size.y]
	_hall_expand.text = "%s\n%s" % [tr("HALL_EXPAND"), expand_line]
	_update_hall_buttons()


func _update_hall_buttons() -> void:
	var d := _hall_data
	var cash: int = _stats.get("money", 0)
	if d.get("plot", false):
		_hall_new.disabled = d.price > cash or d.locked > 0
		_hall_sports.disabled = d.get("sports_price", 0) > cash or d.get("sports_locked", 0) > 0
		return
	for t: Dictionary in d.themes:
		(_hall_theme_buttons[t.id] as Button).disabled = not t.current and (t.price > cash or t.locked > 0)
	_hall_expand.disabled = not d.can_expand or d.expand_price > cash


## mode: "" | "build" | "move" | "drag" | "move_pick" | "sell"
## `count`: how many objects are carried in the "group" mode.
func set_mode(mode: String, item_id: String, count := 0) -> void:
	_mode = mode
	_mode_item = item_id
	_mode_count = count
	for k: String in _item_buttons:
		(_item_buttons[k] as Button).set_pressed_no_signal(mode == "build" and k == item_id)
	_update_hint()


func set_speed(scale: float) -> void:
	for k: float in _speed_buttons:
		(_speed_buttons[k] as Button).set_pressed_no_signal(is_equal_approx(k, scale))
	if _dev_speed and scale > 0.0:
		_dev_speed.set_value_no_signal(clampf(scale, DEV_SPEED_MIN, DEV_SPEED_MAX))


## sell_price < 0 hides the sell button; can_move=false hides the move button.
## rtp < 0 hides the payout rate controls (items that aren't games).
## `stats`: [[icon, value, tooltip, color?], ...] shown as icon + number, two a row,
## above the `body` text (the description and warnings).
func show_info(title: String, body: String, sell_price: int, can_move := true, rtp := -1.0, legal_rtp := 0.0,
		stats: Array = []) -> void:
	_info.visible = true
	_info_picture.visible = false
	_info_group.visible = false
	for n in _info_stats.get_children():
		n.free()
	_info_stats.visible = not stats.is_empty()
	for st: Array in stats:
		var l := _icon_label(_info_stats, st[0], 16, st[3] if st.size() > 3 else TEXT, 18)
		l.text = st[1]
		_tip(l, st[2])
	_info_rtp_row.visible = rtp >= 0.0
	if rtp >= 0.0:
		_info_rtp.text = tr("INFO_RTP") % roundi(rtp * 100)
		_info_rtp.add_theme_color_override("font_color", RED if rtp < legal_rtp - 0.001 else GOLD)
	_info_move.visible = can_move
	_info_title.text = title
	_info_body.text = body
	_info_body.visible = body != ""
	_info_sell_price = sell_price
	_info_sell.visible = sell_price >= 0
	_info_sell.text = tr("HUD_SELL_FOR") % money_str(maxi(sell_price, 0))


## Shows the picture of a game in the info panel (show_info() hides it again); `tip`
## is its description. Nothing yet while the pictures are still being rendered.
func set_info_picture(item_id: String, tip: String) -> void:
	_info_picture.texture = _item_pictures.get(item_id)
	_info_picture.visible = _info_picture.texture != null
	_info_picture.tooltip_text = tip


## What a selected group is made of: item id -> how many, as pictures with counts
## (by name for an item with no picture). show_info() hides it again.
func set_info_group(counts: Dictionary) -> void:
	_info_group.visible = true
	# Refreshed several times a second: rebuilt only when the group changed.
	if counts == _info_group_counts:
		return
	_info_group_counts = counts
	for n in _info_group.get_children():
		n.free()
	for id: String in counts:
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		box.mouse_filter = Control.MOUSE_FILTER_PASS
		box.tooltip_text = tr(Catalog.ITEMS[id].name)
		_info_group.add_child(box)
		var count := "×%d" % counts[id]
		if _item_pictures.has(id):
			var pic := TextureRect.new()
			pic.custom_minimum_size = Vector2(72, 54)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.mouse_filter = Control.MOUSE_FILTER_PASS
			pic.texture = _item_pictures[id]
			box.add_child(pic)
		else:
			count = "%s %s" % [tr(Catalog.ITEMS[id].name), count]
		var l := _label(box, 16, TEXT)
		l.text = count


## Dealer choice of a table: `level` is the hired one, -1 hides the row.
func set_info_dealer(level: int) -> void:
	_info_dealer_row.visible = level >= 0
	if level < 0:
		return
	(_info_dealer_row.get_node("Title") as Label).text = tr("INFO_DEALER")
	for i in 3:
		var b := _info_dealer_buttons[i]
		var key: String = ["NONE", "NOVICE", "PRO"][i]
		b.text = tr("DEALER_" + key) if i == 0 else "%s\n%s" % [tr("DEALER_" + key), tr("DEALER_WAGE") % money_str(Main.DEALER_WAGE[i])]
		b.tooltip_text = tr("DEALER_TIP_" + key)
		b.set_pressed_no_signal(i == level)


## The selection box in screen pixels; an empty rect hides it.
func show_select_box(r: Rect2) -> void:
	_select_box.visible = r.has_area()
	if _select_box.visible:
		# Mouse and unprojected points are already in the UI's (stretched) coordinates.
		_select_box.position = r.position
		_select_box.size = r.size


## The card table's "hold a tournament" button: `text` is its label or why it is
## unavailable; an empty text hides it.
func set_info_tournament(text: String, enabled: bool) -> void:
	_info_tournament.visible = text != ""
	_info_tournament.text = text
	_info_tournament.disabled = not enabled


## The upgrade button of the info panel: hidden with "", greyed out when not `enabled`
## (a click still explains why: no license or no money).
func set_info_upgrade(text: String, enabled: bool) -> void:
	_info_upgrade.visible = text != ""
	_info_upgrade.text = text
	_info_upgrade.modulate = Color.WHITE if enabled else Color(1, 1, 1, 0.55)


func hide_info() -> void:
	_info.visible = false


## Card notification in the left column. `picture` is a picture spec (see
## _picture_texture() and _picture_glyph()). A repeat of the same `key` while its
## card is shown updates that card and counts up its badge instead of adding one.
## `chips`: [[icon, text, color?], ...] shown as a row of icons with numbers under the
## title (instead of sentences: money, reputation, guests...).
func notify(key: String, accent: Color, picture: String, title: String, body: String, hint := "", duration := 3.0,
		chips: Array = []) -> Dictionary:
	var c: Dictionary = _cards.get(key, {})
	if c.is_empty() or not is_instance_valid(c.slot) or c.closing:
		c = _event_card(accent, picture, duration)
		c.count = 0
		_cards[key] = c
	else:
		_restart_event(c)
		_pop(c.badge)
		var pic := c.picture as TextureRect
		if pic and _picture_texture(picture):
			pic.texture = _picture_texture(picture)
	c.count += 1
	(c.title as Label).text = title
	(c.body as Label).text = body
	(c.body as Label).visible = body != ""
	(c.hint as Label).text = hint
	(c.hint as Label).visible = hint != ""
	_fill_chips(c.chips, chips)
	(c.badge as Control).visible = c.count > 1
	(c.badge.get_child(0) as Label).text = "×%d" % c.count
	return c


## Icon + number pairs on a card (see notify()).
func _fill_chips(row: HBoxContainer, chips: Array) -> void:
	for n in row.get_children():
		n.free()
	row.visible = not chips.is_empty()
	for ch: Array in chips:
		var color: Color = ch[2] if ch.size() > 2 else TEXT
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 4)
		pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pair)
		pair.add_child(_icon(ch[0], 18, color))
		var l := _label(pair, 16, color)
		l.text = ch[1]


## A guest left without a free seat. While the card is shown, further losses
## update it (counter, total reputation loss) instead of adding new cards.
func notify_guest_lost(model_id: String, rep_loss: float) -> void:
	var c := notify("no_seat", RED, "guest:" + model_id, tr("EVT_NO_SEAT_TITLE"), "", "-", 4.5)
	c.rep = c.get("rep", 0.0) + rep_loss
	(c.body as Label).visible = false
	(c.hint as Label).visible = false
	_fill_chips(c.chips, [["guests", "×%d" % c.count], ["medal", "-" + String.num(c.rep, 1), RED]])


## A new hall was bought: a banner in the middle of the screen.
## `sports`: the hall is the sportsbook (its own title and hint).
func notify_hall_opened(number: int, area: int, rent: int, sports := false) -> void:
	var box := _open_banner(GOLD, true)
	var caption := _label(box, 15, GOLD)
	caption.text = tr("EVT_GRAND_OPENING")
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_constant_override("outline_size", 0)
	var title := _label(box, 34, Color.WHITE)
	title.add_theme_font_override("font", UiSkin.show_font())
	title.add_theme_constant_override("outline_size", 10)
	title.text = tr("EVT_SPORTS_OPEN_TITLE") + "!" if sports else tr("EVT_HALL_OPENED") % number
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_rounded_picture(_hall_picture, Vector2(HALL_PICTURE_SIZE), 10, GOLD))
	var stats := _label(box, 17, TEXT)
	stats.text = tr("EVT_HALL_STATS") % [area, money_str(rent)]
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint := _label(box, 14, HINT)
	hint.text = tr("EVT_SPORTS_OPEN") if sports else tr("EVT_HALL_OPENED_HINT")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## A day with an event begins: weekday, event name and what it does.
func notify_day_event(weekday: int, id: String) -> void:
	var accent := DayEvents.color(id)
	var box := _open_banner(accent, false)
	var caption := _label(box, 15, accent)
	caption.text = tr("WEEKDAY_FULL_%d" % weekday).to_upper()
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_constant_override("outline_size", 0)
	var title := _label(box, 30, Color.WHITE)
	title.add_theme_font_override("font", UiSkin.show_font())
	title.add_theme_constant_override("outline_size", 10)
	title.text = tr("EVENT_" + id.to_upper())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var desc := _label(box, 17, TEXT)
	desc.text = tr("EVENT_%s_DESC" % id.to_upper())
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Framed panel in the middle of the screen that pops in, holds and fades;
## any click or Escape closes it. Returns the box for its contents.
## `modal`: the banner dims the screen and stays until a click (or Enter, Space,
## Escape) instead of fading by itself; the game pauses meanwhile (modal_toggled).
## A modal banner is never replaced by an ordinary one: that one is skipped.
func _open_banner(accent: Color, with_rays: bool, modal := false) -> VBoxContainer:
	var box := VBoxContainer.new()
	if is_instance_valid(_banner):
		if _banner_modal and not modal:
			return box  # not added anywhere; the caller fills it and it is dropped
		_close_banner_now()
	_banner_modal = modal
	if modal:
		modal_toggled.emit(true)
	var holder: Control = _root
	if modal:
		var dim := ColorRect.new()
		dim.color = Color(0, 0, 0, 0.55)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_STOP
		_root.add_child(dim)
		holder = dim
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT if modal else Control.PRESET_TOP_WIDE)
	if not modal:
		center.offset_top = 90
		center.custom_minimum_size.y = 460
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if modal:
		holder.add_child(center)
	else:
		_root.add_child(center)
	_banner = holder if modal else center
	if with_rays:
		var rays := Rays.new()
		rays.custom_minimum_size = Vector2(640, 640)
		rays.pivot_offset = rays.custom_minimum_size * 0.5
		rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center.add_child(rays)
		var spin := rays.create_tween().set_ignore_time_scale(true)
		if modal:
			spin.set_loops()
			spin.tween_property(rays, "rotation", TAU, 40.0).as_relative()
		else:
			spin.tween_property(rays, "rotation", 1.2, BANNER_TIME + 1.4)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiSkin.palette(_skin).panel, UiSkin.PANEL_ALPHA)
	sb.border_color = accent
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(16)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 14
	sb.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	# Pop in with a bounce, hold, then float up and fade.
	var banner := _banner
	banner.modulate.a = 0.0
	panel.resized.connect(func() -> void: panel.pivot_offset = panel.size * 0.5)
	panel.scale = Vector2(0.6, 0.6)
	var tw := banner.create_tween().set_ignore_time_scale(true)
	_banner_tween = tw
	tw.tween_property(banner, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(panel, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if modal:
		return box
	tw.tween_interval(BANNER_TIME)
	tw.tween_property(banner, "modulate:a", 0.0, 0.6)
	tw.parallel().tween_property(banner, "offset_top", banner.offset_top - 40, 0.6)
	tw.tween_callback(banner.queue_free)
	return box


## Quick fade-out of the banner (any click or Escape, see _input()).
func _dismiss_banner() -> void:
	_banner_tween.kill()
	var banner := _banner
	_banner = null
	_end_modal()
	var tw := banner.create_tween().set_ignore_time_scale(true)
	tw.tween_property(banner, "modulate:a", 0.0, 0.15)
	tw.tween_callback(banner.queue_free)


## Drops the banner at once (another one takes its place, or a report covers it).
func _close_banner_now() -> void:
	if is_instance_valid(_banner):
		_banner.queue_free()
	_banner = null
	_end_modal()


func _end_modal() -> void:
	if _banner_modal:
		_banner_modal = false
		modal_toggled.emit(false)


func _input(event: InputEvent) -> void:
	if not is_instance_valid(_banner):
		return
	var click := event as InputEventMouseButton
	var key := event as InputEventKey
	var close_key := key and key.pressed and not key.echo and key.physical_keycode in [KEY_ESCAPE, KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]
	if (click and click.pressed and click.button_index <= MOUSE_BUTTON_MIDDLE) or (key and close_key and (_banner_modal or key.physical_keycode == KEY_ESCAPE)):
		_dismiss_banner()
		get_viewport().set_input_as_handled()
	elif _banner_modal and (key or click):
		# Nothing else reaches the game under a modal banner (speed keys, the wheel).
		get_viewport().set_input_as_handled()


## A hall got bigger: a card with the new casino area and rent.
func notify_hall_expanded(number: int, area: int, rent: int) -> void:
	notify("hall_expanded", GOLD, "hall", tr("EVT_HALL_EXPANDED") % number, "", "", 3.5,
		[["building", tr("UNIT_M2") % area], ["wrench", tr("UNIT_PER_DAY") % money_short(rent)]])


## Card in the left column: picture, title, text and a hint line, with a bar
## running down until it hides. Returns its parts for updates.
func _event_card(accent: Color, picture: String, duration: float) -> Dictionary:
	# Make room by dropping the oldest card; decision cards stay until answered.
	var shown := _events.get_child_count()
	for old in _events.get_children():
		if shown < EVENT_MAX:
			break
		if old.has_meta("decision"):
			continue
		_events.remove_child(old)
		old.queue_free()
		shown -= 1
	# The card moves freely inside its slot (slide in); the slot takes its place in the column.
	var slot := Control.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_events.add_child(slot)
	var card := PanelContainer.new()
	card.custom_minimum_size.x = EVENT_WIDTH
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiSkin.palette(_skin).panel, UiSkin.PANEL_ALPHA)
	sb.border_color = accent
	sb.border_width_left = 5
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 8
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", sb)
	slot.add_child(card)
	card.resized.connect(func() -> void: slot.custom_minimum_size.y = card.size.y)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	var glyph := _picture_glyph(picture, accent)
	var wide := glyph == null and not picture.begins_with("guest:")
	var frame := _rounded_picture(_picture_texture(picture), Vector2(104, 60) if wide else Vector2(64, 64), 8 if wide else 32, accent)
	if glyph:
		frame.get_child(0).free()
		frame.add_child(glyph)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(frame)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 2)
	row.add_child(text)
	var title_label := _label(text, 17, accent)
	title_label.add_theme_font_override("font", _title_font)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 14)
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chips.visible = false
	text.add_child(chips)
	var body := _label(text, 14, TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var hint := _label(text, 13, HINT)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var bar := ColorRect.new()
	bar.color = Color(accent, 0.7)
	bar.custom_minimum_size.y = 3
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bar)

	# Counter in the top-right corner, used by merged cards.
	var badge := PanelContainer.new()
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = accent
	bsb.set_corner_radius_all(11)
	bsb.content_margin_left = 8
	bsb.content_margin_right = 8
	badge.add_theme_stylebox_override("panel", bsb)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var count := _label(badge, 15, Color.WHITE)
	count.add_theme_font_override("font", _title_font)
	badge.visible = false
	badge.position = Vector2(EVENT_WIDTH - 46, -8)
	badge.pivot_offset = Vector2(20, 11)
	slot.add_child(badge)

	var c := {"slot": slot, "card": card, "picture": frame.get_child(0), "spec": picture, "title": title_label,
		"body": body, "hint": hint, "chips": chips, "bar": bar, "badge": badge, "duration": duration, "closing": false, "tween": null}
	card.position.x = -EVENT_WIDTH - 20
	var tw := card.create_tween().set_ignore_time_scale(true)
	tw.tween_property(card, "position:x", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_restart_event(c)
	return c


## A card that stays until the player picks one of its two buttons; `hint` says
## what each choice leads to. The body can be updated live (update_decision()).
func show_decision(id: int, accent: Color, picture: String, title: String, body: String, hint: String,
		yes_text: String, no_text: String) -> void:
	var c := _event_card(accent, picture, 1e9)
	(c.tween as Tween).kill()
	(c.bar as Control).visible = false
	c.slot.set_meta("decision", true)
	(c.title as Label).text = title
	(c.body as Label).text = body
	(c.hint as Label).text = hint
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	(c.card as Control).get_child(0).add_child(row)
	for yes in [true, false]:
		var b := Button.new()
		b.text = yes_text if yes else no_text
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 36
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(func() -> void:
			close_decision(id)
			decision_made.emit(id, yes))
		row.add_child(b)
	_decisions[id] = c


func update_decision(id: int, body: String) -> void:
	if _decisions.has(id):
		(_decisions[id].body as Label).text = body


func close_decision(id: int) -> void:
	if not _decisions.has(id):
		return
	var c: Dictionary = _decisions[id]
	_decisions.erase(id)
	if not is_instance_valid(c.slot):
		return
	var slot := c.slot as Control
	slot.remove_meta("decision")
	var tw := slot.create_tween().set_ignore_time_scale(true)
	tw.tween_property(slot, "modulate:a", 0.0, 0.25)
	tw.tween_property(slot, "custom_minimum_size:y", 0.0, 0.2)
	tw.tween_callback(slot.queue_free)


## (Re)starts the countdown of an event card; when it runs out the card fades and its slot collapses.
func _restart_event(c: Dictionary) -> void:
	if c.tween:
		(c.tween as Tween).kill()
	var bar := c.bar as Control
	var slot := c.slot as Control
	bar.scale.x = 1.0
	slot.modulate.a = 1.0
	var tw := slot.create_tween().set_ignore_time_scale(true)
	tw.tween_property(bar, "scale:x", 0.0, c.duration)
	tw.tween_callback(func() -> void: c.closing = true)
	tw.tween_property(slot, "modulate:a", 0.0, 0.4)
	tw.tween_property(slot, "custom_minimum_size:y", 0.0, 0.25)
	tw.tween_callback(slot.queue_free)
	c.tween = tw


func _pop(node: Control) -> void:
	node.scale = Vector2(1.35, 1.35)
	node.create_tween().set_ignore_time_scale(true).tween_property(node, "scale", Vector2.ONE, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A picture clipped to a rounded frame with an accent border.
func _rounded_picture(texture: Texture2D, picture_size: Vector2, radius: int, accent: Color) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var sb := StyleBoxFlat.new()
	sb.bg_color = accent.darkened(0.72)
	sb.border_color = accent
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	frame.add_theme_stylebox_override("panel", sb)
	var pic := TextureRect.new()
	pic.texture = texture
	pic.custom_minimum_size = picture_size
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(pic)
	return frame


## Picture of a card: "hall", "guest:<portrait>", "item:<id>", "theme:<id>" or "icon:<line icon>";
## null while it is not rendered yet (see _render_thumbnails()) or for drawn icons.
func _picture_texture(spec: String) -> Texture2D:
	var kind := spec.get_slice(":", 0)
	var id := spec.trim_prefix(kind + ":")
	match kind:
		"hall":
			return _hall_picture
		"guest":
			return _portraits.get(id)
		"item":
			return (_item_buttons[id] as Button).icon if _item_buttons.has(id) else _hall_picture
		"theme":
			return (_hall_theme_buttons[id] as Button).icon if _hall_theme_buttons.has(id) else _hall_picture
		"stars":
			return Props.stars_texture(int(id), Upgrades.COLORS[int(id)])
		"icon":
			return UiSkin.line_icon(id, GOLD, 60)
	return null


## Drawn icon of a card: "coin", "day:<weekday>" or "record" (spinning; "record:off"
## stands still); null for pictures.
func _picture_glyph(spec: String, accent: Color) -> Glyph:
	var kind := spec.get_slice(":", 0)
	if kind not in ["coin", "day", "record"]:
		return null
	var g := Glyph.new()
	g.kind = kind
	g.color = accent
	g.font = _title_font
	g.spin = kind == "record" and spec != "record:off"
	if kind == "day":
		g.text = tr("WEEKDAY_" + spec.get_slice(":", 1))
	g.custom_minimum_size = Vector2(64, 64)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


func _dot(color: Color, diameter: int) -> Control:
	var dot := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(diameter)
	dot.add_theme_stylebox_override("panel", sb)
	dot.custom_minimum_size = Vector2(diameter, diameter)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return dot


## One measure per finished week: bars from a zero line (`signed`, green up, red down)
## or a line with points. The hovered week shows its value in a tooltip.
class WeekChart extends Control:
	const MAX_WEEKS := 26
	const PAD := Vector2(64, 22)  # room for value labels (left) and week labels (bottom)
	var signed := false
	var _weeks: Array[int] = []
	var _values: Array[float] = []
	var _lo := 0.0
	var _hi := 1.0
	var _week_word := ""
	var _fmt: Callable

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func set_data(weeks: Array[int], values: Array[float], week_word: String, fmt: Callable, lo := INF, hi := -INF) -> void:
		_weeks = weeks
		_values = values
		_week_word = week_word
		_fmt = fmt
		queue_redraw()
		if values.is_empty():
			return
		_lo = minf(0.0, values.min()) if lo == INF else lo
		_hi = maxf(0.0, values.max()) if hi == -INF else hi
		if is_equal_approx(_lo, _hi):
			_hi = _lo + 1.0
		queue_redraw()

	func _plot() -> Rect2:
		return Rect2(Vector2(PAD.x, 6), size - Vector2(PAD.x + 8, PAD.y + 6))

	func _y(v: float) -> float:
		var p := _plot()
		return p.end.y - (v - _lo) / (_hi - _lo) * p.size.y

	func _slot() -> float:
		return _plot().size.x / maxf(_values.size(), 1)

	func _draw() -> void:
		if _values.is_empty():
			return
		var font := get_theme_default_font()
		var p := _plot()
		var axis := Color(1, 1, 1, 0.18)
		var ink := Color(0.72, 0.73, 0.78)
		# Recessive frame: the zero (or low) line and the top value.
		draw_line(Vector2(p.position.x, _y(maxf(_lo, 0.0))), Vector2(p.end.x, _y(maxf(_lo, 0.0))), axis, 1.0)
		var marks := [_hi, _lo]
		# The zero line gets its label when bars go both ways.
		if _lo < 0.0 and _hi > 0.0 and minf(_y(0.0) - _y(_hi), _y(_lo) - _y(0.0)) > 14.0:
			marks.append(0.0)
		for v: float in marks:
			draw_string(font, Vector2(0, _y(v) + 5), _fmt.call(v), HORIZONTAL_ALIGNMENT_RIGHT, PAD.x - 8, 12, ink)
		var slot := _slot()
		var step := maxi(1, ceili(_values.size() / 8.0))
		var prev := Vector2.ZERO
		for i in _values.size():
			var x := p.position.x + slot * (i + 0.5)
			var v := _values[i]
			if signed:
				var w := minf(slot * 0.6, 28.0)
				var top := minf(_y(v), _y(0.0))
				var bar := Rect2(x - w * 0.5, top, w, maxf(absf(_y(v) - _y(0.0)), 1.0))
				draw_rect(bar, Hud.GREEN if v >= 0.0 else Hud.RED)
			else:
				var pt := Vector2(x, _y(v))
				if i > 0:
					draw_line(prev, pt, Hud.GOLD, 2.0, true)
				prev = pt
			if i % step == 0 or i == _values.size() - 1:
				draw_string(font, Vector2(x - 20, size.y - 4), str(_weeks[i]), HORIZONTAL_ALIGNMENT_CENTER, 40, 12, ink)
		if not signed:
			for i in _values.size():
				draw_circle(Vector2(p.position.x + slot * (i + 0.5), _y(_values[i])), 4.0, Hud.GOLD)

	func _get_tooltip(at: Vector2) -> String:
		if _values.is_empty():
			return ""
		var i := clampi(floori((at.x - _plot().position.x) / _slot()), 0, _values.size() - 1)
		return "%s %d: %s" % [_week_word, _weeks[i], _fmt.call(_values[i])]


## The casino's stars: gold filled ones and dark empty ones out of five.
class StarRow extends Control:
	var count := 1

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		var r := size.y * 0.5
		for i in 5:
			var c := Vector2(r + i * (size.x - 2 * r) / 4.0, r)
			var pts := PackedVector2Array()
			for k in 10:
				var a := -PI * 0.5 + k * PI / 5.0
				pts.append(c + Vector2.from_angle(a) * (r if k % 2 == 0 else r * 0.45))
			draw_colored_polygon(pts, Hud.GOLD if i < count else Color(1, 1, 1, 0.15))


## Icon for cards without a picture: a coin or a calendar page.
class Glyph extends Control:
	const RECORD_RPS := 0.55  # turns a second of a spinning record
	var kind := ""
	var text := ""
	var color := Color.WHITE
	var font: Font
	var spin := false

	func _process(_delta: float) -> void:
		if spin:
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		match kind:
			"record":
				_record(c, r * 0.84)
			"coin":
				draw_circle(c, r * 0.62, color.darkened(0.2))
				draw_circle(c, r * 0.5, color)
				draw_arc(c, r * 0.42, 0.0, TAU, 32, color.lightened(0.4), 1.5, true)
				_text("$", 26, color.darkened(0.6))
			"day":
				var page := Rect2(c - Vector2(r * 0.6, r * 0.56), Vector2(r * 1.2, r * 1.16))
				draw_rect(page, Color(0.96, 0.93, 0.86))
				draw_rect(Rect2(page.position, Vector2(page.size.x, r * 0.34)), color)
				for x in [0.3, 0.7]:
					var ring := page.position + Vector2(page.size.x * x, 0)
					draw_line(ring - Vector2(0, 5), ring + Vector2(0, 5), Color(0.2, 0.2, 0.24), 3.0, true)
				_text(text, 19, Color(0.15, 0.13, 0.16), r * 0.17, r * 1.05)

	## A vinyl record: grooves, a light sheen that stays put, the label in `color`
	## with a mark that turns while it spins (wall-clock time: pausing the game
	## doesn't stop the music).
	func _record(c: Vector2, r: float) -> void:
		var turn := fmod(Time.get_ticks_msec() / 1000.0 * RECORD_RPS, 1.0) * TAU if spin else 0.6
		draw_circle(c, r, Color(0.06, 0.06, 0.07))
		for i in 5:
			draw_arc(c, r * (0.52 + i * 0.1), 0.0, TAU, 40, Color(1, 1, 1, 0.07), 1.0, true)
		for a: float in [-2.3, 0.85]:
			draw_arc(c, r * 0.76, a, a + 0.7, 12, Color(1, 1, 1, 0.16), r * 0.34, true)
		draw_arc(c, r - 0.5, 0.0, TAU, 48, Color(1, 1, 1, 0.12), 1.0, true)
		var label := r * 0.4
		draw_circle(c, label, color)
		draw_arc(c, label * 0.68, turn, turn + 1.6, 12, color.lightened(0.55), 2.5, true)
		draw_arc(c, label * 0.68, turn + PI, turn + PI + 0.5, 6, color.darkened(0.35), 2.5, true)
		draw_circle(c, 2.5, Color(0.06, 0.06, 0.07))

	## Draws `t` centered, shrinking the font until it fits `max_width`.
	func _text(t: String, font_size: int, col: Color, shift := 0.0, max_width := INF) -> void:
		var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		while w > max_width and font_size > 10:
			font_size -= 1
			w = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var base := size.y * 0.5 + shift + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
		draw_string(font, Vector2((size.x - w) * 0.5, base), t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)


## The face of the radio button: four equalizer bars bouncing in the station's
## color while music plays, a dim note when the radio is off.
class RadioMeter extends Control:
	const BARS := 4
	const SPEEDS := [7.3, 9.1, 6.2, 8.4]  # radians a second of each bar's bounce
	var color := Color.WHITE
	var playing := false
	var note: Texture2D

	func _process(_delta: float) -> void:
		if playing:
			queue_redraw()

	func _draw() -> void:
		if not playing:
			if note:
				draw_texture_rect(note, Rect2((size - Vector2(20, 20)) * 0.5, Vector2(20, 20)), false)
			return
		var t := Time.get_ticks_msec() / 1000.0
		var w := 4.0
		var gap := 3.0
		var full := 20.0
		var x0 := (size.x - BARS * w - (BARS - 1) * gap) * 0.5
		var bottom := (size.y + full) * 0.5
		for i in BARS:
			var bounce := 0.5 + 0.5 * sin(t * SPEEDS[i] + i * 1.7) * cos(t * SPEEDS[i] * 0.37 + i)
			var h := lerpf(4.0, full, bounce)
			var x := x0 + i * (w + gap)
			draw_rect(Rect2(x, bottom - h, w, h - w * 0.5), color)
			draw_circle(Vector2(x + w * 0.5, bottom - h), w * 0.5, color)
			draw_circle(Vector2(x + w * 0.5, bottom - w * 0.5), w * 0.5, color)


## Soft gold rays behind the hall opening banner.
class Rays extends Control:
	const COUNT := 18

	func _init() -> void:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat

	## Each ray stays bright up to 60% of the radius, then fades out.
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		var mid := Color(Hud.GOLD, 0.35)
		for i in COUNT:
			var a := TAU * i / COUNT
			var w := 0.07
			var m1 := c + Vector2.from_angle(a - w) * r * 0.6
			var m2 := c + Vector2.from_angle(a + w) * r * 0.6
			draw_polygon(PackedVector2Array([c, m1, m2]), PackedColorArray([Color(Hud.GOLD, 0.6), mid, mid]))
			draw_polygon(PackedVector2Array([m1, c + Vector2.from_angle(a - w) * r, c + Vector2.from_angle(a + w) * r, m2]),
				PackedColorArray([mid, Color(Hud.GOLD, 0.0), Color(Hud.GOLD, 0.0), mid]))


## Shows the end-of-week summary. data: week, bets, payouts, fees, expenses,
## guests, lost, rep_delta, ... (see Main._empty_stats). The player either starts the next week right away
## (next_day_requested) or stays to rearrange the casino and starts it later
## with the button in the top bar.
func show_day_report(data: Dictionary) -> void:
	_next_week = data.week + 1
	# A banner would cover the report.
	_close_banner_now()
	_report_data = data
	_report_auto.set_pressed_no_signal(Settings.get_value("auto_next_day", false))
	_restart_countdown()
	_fill_day_report()
	_report.visible = true
	_report_next.grab_focus()


func is_day_report_open() -> bool:
	return _report.visible


## Closes the report and stays in the paused casino between weeks.
func close_day_report() -> void:
	if not _report.visible:
		return
	_report.visible = false
	_report_deadline_ms = 0
	_start_day_button.visible = true
	_retranslate()


func start_next_day() -> void:
	_report.visible = false
	_report_deadline_ms = 0
	_start_day_button.visible = false
	next_day_requested.emit()


func is_menu_open() -> bool:
	return _menu.visible


func open_menu() -> void:
	if _menu.visible:
		return
	_close_banner_now()
	_show_menu_page(_menu_main)
	_menu.visible = true
	menu_toggled.emit(true)


## Closes the settings page first, then the menu itself.
func close_menu() -> void:
	if not _menu.visible:
		return
	if _menu_settings.visible or _menu_help.visible or _menu_slots.visible or _menu_history.visible or _menu_credits.visible:
		_show_menu_page(_menu_main)
		return
	_menu.visible = false
	menu_toggled.emit(false)


# --- texts -------------------------------------------------------------------

func _retranslate() -> void:
	for pair in Catalog.CATEGORIES:
		(_category_buttons[pair[0]] as Button).text = tr(pair[1])
	_update_shop_texts()
	_fill_rtp_watch()
	_info_group_counts = {}
	_menu_button.tooltip_text = tr("HUD_MENU") + " (Esc)"
	for k: float in _speed_buttons:
		var tip := tr("HUD_PAUSE_TIP") if k == 0.0 else tr("HUD_SPEED_TIP") if k == 1.0 else tr("HUD_FAST_TIP") % [k, k]
		(_speed_buttons[k] as Button).tooltip_text = tip
	_info_move.text = tr("HUD_MOVE_OBJECT") + " (M)"
	_info_sell.text = tr("HUD_SELL_FOR") % money_str(maxi(_info_sell_price, 0))
	_license_level = 0  # lay the panel out again in the new language
	_update_menu_title()
	_resume_button.text = tr("MENU_RESUME")
	_save_button.text = tr("MENU_SAVE")
	_load_button.text = tr("MENU_LOAD")
	_new_game_button.text = tr("MENU_NEW_GAME")
	_slots_back_button.text = tr("MENU_BACK")
	if _menu_slots.visible:
		_fill_slots()
	_help_button.text = tr("MENU_HELP")
	_history_button.text = tr("MENU_HISTORY")
	_history_back_button.text = tr("MENU_BACK")
	if _menu_history.visible:
		_fill_history()
	_help_back_button.text = tr("MENU_BACK")
	_fill_help()
	_credits_button.text = tr("MENU_CREDITS")
	_credits_back_button.text = tr("MENU_BACK")
	if _menu_credits.visible:
		_credits_text.text = Credits.bbcode()
	_settings_button.text = tr("MENU_SETTINGS")
	_quit_button.text = tr("MENU_QUIT")
	_back_button.text = tr("MENU_BACK")
	_language_label.text = tr("SETTINGS_LANGUAGE")
	_theme_label.text = tr("SETTINGS_THEME")
	_graphics_label.text = tr("SETTINGS_GRAPHICS")
	for i in Graphics.NAMES.size():
		_graphics_option.set_item_text(i, tr(Graphics.NAMES[i]))
	for bus: String in _volume_labels:
		(_volume_labels[bus] as Label).text = tr("SETTINGS_VOLUME_" + bus.to_upper())
	var skins := UiSkin.ids()
	for i in skins.size():
		_theme_option.set_item_text(i, tr(UiSkin.palette(skins[i]).name))
	_report_auto.text = tr("REPORT_AUTO")
	_auto_week_toggle.text = tr("REPORT_AUTO")
	if not _hall_data.is_empty():
		_fill_hall_panel()
	_report_stay.text = tr("REPORT_STAY")
	_start_day_button.text = tr("HUD_START_WEEK") % _next_week
	_start_day_button.tooltip_text = tr("HUD_START_WEEK_TIP")
	if _report.visible:
		_fill_day_report()
	_update_hint()
	if not _stats.is_empty():
		update_stats(_stats)


## Shop button texts: name, then price (or the license it needs) and theme.
func _update_shop_texts() -> void:
	var level: int = _stats.get("license", 1)
	for item_id: String in _item_buttons:
		var d: Dictionary = Catalog.ITEMS[item_id]
		var b: Button = _item_buttons[item_id]
		var tags: Array = d.get("tags", [])
		var need := License.item_level(item_id)
		b.text = "%s\n%s" % [tr(d.name), money_str(d.price)]
		var lock := b.get_node("Lock") as Control
		lock.visible = need > level
		(lock.get_child(0).get_child(1) as Label).text = str(need)
		var theme_badge := b.get_node("Theme") as Control
		theme_badge.visible = not tags.is_empty()
		if not tags.is_empty():
			(theme_badge.get_child(0).get_child(0) as TextureRect).texture = UiSkin.line_icon(THEME_ICONS.get(tags[0], "palette"), GOLD, 14)
		b.tooltip_text = "%s\n%s\n%s" % [Catalog.describe(d), tr("HUD_APPEAL") % d.attract, tr("HUD_UPKEEP") % d.upkeep]
		if d.has("dealer"):
			b.tooltip_text += "\n" + tr("TIP_NEEDS_DEALER") % money_str(Main.DEALER_WAGE[1])
		if not tags.is_empty():
			b.tooltip_text += "\n" + tr("LICENSE_THEME") % tr("THEME_" + String(tags[0]).to_upper())
		if need > level:
			b.tooltip_text = tr("EVT_LOCKED_TITLE") % need + "\n" + b.tooltip_text
		# Locked items stay clickable (a click explains what they need), only dimmed.
		b.modulate = Color(1, 1, 1, 0.45) if need > level else Color.WHITE


## A small dark badge in a shop button's corner (top right or top left): an icon and,
## for the lock, a number.
func _shop_badge(b: Button, icon: String, right: bool) -> PanelContainer:
	var badge := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.6)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 3
	sb.content_margin_right = 4
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	badge.add_theme_stylebox_override("panel", sb)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(row)
	row.add_child(_icon(icon, 14, GOLD))
	if right:
		_label(row, 12, GOLD)
	b.add_child(badge)
	badge.set_anchors_preset(Control.PRESET_TOP_RIGHT if right else Control.PRESET_TOP_LEFT)
	badge.position = Vector2(-badge.get_combined_minimum_size().x - 4, 4) if right else Vector2(4, 4)
	badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN if right else Control.GROW_DIRECTION_END
	badge.offset_left = -38 if right else 4
	badge.offset_right = -4 if right else 30
	badge.offset_top = 4
	badge.visible = false
	return badge


func _build_license_panel(root: Control) -> void:
	_license_panel = PanelContainer.new()
	_license_panel.theme_type_variation = "HeaderPanel"
	_license_panel.custom_minimum_size.x = 330
	_license_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	root.add_child(_license_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	_license_panel.add_child(vb)
	_license_title = _label(vb, 17, GOLD)
	_license_title.add_theme_font_override("font", _title_font)
	_license_next = _label(vb, 13, HINT)
	_license_rows = VBoxContainer.new()
	_license_rows.add_theme_constant_override("separation", 3)
	vb.add_child(_license_rows)
	_tasks_title = _label(vb, 15, GOLD)
	_tasks_title.add_theme_font_override("font", _title_font)
	_task_rows = VBoxContainer.new()
	_task_rows.add_theme_constant_override("separation", 3)
	vb.add_child(_task_rows)
	_build_rival_box(vb)
	_casino_title = _label(vb, 15, GOLD)
	_casino_title.add_theme_font_override("font", _title_font)
	_casino_title.mouse_filter = Control.MOUSE_FILTER_PASS
	_casino_title.visible = false
	_casino_rows = VBoxContainer.new()
	_casino_rows.add_theme_constant_override("separation", 4)
	_casino_rows.visible = false
	vb.add_child(_casino_rows)
	_license_casino = Button.new()
	_license_casino.visible = false
	_license_casino.add_theme_font_size_override("font_size", 14)
	_license_casino.pressed.connect(func() -> void: casino_open_requested.emit())
	vb.add_child(_license_casino)


## Level, then one row per goal of the next level: a dot (green when met) and progress.
func _update_license_panel(level: int, goals: Array) -> void:
	if level != _license_level or _license_rows.get_child_count() != goals.size():
		_license_level = level
		_update_shop_texts()
		for c in _license_rows.get_children():
			c.free()
		for g: Dictionary in goals:
			_progress_row(_license_rows)
		var title := License.title(level)
		if goals.is_empty():
			_license_title.text = tr("LICENSE_MAX_TITLE") % [level, tr(title)] if title != "" else tr("LICENSE_MAX") % level
		else:
			_license_title.text = tr("LICENSE_TITLE") % level + (" · " + tr(title) if title != "" else "")
		_license_next.visible = not goals.is_empty()
		if not goals.is_empty():
			_license_next.text = tr("LICENSE_NEXT") % (level + 1)
			_license_panel.tooltip_text = tr("LICENSE_UNLOCKS") % [level + 1, ", ".join(License.unlocks(level + 1))]
		else:
			_license_panel.tooltip_text = ""
	for i in goals.size():
		var g: Dictionary = goals[i]
		var short := ""
		var full := ""
		match g.kind:
			"profit":
				short = "%s / %s" % [money_short(mini(g.value, g.target)), money_short(g.target)]
				full = "%s / %s" % [money_str(mini(g.value, g.target)), money_str(g.target)]
			"theme", "tournament":
				short = ""
			_:
				short = "%d / %d" % [mini(g.value, g.target), g.target]
		if full == "":
			full = short
		_set_progress_row(_license_rows.get_child(i), GOAL_ICONS.get(g.kind, "star"), float(g.value) / maxf(g.target, 1),
			g.done, short, tr("GOAL_" + String(g.kind).to_upper()) + ("\n" + full if full != "" else ""))
	_update_tasks(_stats.get("tasks", []))
	_update_casinos(_stats.get("casinos", {}))
	# Sits right above the bottom bar, whose height changes with its contents.
	_license_panel.size = _license_panel.get_combined_minimum_size()
	_license_panel.position = Vector2(_root.size.x - _license_panel.size.x - 14,
		_bottom_bar.position.y - _license_panel.size.y - 10)


## This week's tasks under the license goals: a dot, the task, progress and the reward.
func _update_tasks(tasks: Array) -> void:
	_tasks_title.visible = not tasks.is_empty()
	_tasks_title.text = tr("TASKS_TITLE")
	while _task_rows.get_child_count() > tasks.size():
		_task_rows.get_child(-1).free()
	while _task_rows.get_child_count() < tasks.size():
		_progress_row(_task_rows)
	for i in tasks.size():
		var t: Dictionary = tasks[i]
		var money_task: bool = t.kind in ["profit", "bar"]
		var short := "%s / %s" % [money_short(int(t.value)), money_short(int(t.target))] if money_task \
			else "%d / %d" % [t.value, t.target]
		_set_progress_row(_task_rows.get_child(i), TASK_ICONS.get(t.kind, "check"), float(t.value) / maxf(t.target, 1),
			t.done, short, "%s\n%s\n%s" % [_task_text(t), tr("TASK_DONE") if t.done else _task_progress(t),
				tr("TASK_REWARD") % money_str(int(t.reward))])


## A goal or task row: its icon, a progress bar, a short value; the rest in the tooltip.
func _progress_row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(row)
	row.add_child(_icon("star", 18))
	var bar := ProgressBar.new()
	bar.theme_type_variation = "GoalBar"
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.0
	bar.custom_minimum_size = Vector2(150, 10)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	var v := _label(row, 13, HINT)
	v.custom_minimum_size.x = 92
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return row


func _set_progress_row(row: Node, icon: String, part: float, done: bool, value: String, tip: String) -> void:
	(row.get_child(0) as TextureRect).texture = UiSkin.line_icon(icon, GREEN if done else GOLD, 18)
	var bar := row.get_child(1) as ProgressBar
	bar.value = clampf(part, 0.0, 1.0)
	bar.theme_type_variation = "GoalBarDone" if done else "GoalBar"
	var v := row.get_child(2) as Label
	v.text = value
	v.add_theme_color_override("font_color", GREEN if done else HINT)
	(row as Control).tooltip_text = tip


func _task_text(t: Dictionary) -> String:
	var money_task: bool = t.kind in ["profit", "bar"]
	return tr("TASK_" + String(t.kind).to_upper()) % (money_str(int(t.target)) if money_task else str(t.target))


func _task_progress(t: Dictionary) -> String:
	if t.kind in ["profit", "bar"]:
		return "%s / %s" % [money_str(maxi(int(t.value), 0)), money_str(int(t.target))]
	return "%d / %d" % [t.value, t.target]


## Finished weeks and personal records (see Main.history); shown on the menu's History page.
func set_history(weeks: Array[Dictionary], records: Dictionary) -> void:
	_history = weeks
	_records = records
	if _menu_history.visible:
		_fill_history()


func _fill_history() -> void:
	for c in _history_records.get_children():
		c.free()
	var empty := _history.is_empty()
	_history_empty.visible = empty
	_history_empty.text = tr("HISTORY_EMPTY")
	var r := _records
	var rows: Array = []
	if not empty:
		var total := 0
		for h in _history:
			total += int(h.net)
		rows.append(["HISTORY_BEST_WEEK", tr("HISTORY_WEEK_VALUE") % [_signed_money(int(r.best_week)), int(r.best_week_n)]])
		rows.append(["HISTORY_GUESTS", tr("HISTORY_WEEK_VALUE") % [str(int(r.guests)), int(r.guests_week)]])
		rows.append(["HISTORY_REPUTATION", str(roundi(float(r.reputation)))])
		rows.append(["HISTORY_TOTAL", _signed_money(total)])
	if int(r.get("title_week", 0)) > 0:
		rows.append(["HISTORY_TITLE", tr("HISTORY_TITLE_VALUE") % int(r.title_week)])
	if int(r.get("resort_week", 0)) > 0:
		rows.append(["HISTORY_RESORT", tr("HISTORY_TITLE_VALUE") % int(r.resort_week)])
	if int(r.get("win", 0)) > 0:
		rows.append(["HISTORY_WIN", tr("HISTORY_WIN_VALUE") % [money_str(int(r.win)), tr(String(r.win_item)), int(r.win_week)]])
	for row: Array in rows:
		var name_label := _label(_history_records, 16, HINT)
		name_label.text = tr(row[0])
		var value := _label(_history_records, 16, TEXT)
		value.text = row[1]
	_history_profit_title.visible = not empty
	_history_rep_title.visible = not empty
	_profit_chart.visible = not empty
	_rep_chart.visible = not empty
	_history_profit_title.text = tr("HISTORY_PROFIT")
	_history_rep_title.text = tr("HISTORY_REP")
	var weeks: Array[int] = []
	var profit: Array[float] = []
	var rep: Array[float] = []
	for h in _history.slice(-WeekChart.MAX_WEEKS):
		weeks.append(int(h.week))
		profit.append(float(h.net))
		rep.append(float(h.reputation))
	_profit_chart.set_data(weeks, profit, tr("HISTORY_WEEK"), func(v: float) -> String: return _signed_money(roundi(v)))
	_rep_chart.set_data(weeks, rep, tr("HISTORY_WEEK"), func(v: float) -> String: return str(roundi(v)), 0.0, 100.0)


func _signed_money(v: int) -> String:
	return ("+" if v > 0 else "-" if v < 0 else "") + money_str(absi(v))


## A new star: a banner with what it brings (`perks`: {text, picture}), no figures.
func notify_star_up(count: int, perks: Array[Dictionary]) -> void:
	var box := _open_banner(GOLD, true, true)
	var caption := _label(box, 15, GOLD)
	caption.text = tr("EVT_STAR_UP")
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_constant_override("outline_size", 0)
	var row := TextureRect.new()
	row.texture = Props.stars_texture(count, GOLD)
	row.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	row.custom_minimum_size = Vector2(0, 44)
	box.add_child(row)
	var title := _label(box, 30, Color.WHITE)
	title.add_theme_font_override("font", UiSkin.show_font())
	title.add_theme_constant_override("outline_size", 10)
	title.text = tr("EVT_STAR_UP_TITLE") % count
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var opened := _label(box, 17, TEXT)
	opened.text = tr("EVT_STAR_OPENS")
	opened.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_unlock_grid(box, perks)
	var hint := _label(box, 14, HINT)
	hint.text = tr("EVT_STAR_HINT")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var more := _label(box, 13, GOLD)
	more.text = tr("BANNER_CLICK")
	more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Pictured tiles with captions (what a license or a star brings).
func _unlock_grid(box: Control, unlocked: Array[Dictionary]) -> void:
	# Rows of up to UNLOCK_COLUMNS tiles, the last one centered.
	var grid := HFlowContainer.new()
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	var tile_w := UNLOCK_TILE.x + 8  # the picture and its frame's border
	grid.custom_minimum_size.x = clampi(unlocked.size(), 1, UNLOCK_COLUMNS) * (tile_w + 12) - 12
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(grid)
	for u: Dictionary in unlocked:
		var tile := VBoxContainer.new()
		tile.add_theme_constant_override("separation", 4)
		tile.custom_minimum_size.x = tile_w
		grid.add_child(tile)
		var frame := _rounded_picture(_picture_texture(u.picture), Vector2(UNLOCK_TILE), 8, GOLD)
		frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if String(u.picture).get_slice(":", 0) in ["stars", "icon"]:
			# A row of stars is wider than the tile, an icon narrower: shown whole, not cropped.
			var pic := frame.get_child(0) as TextureRect
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tile.add_child(frame)
		var name_label := _label(tile, 13, TEXT)
		name_label.text = u.text
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.custom_minimum_size.x = UNLOCK_TILE.x


## A new license: a banner with what it opens.
## A new license: a banner with what it opens, a picture of each; it waits for a click.
## `unlocked`: [{text, picture}] (see License.unlocked).
func notify_license_up(level: int, unlocked: Array[Dictionary]) -> void:
	var box := _open_banner(GOLD, true, true)
	var caption := _label(box, 15, GOLD)
	caption.text = tr("EVT_LICENSE_UP")
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_constant_override("outline_size", 0)
	var title := _label(box, 34, Color.WHITE)
	title.add_theme_font_override("font", UiSkin.show_font())
	title.add_theme_constant_override("outline_size", 10)
	title.text = tr("LICENSE_TITLE") % level
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var opened := _label(box, 17, TEXT)
	opened.text = tr("EVT_LICENSE_OPENS")
	opened.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_unlock_grid(box, unlocked)
	var hint := _label(box, 14, HINT)
	hint.text = tr("EVT_LICENSE_HINT") if level < License.MAX_LEVEL else tr("EVT_LICENSE_TOP")
	if level == License.SECOND_CASINO_LEVEL:
		hint.text += "\n" + tr("EVT_SECOND_CASINO_HINT")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var more := _label(box, 13, GOLD)
	more.text = tr("BANNER_CLICK")
	more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


# --- the rival -------------------------------------------------------------------

func _build_rival_box(parent: Control) -> void:
	_rival_box = VBoxContainer.new()
	_rival_box.add_theme_constant_override("separation", 3)
	_rival_box.visible = false
	parent.add_child(_rival_box)
	_rival_title = _label(_rival_box, 15, RED)
	_rival_title.add_theme_font_override("font", _title_font)
	_rival_tug = HBoxContainer.new()
	_rival_tug.add_theme_constant_override("separation", 6)
	_rival_tug.mouse_filter = Control.MOUSE_FILTER_PASS
	_rival_box.add_child(_rival_tug)
	_rival_you = _label(_rival_tug, 14, GREEN)
	_rival_bar = _tug_bar(_rival_tug)
	_rival_his = _label(_rival_tug, 14, RED)
	_rival_status = _label(_rival_box, 13, HINT)
	_rival_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rival_status.custom_minimum_size.x = 300
	_rival_open_button = Button.new()
	_rival_open_button.add_theme_font_size_override("font_size", 14)
	_rival_open_button.icon = UiSkin.line_icon("swords", GOLD, 18)
	_rival_open_button.pressed.connect(open_rival)
	_rival_box.add_child(_rival_open_button)


## Your power against his: green is yours, red his.
func _tug_bar(parent: Control) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.0
	bar.custom_minimum_size = Vector2(120, 12)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.3, 0.8, 0.4)
	fill.set_corner_radius_all(3)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.85, 0.28, 0.32)
	back.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	parent.add_child(bar)
	return bar


## "He is stronger by 12: takes 5% of guests and 6% of high rollers" and the like.
func _rival_status_text(d: Dictionary) -> String:
	var lead: int = d.lead
	if lead == 0:
		return tr("RIVAL_STATUS_EVEN")
	if lead > 0:
		return tr("RIVAL_STATUS_AHEAD") % lead
	return tr("RIVAL_STATUS_BEHIND") % [-lead, d.guest_share, d.vip_share]


func _update_rival(d: Dictionary) -> void:
	_rival_box.visible = not d.is_empty()
	if d.is_empty():
		return
	var stage: int = d.stage
	_rival_title.text = tr("RIVAL_TITLE") % d.name
	_rival_tug.visible = stage == Rival.Stage.OPEN
	_rival_open_button.visible = stage != Rival.Stage.BOUGHT
	_rival_open_button.text = tr("RIVAL_OPEN_WINDOW")
	match stage:
		Rival.Stage.BUILDING:
			_rival_title.add_theme_color_override("font_color", GOLD)
			_rival_status.text = tr("RIVAL_SITE_STATUS") % d.days_to_open if d.days_to_open > 0 and d.license >= d.open_license \
				else tr("RIVAL_SITE_STATUS_LICENSE") % d.open_license
			_rival_status.add_theme_color_override("font_color", HINT)
		Rival.Stage.OPEN:
			_rival_title.add_theme_color_override("font_color", RED)
			_rival_you.text = tr("RIVAL_YOU") % d.you
			_rival_his.text = tr("RIVAL_HIM") % d.his
			_rival_bar.value = float(d.you) / maxf(float(d.you + d.his), 1.0)
			var lines: PackedStringArray = [_rival_status_text(d)]
			for e: Dictionary in d.his_effects:
				if e.value > 0:
					lines.append(tr("RIVAL_FX_LINE") % [tr("RIVAL_FX_HIS_" + String(e.from).to_upper()), e.hours])
			for e: Dictionary in d.you_effects:
				if e.value < 0:
					lines.append(tr("RIVAL_FX_LINE") % [tr("RIVAL_FX_YOU_" + String(e.from).to_upper()), e.hours])
			_rival_status.text = "\n".join(lines)
			_rival_status.add_theme_color_override("font_color", GREEN if d.lead >= 0 else RED)
			_rival_tug.tooltip_text = tr("RIVAL_TUG_TIP")
		Rival.Stage.BOUGHT:
			_rival_title.add_theme_color_override("font_color", GREEN)
			_rival_title.text = tr("RIVAL_BOUGHT_TITLE") % d.name
			_rival_status.text = tr("RIVAL_BOUGHT_STATUS") % [d.bought_rollers, d.bought_attract]
			_rival_status.add_theme_color_override("font_color", GREEN)
	if _rival_window.visible and d != _rival_shown:
		_fill_rival_window(d)


func _build_rival_window(root: Control) -> void:
	_rival_window = CenterContainer.new()
	_rival_window.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rival_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rival_window.visible = false
	root.add_child(_rival_window)
	var panel := PanelContainer.new()
	panel.theme_type_variation = "HeaderPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_rival_window.add_child(panel)
	_rival_body = VBoxContainer.new()
	_rival_body.add_theme_constant_override("separation", 8)
	_rival_body.custom_minimum_size.x = 820
	panel.add_child(_rival_body)


func is_rival_open() -> bool:
	return _rival_window.visible


## The rival window, filled from the latest stats; empty data (no rival yet) opens nothing.
func open_rival() -> void:
	var d: Dictionary = _stats.get("rival", {})
	if d.is_empty() or int(d.stage) == Rival.Stage.BOUGHT:
		return
	_rival_window.visible = true
	_fill_rival_window(d)


func close_rival() -> void:
	_rival_window.visible = false


func _fill_rival_window(d: Dictionary) -> void:
	_rival_shown = d
	for c in _rival_body.get_children():
		c.free()
	var open := int(d.stage) == Rival.Stage.OPEN
	var head := HBoxContainer.new()
	_rival_body.add_child(head)
	head.add_child(_icon("swords", 26, RED))
	var title := _header_label(head, 24)
	title.text = tr("RIVAL_WINDOW_TITLE") % d.name
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close := Button.new()
	close.text = tr("HUD_CLOSE")
	close.add_theme_font_size_override("font_size", 15)
	close.pressed.connect(close_rival)
	head.add_child(close)
	var rules := _label(_rival_body, 14, HINT)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.text = tr("RIVAL_RULES") % [roundi(Rival.GUEST_SHARE_MAX * 100), roundi(Rival.VIP_SHARE_MAX * 100)]
	if not open:
		var wait := _label(_rival_body, 16, GOLD)
		wait.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		wait.text = tr("RIVAL_SITE_STATUS") % d.days_to_open if d.days_to_open > 0 and d.license >= d.open_license \
			else tr("RIVAL_SITE_STATUS_LICENSE") % d.open_license
		wait.text += " " + tr("RIVAL_PREPARE")
	else:
		var tug := HBoxContainer.new()
		tug.add_theme_constant_override("separation", 10)
		_rival_body.add_child(tug)
		var you := _label(tug, 20, GREEN)
		you.text = tr("RIVAL_YOU") % d.you
		var bar := _tug_bar(tug)
		bar.custom_minimum_size.y = 16
		bar.value = float(d.you) / maxf(float(d.you + d.his), 1.0)
		var his := _label(tug, 20, RED)
		his.text = tr("RIVAL_HIM") % d.his
		var status := _label(_rival_body, 16, GREEN if d.lead >= 0 else RED)
		status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		status.text = _rival_status_text(d)
	_rival_body.add_child(HSeparator.new())
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	_rival_body.add_child(cols)
	_rival_your_column(cols, d)
	if open:
		cols.add_child(VSeparator.new())
		_rival_his_column(cols, d)
		_rival_body.add_child(HSeparator.new())
		_rival_actions(d)
		_rival_body.add_child(HSeparator.new())
		_rival_week(d)


## What your power is made of, each part with how to raise it.
func _rival_your_column(parent: Control, d: Dictionary) -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(col)
	var title := _label(col, 17, GREEN)
	title.add_theme_font_override("font", _title_font)
	title.text = tr("RIVAL_YOUR_POWER") % d.you
	const ICONS := {"reputation": "medal", "stars": "star", "vip_halls": "crown", "ads": "megaphone", "lots": "building"}
	for p: Dictionary in d.parts:
		var key := String(p.key).to_upper()
		var full: bool = p.value >= p.max
		_rival_row(col, ICONS.get(p.key, "star"), tr("RIVAL_PART_" + key), "%d / %d" % [p.value, p.max],
			GREEN if full else TEXT, "" if full else tr("RIVAL_PART_%s_HOW" % key))
	for e: Dictionary in d.you_effects:
		_rival_row(col, "trend" if e.value > 0 else "warning", tr("RIVAL_FX_YOU_" + String(e.from).to_upper()),
			"%+d · %s" % [e.value, tr("RIVAL_HOURS") % e.hours], GREEN if e.value > 0 else RED, "")


## His power: the casino itself (it grows), what is running, his moves this week.
func _rival_his_column(parent: Control, d: Dictionary) -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(col)
	var title := _label(col, 17, RED)
	title.add_theme_font_override("font", _title_font)
	title.text = tr("RIVAL_HIS_POWER") % d.his
	_rival_row(col, "building", tr("RIVAL_HIS_BASE"), str(d.his_base), TEXT,
		tr("RIVAL_HIS_BASE_HOW") % [d.growth, d.his_max] if d.his_base < d.his_max else tr("RIVAL_HIS_BASE_TOP"))
	for e: Dictionary in d.his_effects:
		_rival_row(col, "warning" if e.value > 0 else "check", tr("RIVAL_FX_HIS_" + String(e.from).to_upper()),
			"%+d · %s" % [e.value, tr("RIVAL_HOURS") % e.hours], RED if e.value > 0 else GREEN,
			tr("RIVAL_FX_HIS_%s_HOW" % String(e.from).to_upper()) if e.value > 0 else "")
	var plan_title := _label(col, 15, GOLD)
	plan_title.text = tr("RIVAL_PLAN_TITLE")
	if d.plan.is_empty():
		var none := _label(col, 14, HINT)
		none.text = tr("RIVAL_PLAN_NONE")
	for m: Dictionary in d.plan:
		var id := String(m.id).to_upper()
		var row := _label(col, 14, HINT if m.done else RED)
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.text = "%s — %s%s" % [tr("WEEKDAY_FULL_%d" % int(m.day)), tr("RIVAL_PLAN_" + id),
			" " + tr("RIVAL_PLAN_DONE") if m.done else " · " + tr("RIVAL_MOVE_%s_ANSWER" % id)]


## A row of a power column: icon, name, value; how to do better under it, small.
func _rival_row(parent: Control, icon: String, name: String, value: String, color: Color, how: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	row.add_child(_icon(icon, 18, color if color != TEXT else GOLD))
	var n := _label(row, 15, TEXT)
	n.text = name
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := _label(row, 15, color)
	v.text = value
	if how != "":
		var h := _label(parent, 12, HINT)
		h.text = "      " + how
		h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## Your answers: a button each with its price and what it does, or why not now.
func _rival_actions(d: Dictionary) -> void:
	var title := _label(_rival_body, 17, GOLD)
	title.add_theme_font_override("font", _title_font)
	title.text = tr("RIVAL_ACTIONS_TITLE")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_rival_body.add_child(row)
	for a: Dictionary in d.actions:
		var id := String(a.id)
		var rule: Dictionary = Rival.ACTIONS[id]
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 84
		b.add_theme_font_size_override("font_size", 14)
		var effect := ""
		match id:
			"promo":
				effect = tr("RIVAL_ACT_PROMO_DESC") % [roundi(rule.you), roundi(rule.hours)]
			"poach":
				effect = tr("RIVAL_ACT_POACH_DESC") % [int(rule.guests), roundi(-rule.his)]
			"complaint":
				effect = tr("RIVAL_ACT_COMPLAINT_DESC") % [roundi(rule.chance * 100), roundi(-rule.his), roundi(rule.hours)]
		var state := money_str(int(a.price))
		match String(a.problem):
			"cooldown":
				state = tr("RIVAL_ACT_COOLDOWN") % a.hours
			"money":
				state = money_str(int(a.price)) + " · " + tr("RIVAL_ACT_NO_MONEY")
		b.text = "%s\n%s\n%s" % [tr("RIVAL_ACT_" + id.to_upper()), effect, state]
		b.disabled = a.problem != ""
		b.tooltip_text = tr("RIVAL_ACT_%s_TIP" % id.to_upper())
		b.pressed.connect(func() -> void: rival_action.emit(id))
		row.add_child(b)


## The week so far, the streak and buying him out.
func _rival_week(d: Dictionary) -> void:
	var lead: int = d.week_lead
	var week := _label(_rival_body, 15, GREEN if lead > 0 else RED if lead < 0 else HINT)
	week.text = (tr("RIVAL_WEEK_AHEAD") % lead if lead > 0 else tr("RIVAL_WEEK_BEHIND") % -lead if lead < 0
		else tr("RIVAL_WEEK_EVEN")) + "   ·   " + tr("RIVAL_STREAK") % [d.streak, d.wins_needed]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_rival_body.add_child(row)
	var buy := Button.new()
	buy.add_theme_font_size_override("font_size", 15)
	buy.text = tr("RIVAL_BUY") % [d.name, money_str(int(d.buy_price))]
	buy.disabled = d.buy_problem != ""
	buy.pressed.connect(func() -> void: rival_buy_requested.emit())
	row.add_child(buy)
	var why := _label(row, 13, GREEN if d.buy_problem == "" else HINT)
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match String(d.buy_problem):
		"license":
			why.text = tr("RIVAL_BUY_LICENSE") % [d.buy_license, d.wins_needed]
		"weeks":
			why.text = tr("RIVAL_BUY_WEEKS") % [d.buy_weeks, d.weeks_open, d.wins_needed]
		"wins":
			why.text = tr("RIVAL_BUY_WINS") % [d.wins_needed, d.streak]
		"money":
			why.text = tr("RIVAL_BUY_MONEY")
		_:
			why.text = tr("RIVAL_BUY_READY")
	why.text += "\n" + tr("RIVAL_BUY_GIVES") % [d.bought_rollers, d.bought_attract]


## The week report's lines: who won the week, who crossed the road, the streak.
func _fill_report_rival(r: Dictionary) -> void:
	for c in _report_rival.get_children():
		c.free()
	_report_rival.visible = not r.is_empty()
	if r.is_empty():
		return
	_report_rival.add_child(HSeparator.new())
	var title := _label(_report_rival, 17, GOLD)
	title.add_theme_font_override("font", _title_font)
	title.text = tr("RIVAL_TITLE") % r.name
	var won: bool = r.won
	var result := _label(_report_rival, 15, GREEN if won else RED)
	result.text = (tr("RIVAL_REPORT_WON") % roundi(r.lead)) if won else (tr("RIVAL_REPORT_LOST") % roundi(-float(r.lead)))
	result.text += "   ·   " + tr("RIVAL_STREAK") % [r.streak, Rival.BUYOUT_WINS]
	var crossed := _label(_report_rival, 14, HINT)
	crossed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	crossed.text = tr("RIVAL_REPORT_TAKEN") % [r.taken_guests, r.taken_vips]
	if int(r.gained_vips) > 0:
		crossed.text += "   ·   " + tr("RIVAL_REPORT_GAINED") % r.gained_vips


## He opened: what it means and where to answer him (modal).
func notify_rival_open(rival_name: String, guest_max: float, vip_max: float) -> void:
	var box := _open_banner(RED, true, true)
	var caption := _label(box, 15, RED)
	caption.text = tr("EVT_RIVAL_OPEN")
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var title := _label(box, 34, Color(1.0, 0.5, 0.85))
	title.add_theme_font_override("font", UiSkin.show_font())
	title.add_theme_constant_override("outline_size", 10)
	title.text = rival_name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for key: String in ["EVT_RIVAL_OPEN_1", "EVT_RIVAL_OPEN_2", "EVT_RIVAL_OPEN_3", "EVT_RIVAL_OPEN_4"]:
		var line := _label(box, 16, TEXT)
		match key:
			"EVT_RIVAL_OPEN_1":
				line.text = tr(key) % [roundi(guest_max * 100), roundi(vip_max * 100)]
			"EVT_RIVAL_OPEN_4":
				line.text = tr(key) % [Rival.BUYOUT_WEEKS, Rival.BUYOUT_LICENSE, Rival.BUYOUT_WINS]
			_:
				line.text = tr(key)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = 620
	var more := _label(box, 13, GOLD)
	more.text = tr("BANNER_CLICK")
	more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Bought out: the city is yours (modal).
func notify_rival_bought(rival_name: String, rollers: float, attract: int) -> void:
	var box := _open_banner(GOLD, true, true)
	var caption := _label(box, 15, GOLD)
	caption.text = tr("EVT_RIVAL_BOUGHT")
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var title := _label(box, 34, Color.WHITE)
	title.add_theme_font_override("font", UiSkin.show_font())
	title.add_theme_constant_override("outline_size", 10)
	title.text = rival_name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var line := _label(box, 17, TEXT)
	line.text = tr("EVT_RIVAL_BOUGHT_BODY") % [roundi(rollers), attract]
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.x = 560
	var more := _label(box, 13, GOLD)
	more.text = tr("BANNER_CLICK")
	more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Why the carried or new item can't go where the cursor is ("" when it can):
## shown after the mode's hint while building or moving.
func set_place_problem(text: String) -> void:
	if text != _place_problem:
		_place_problem = text
		_update_hint()


func _update_hint() -> void:
	var item_name := tr(Catalog.ITEMS[_mode_item].name) if _mode_item != "" else ""
	match _mode:
		"build":
			_hint.text = tr("MODE_BUILD") % item_name
		"move":
			_hint.text = tr("MODE_MOVE") % item_name
		"drag":
			_hint.text = tr("MODE_DRAG") % item_name
		"move_pick":
			_hint.text = tr("MODE_MOVE_PICK")
		"group":
			_hint.text = tr("MODE_GROUP") % _mode_count
		"group_drag":
			_hint.text = tr("MODE_GROUP_DRAG") % _mode_count
		"sell":
			_hint.text = tr("MODE_SELL")
		"expand":
			_hint.text = tr("MODE_EXPAND")
	if _place_problem != "" and _mode in ["build", "move", "drag"]:
		_hint.text += "   ·   ⚠ " + _place_problem
	# Only modes get a hint line; the controls are on the menu's "How to play" page.
	_hint.visible = _mode != ""
	_hint.add_theme_color_override("font_color", GOLD)
	_hint.add_theme_font_size_override("font_size", 14)


# --- construction ------------------------------------------------------------

func _build_top_bar(root: Control) -> void:
	var bar := PanelContainer.new()
	bar.theme_type_variation = "TopBar"
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	root.add_child(bar)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	bar.add_child(hb)

	_money = _label(hb, 26, GOLD)
	_money.add_theme_font_override("font", _title_font)
	# Stats as icon + number; what each one is sits in its tooltip.
	_day = _icon_label(hb, "calendar", 16, TEXT)
	_clock = _icon_label(hb, "clock", 16, TEXT)
	_event_chip = PanelContainer.new()
	_event_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_event_chip.visible = false
	hb.add_child(_event_chip)
	_event_label = _label(_event_chip, 14, TEXT)
	_visitors = _icon_label(hb, "guests", 16, TEXT)
	_stars = StarRow.new()
	_stars.custom_minimum_size = Vector2(92, 20)
	_stars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(_stars)
	_rep = _icon_label(hb, "medal", 16, TEXT)
	_appeal = _icon_label(hb, "sparkle", 16, TEXT)
	_today = _icon_label(hb, "trend", 16, GREEN)
	_week_net = _label(_today.get_parent(), 13, TEXT)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(spacer)

	var buttons := HBoxContainer.new()
	hb.add_child(buttons)
	_start_day_button = Button.new()
	_start_day_button.custom_minimum_size = Vector2(0, 44)
	_start_day_button.add_theme_font_size_override("font_size", 17)
	_start_day_button.add_theme_color_override("font_color", GOLD)
	_start_day_button.visible = false
	_start_day_button.pressed.connect(start_next_day)
	buttons.add_child(_start_day_button)
	for pair in [[0.0, "pause"], [1.0, "play"], [2.0, "fast"], [3.0, "faster"]]:
		var b := Button.new()
		b.icon = UiSkin.icon(pair[1])
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.expand_icon = true
		b.toggle_mode = true
		b.theme_type_variation = "SquareButton"
		b.custom_minimum_size = Vector2(44, 44)
		var scale: float = pair[0]
		b.pressed.connect(func() -> void: speed_requested.emit(scale))
		buttons.add_child(b)
		_speed_buttons[scale] = b
	if Settings.dev_mode():
		_build_dev_speed(buttons)
	_rtp_button = Button.new()
	_rtp_button.custom_minimum_size = Vector2(44, 44)
	_rtp_button.pressed.connect(func() -> void: _rtp_panel.visible = not _rtp_panel.visible)
	buttons.add_child(_rtp_button)
	# "Payout" and how many games are above and below normal, each by its arrow.
	var rtp_box := HBoxContainer.new()
	rtp_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	rtp_box.alignment = BoxContainer.ALIGNMENT_CENTER
	rtp_box.add_theme_constant_override("separation", 4)
	rtp_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rtp_box.minimum_size_changed.connect(func() -> void:
		_rtp_button.custom_minimum_size.x = rtp_box.get_combined_minimum_size().x + 24)
	_rtp_button.add_child(rtp_box)
	_rtp_label = _label(rtp_box, 15, TEXT)
	_rtp_up_icon = _rtp_arrow(rtp_box)
	_rtp_up = _label(rtp_box, 16, GREEN)
	_rtp_down_icon = _rtp_arrow(rtp_box)
	_rtp_down = _label(rtp_box, 16, GOLD)
	_radio = Button.new()
	_radio.theme_type_variation = "SquareButton"
	_radio.custom_minimum_size = Vector2(44, 44)
	# Bars dancing in the station's color (a dim note when it is off); the station
	# itself is in the tooltip and on the card shown when it changes.
	_radio_meter = RadioMeter.new()
	_radio_meter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_radio_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radio_meter.note = UiSkin.icon("note", HINT, 20)
	_radio.add_child(_radio_meter)
	_radio.pressed.connect(func() -> void:
		_radio_switched = true
		radio_next.emit())
	buttons.add_child(_radio)
	_menu_button = Button.new()
	_menu_button.theme_type_variation = "IconButton"
	_menu_button.icon = UiSkin.icon("menu", UiSkin.TEXT, 32)
	_menu_button.expand_icon = true
	_menu_button.custom_minimum_size = Vector2(44, 44)
	_menu_button.pressed.connect(open_menu)
	buttons.add_child(_menu_button)


## The radio switch shows the station (`name_key`); its tooltip, the track playing.
## After the player switched, a card says what's on.
func set_radio(name_key: String, title: String, color: Color) -> void:
	_radio.set_meta("title", title)
	_radio.tooltip_text = (tr("RADIO_TIP") % [tr(name_key), title] if title != "" else tr("RADIO_TIP_OFF")) \
		+ "\n" + tr("RADIO_TIP_SWITCH")
	_radio_meter.color = color
	_radio_meter.playing = title != ""
	_radio_meter.queue_redraw()
	if not _radio_switched:
		return
	_radio_switched = false
	_pop_center(_radio_meter)
	var spec := "record" if title != "" else "record:off"
	var c := notify("radio", color, spec, tr("EVT_RADIO_TITLE") % tr(name_key) if title != "" else tr("RADIO_TIP_OFF"),
		title, "", 2.5)
	# Switching again while the card is up reuses it: repaint it for the new station.
	(c.badge as Control).visible = false
	_recolor_card(c, color)
	var record := c.picture as Glyph
	if record:
		record.color = color
		record.spin = title != ""
		record.queue_redraw()


## Paints an event card in another accent (border, title, picture frame, bar).
func _recolor_card(c: Dictionary, accent: Color) -> void:
	var sb := (c.card as Control).get_theme_stylebox("panel") as StyleBoxFlat
	sb.border_color = accent
	(c.title as Label).add_theme_color_override("font_color", accent)
	(c.bar as ColorRect).color = Color(accent, 0.7)
	var frame := (c.picture as Control).get_parent() as Control
	var fsb := frame.get_theme_stylebox("panel") as StyleBoxFlat
	fsb.bg_color = accent.darkened(0.72)
	fsb.border_color = accent


## Like _pop(), scaling about the node's middle.
func _pop_center(node: Control) -> void:
	node.pivot_offset = node.size * 0.5
	_pop(node)


## Dev mode: type a speed (1-10) and press Enter; the game runs that many times faster.
func _build_dev_speed(parent: Control) -> void:
	_dev_speed = SpinBox.new()
	_dev_speed.min_value = DEV_SPEED_MIN
	_dev_speed.max_value = DEV_SPEED_MAX
	_dev_speed.step = 0.5
	_dev_speed.value = 1.0
	_dev_speed.custom_minimum_size = Vector2(70, 44)
	_dev_speed.tooltip_text = "Dev: game speed %d-%d" % [DEV_SPEED_MIN, DEV_SPEED_MAX]
	_dev_speed.value_changed.connect(func(v: float) -> void: speed_requested.emit(v))
	# Enter applies the typed number and gives the keys back to the game.
	_dev_speed.get_line_edit().text_submitted.connect(func(_t: String) -> void: _dev_speed.get_line_edit().release_focus())
	parent.add_child(_dev_speed)


func _build_bottom_bar(root: Control) -> void:
	var bar := PanelContainer.new()
	_bottom_bar = bar
	bar.theme_type_variation = "BottomBar"
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(bar)
	var vb := VBoxContainer.new()
	bar.add_child(vb)

	_hint = Label.new()
	_hint.clip_text = true
	vb.add_child(_hint)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	_shop_row = hb
	_build_hall_row(vb)

	var cats := VBoxContainer.new()
	cats.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(cats)
	for pair in Catalog.CATEGORIES:
		var b := Button.new()
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(96, 30)
		b.add_theme_font_size_override("font_size", 13)
		var cat: String = pair[0]
		b.pressed.connect(func() -> void: _select_category(cat))
		cats.add_child(b)
		_category_buttons[cat] = b

	hb.add_child(VSeparator.new())
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hb.add_child(scroll)
	_items_row = HBoxContainer.new()
	_items_row.add_theme_constant_override("separation", 8)
	scroll.add_child(_items_row)

	var placeholder := ImageTexture.create_from_image(
		Image.create_empty(THUMB_SIZE.x, THUMB_SIZE.y, false, Image.FORMAT_RGBA8))
	for item_id: String in Catalog.ITEMS:
		var d: Dictionary = Catalog.ITEMS[item_id]
		if d.category == "":
			continue
		var b := Button.new()
		b.theme_type_variation = "CardButton"
		b.toggle_mode = true
		b.icon = placeholder
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size = Vector2(112, 0)
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void: build_requested.emit(item_id))
		_items_row.add_child(b)
		# Corner badges: the license it needs (a lock and its number), its hall theme.
		var lock := _shop_badge(b, "lock", true)
		lock.name = "Lock"
		var theme_badge := _shop_badge(b, "palette", false)
		theme_badge.name = "Theme"
		_item_buttons[item_id] = b



## Bottom panel of a selected hall: status, themes with previews, expansion.
func _build_hall_row(parent: Control) -> void:
	_hall_row = HBoxContainer.new()
	_hall_row.add_theme_constant_override("separation", 10)
	_hall_row.visible = false
	parent.add_child(_hall_row)
	var info := VBoxContainer.new()
	info.custom_minimum_size = Vector2(230, 0)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	_hall_row.add_child(info)
	_hall_title = _label(info, 20, Color.WHITE)
	_hall_title.add_theme_font_override("font", _title_font)
	_hall_status = _label(info, 14, HINT)
	_hall_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hall_row.add_child(VSeparator.new())
	for t in Catalog.THEMES:
		var theme: String = t[0]
		var b := Button.new()
		b.theme_type_variation = "CardButton"
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(150, 0)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_font_size_override("font_size", 12)
		b.tooltip_text = tr("THEME_TIP") % Main.THEME_MIN_ITEMS
		b.pressed.connect(func() -> void:
			b.set_pressed_no_signal(_hall_data.get("theme", "") == theme)
			if _hall_data.get("theme", "") != theme:
				hall_theme_chosen.emit(theme))
		_hall_row.add_child(b)
		_hall_theme_buttons[theme] = b
	_hall_row.add_child(VSeparator.new())
	_hall_expand = _hall_action(func() -> void: hall_expand_pressed.emit())
	_hall_new = _hall_action(func() -> void: hall_new_pressed.emit())
	_hall_sports = _hall_action(func() -> void: hall_sports_pressed.emit())
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hall_row.add_child(spacer)
	_hall_close = _hall_action(func() -> void: hall_panel_closed.emit())
	_hall_close.custom_minimum_size = Vector2(110, 0)


func _hall_action(cb: Callable) -> Button:
	var b := Button.new()
	b.theme_type_variation = "CardButton"
	b.custom_minimum_size = Vector2(150, 0)
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(cb)
	_hall_row.add_child(b)
	return b


func _build_info_panel(root: Control) -> void:
	_info = PanelContainer.new()
	_info.custom_minimum_size = Vector2(280, 0)
	_info.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_info.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_info.offset_right = -14
	_info.offset_top = 64
	_info.visible = false
	_info.theme_type_variation = "HeaderPanel"
	root.add_child(_info)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_info.add_child(vb)
	_info_title = _header_label(vb, 20)
	_info_picture = TextureRect.new()
	_info_picture.custom_minimum_size = Vector2(260, 110)
	_info_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_info_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_info_picture.visible = false
	vb.add_child(_info_picture)
	_info_group = GridContainer.new()
	_info_group.columns = 2
	_info_group.add_theme_constant_override("h_separation", 12)
	_info_group.add_theme_constant_override("v_separation", 6)
	_info_group.visible = false
	vb.add_child(_info_group)
	_info_stats = GridContainer.new()
	_info_stats.columns = 2
	_info_stats.add_theme_constant_override("h_separation", 18)
	_info_stats.add_theme_constant_override("v_separation", 6)
	vb.add_child(_info_stats)
	_info_body = _label(vb, 15, TEXT)
	_info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_body.custom_minimum_size = Vector2(260, 0)
	_info_rtp_row = HBoxContainer.new()
	_info_rtp_row.add_theme_constant_override("separation", 8)
	vb.add_child(_info_rtp_row)
	var minus := Button.new()
	minus.text = "-"
	minus.theme_type_variation = "SquareButton"
	minus.custom_minimum_size = Vector2(40, 40)
	minus.pressed.connect(func() -> void: rtp_change_requested.emit(-Main.RTP_STEP))
	_info_rtp_row.add_child(minus)
	_info_rtp = _label(_info_rtp_row, 17, GOLD)
	_info_rtp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_rtp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var plus := Button.new()
	plus.text = "+"
	plus.theme_type_variation = "SquareButton"
	plus.custom_minimum_size = Vector2(40, 40)
	plus.pressed.connect(func() -> void: rtp_change_requested.emit(Main.RTP_STEP))
	_info_rtp_row.add_child(plus)
	_info_dealer_row = VBoxContainer.new()
	_info_dealer_row.add_theme_constant_override("separation", 4)
	_info_dealer_row.visible = false
	vb.add_child(_info_dealer_row)
	var dealer_label := _label(_info_dealer_row, 15, GOLD)
	dealer_label.name = "Title"
	var dealer_buttons := HBoxContainer.new()
	dealer_buttons.add_theme_constant_override("separation", 6)
	_info_dealer_row.add_child(dealer_buttons)
	var group := ButtonGroup.new()
	for level in 3:
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 46
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(func() -> void: dealer_requested.emit(level))
		dealer_buttons.add_child(b)
		_info_dealer_buttons.append(b)
	_info_tournament = Button.new()
	_info_tournament.visible = false
	_info_tournament.pressed.connect(func() -> void: tournament_requested.emit())
	vb.add_child(_info_tournament)
	_info_upgrade = Button.new()
	_info_upgrade.visible = false
	_info_upgrade.pressed.connect(func() -> void: upgrade_requested.emit())
	vb.add_child(_info_upgrade)
	_info_move = Button.new()
	_info_move.pressed.connect(func() -> void: move_selected_requested.emit())
	vb.add_child(_info_move)
	_info_sell = Button.new()
	_info_sell.pressed.connect(func() -> void: sell_selected_requested.emit())
	vb.add_child(_info_sell)


## Rate watch: the games paying above or below their catalog rate, opened from the
## top bar. It sits left of the info panel, which a click on a row opens.
func _build_rtp_watch(root: Control) -> void:
	_rtp_panel = PanelContainer.new()
	_rtp_panel.custom_minimum_size = Vector2(430, 0)
	_rtp_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_rtp_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_rtp_panel.offset_right = -376  # clear of the info panel, however wide a table's is
	_rtp_panel.offset_top = 64
	_rtp_panel.visible = false
	_rtp_panel.theme_type_variation = "HeaderPanel"
	root.add_child(_rtp_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_rtp_panel.add_child(vb)
	_rtp_title = _header_label(vb, 20)
	_rtp_empty = _label(vb, 15, HINT)
	_rtp_scroll = ScrollContainer.new()
	_rtp_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_rtp_scroll)
	_rtp_list = VBoxContainer.new()
	_rtp_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rtp_list.add_theme_constant_override("separation", 6)
	_rtp_scroll.add_child(_rtp_list)
	_fill_rtp_watch()


## Rows: [{id, name, hall, rtp, norm (percent), above, illegal}, ...]. Called often:
## the list is rebuilt only when it changed, so a click on it isn't lost.
func set_rtp_watch(rows: Array) -> void:
	if rows != _rtp_rows:
		_rtp_rows = rows
		_fill_rtp_watch()


func _fill_rtp_watch() -> void:
	var above := _rtp_rows.filter(func(r: Dictionary) -> bool: return r.above)
	var below := _rtp_rows.filter(func(r: Dictionary) -> bool: return not r.above)
	var illegal := below.any(func(r: Dictionary) -> bool: return r.illegal)
	var down_color := RED if illegal else GOLD
	_rtp_label.text = tr("RTP_WATCH_BUTTON_OK" if _rtp_rows.is_empty() else "RTP_WATCH_BUTTON")
	_rtp_up.text = str(above.size())
	_rtp_up_icon.texture = UiSkin.icon("up", GREEN, 14)
	_rtp_down.text = str(below.size())
	_rtp_down.add_theme_color_override("font_color", down_color)
	_rtp_down_icon.texture = UiSkin.icon("down", down_color, 14)
	_rtp_up.visible = not above.is_empty()
	_rtp_up_icon.visible = _rtp_up.visible
	_rtp_down.visible = not below.is_empty()
	_rtp_down_icon.visible = _rtp_down.visible
	_rtp_button.tooltip_text = tr("RTP_WATCH_TIP")
	_rtp_title.text = tr("RTP_WATCH_TITLE")
	_rtp_empty.text = tr("RTP_WATCH_EMPTY")
	_rtp_empty.visible = _rtp_rows.is_empty()
	_rtp_scroll.visible = not _rtp_rows.is_empty()
	for n in _rtp_list.get_children():
		n.free()
	_add_rtp_section(tr("RTP_WATCH_ABOVE"), above, GREEN)
	_add_rtp_section(tr("RTP_WATCH_BELOW"), below, GOLD)
	var groups := int(not above.is_empty()) + int(not below.is_empty())
	_rtp_scroll.custom_minimum_size.y = mini(_rtp_rows.size() * 66 + groups * 30, 420)
	# Shrink back to the content; the width stays the minimum.
	_rtp_panel.size.y = 0.0


func _rtp_arrow(parent: Control) -> TextureRect:
	var t := TextureRect.new()
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


func _add_rtp_section(title: String, rows: Array, color: Color) -> void:
	if rows.is_empty():
		return
	_label(_rtp_list, 15, HINT).text = title % rows.size()
	for r: Dictionary in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_rtp_list.add_child(row)
		var id: int = r.id
		var game := Button.new()
		game.icon = _item_pictures.get(r.item)
		game.expand_icon = true
		game.text = "" if r.hall <= 0 else tr("RTP_WATCH_HALL") % r.hall
		game.tooltip_text = "%s\n%s" % [tr(r.name), tr("RTP_WATCH_GAME_TIP")]
		game.alignment = HORIZONTAL_ALIGNMENT_LEFT
		game.clip_text = true
		game.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		game.custom_minimum_size.y = 60
		game.add_theme_font_size_override("font_size", 14)
		game.pressed.connect(func() -> void: rtp_watch_focus.emit(id))
		row.add_child(game)
		var rate := _label(row, 14, RED if r.illegal else color)
		rate.text = tr("RTP_WATCH_RATE") % [r.rtp, r.norm]
		rate.mouse_filter = Control.MOUSE_FILTER_PASS
		rate.tooltip_text = tr("RTP_WATCH_ILLEGAL") if r.illegal else ""
		var reset := Button.new()
		reset.text = tr("RTP_WATCH_RESET")
		reset.custom_minimum_size.y = 40
		reset.add_theme_font_size_override("font_size", 14)
		reset.pressed.connect(func() -> void: rtp_watch_reset.emit(id))
		row.add_child(reset)


func _build_menu(root: Control) -> void:
	_menu = ColorRect.new()
	_menu.color = Color(0, 0, 0, 0.6)
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	_menu.visible = false
	root.add_child(_menu)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(center)
	var panel := PanelContainer.new()
	panel.theme_type_variation = "HeaderPanel"
	panel.custom_minimum_size = Vector2(400, 0)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)
	_menu_title = _header_label(vb, 26)
	_menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_menu_main = VBoxContainer.new()
	_menu_main.add_theme_constant_override("separation", 10)
	vb.add_child(_menu_main)
	_resume_button = _menu_entry(_menu_main, close_menu)
	_save_button = _menu_entry(_menu_main, func() -> void: _open_slots("save"))
	_load_button = _menu_entry(_menu_main, func() -> void: _open_slots("load"))
	_new_game_button = _menu_entry(_menu_main, func() -> void: _open_slots("new"))
	_help_button = _menu_entry(_menu_main, func() -> void: _show_menu_page(_menu_help))
	_history_button = _menu_entry(_menu_main, func() -> void:
		_show_menu_page(_menu_history)
		_fill_history())
	_credits_button = _menu_entry(_menu_main, func() -> void:
		_show_menu_page(_menu_credits)
		_credits_text.text = Credits.bbcode())
	_settings_button = _menu_entry(_menu_main, func() -> void: _show_menu_page(_menu_settings))
	_quit_button = _menu_entry(_menu_main, func() -> void: quit_requested.emit())

	# Settings page. New options go here as extra rows.
	_menu_settings = VBoxContainer.new()
	_menu_settings.add_theme_constant_override("separation", 10)
	vb.add_child(_menu_settings)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_menu_settings.add_child(row)
	_language_label = _label(row, 18, TEXT)
	_language_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_language_option = OptionButton.new()
	_language_option.custom_minimum_size = Vector2(180, 40)
	for l in Lang.LANGUAGES:
		_language_option.add_item(l[1])
	_language_option.item_selected.connect(func(i: int) -> void: Lang.set_language(Lang.LANGUAGES[i][0]))
	row.add_child(_language_option)

	var theme_row := HBoxContainer.new()
	theme_row.add_theme_constant_override("separation", 12)
	_menu_settings.add_child(theme_row)
	_theme_label = _label(theme_row, 18, TEXT)
	_theme_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_theme_option = OptionButton.new()
	_theme_option.custom_minimum_size = Vector2(180, 40)
	for id: String in UiSkin.ids():
		_theme_option.add_item(UiSkin.palette(id).name)
	_theme_option.item_selected.connect(_on_theme_selected)
	theme_row.add_child(_theme_option)
	var graphics_row := HBoxContainer.new()
	graphics_row.add_theme_constant_override("separation", 12)
	_menu_settings.add_child(graphics_row)
	_graphics_label = _label(graphics_row, 18, TEXT)
	_graphics_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_graphics_option = OptionButton.new()
	_graphics_option.custom_minimum_size = Vector2(180, 40)
	for key: String in Graphics.NAMES:
		_graphics_option.add_item(tr(key))
	_graphics_option.item_selected.connect(func(i: int) -> void: graphics_chosen.emit(i))
	graphics_row.add_child(_graphics_option)
	for bus: String in GameAudio.BUSES:
		_volume_row(bus)
	_auto_week_toggle = CheckButton.new()
	_auto_week_toggle.add_theme_font_size_override("font_size", 18)
	_auto_week_toggle.toggled.connect(_set_auto_week)
	_menu_settings.add_child(_auto_week_toggle)
	_back_button = _menu_entry(_menu_settings, func() -> void: _show_menu_page(_menu_main))

	_menu_slots = VBoxContainer.new()
	_menu_slots.add_theme_constant_override("separation", 10)
	vb.add_child(_menu_slots)
	for i in SaveGame.SLOTS:
		var slot := i + 1
		var b := _menu_entry(_menu_slots, func() -> void: _on_slot_pressed(slot))
		b.custom_minimum_size = Vector2(440, 62)
		b.add_theme_font_size_override("font_size", 16)
		_slot_buttons.append(b)
	_slots_back_button = _menu_entry(_menu_slots, func() -> void: _show_menu_page(_menu_main))

	# "How to play" page, filled in _fill_help().
	# History page: records and two charts, filled in _fill_history().
	_menu_history = VBoxContainer.new()
	_menu_history.add_theme_constant_override("separation", 10)
	_menu_history.custom_minimum_size.x = 640
	vb.add_child(_menu_history)
	_history_records = GridContainer.new()
	_history_records.columns = 2
	_history_records.add_theme_constant_override("h_separation", 24)
	_history_records.add_theme_constant_override("v_separation", 4)
	_menu_history.add_child(_history_records)
	_history_empty = _label(_menu_history, 16, HINT)
	_history_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_history_profit_title = _label(_menu_history, 16, GOLD)
	_profit_chart = WeekChart.new()
	_profit_chart.signed = true
	_profit_chart.custom_minimum_size = Vector2(640, 150)
	_menu_history.add_child(_profit_chart)
	_history_rep_title = _label(_menu_history, 16, GOLD)
	_rep_chart = WeekChart.new()
	_rep_chart.custom_minimum_size = Vector2(640, 120)
	_menu_history.add_child(_rep_chart)
	_history_back_button = _menu_entry(_menu_history, func() -> void: _show_menu_page(_menu_main))

	# Credits page: a scrolling text with clickable links (see Credits).
	_menu_credits = VBoxContainer.new()
	_menu_credits.add_theme_constant_override("separation", 10)
	vb.add_child(_menu_credits)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(760, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_menu_credits.add_child(scroll)
	_credits_text = RichTextLabel.new()
	_credits_text.bbcode_enabled = true
	_credits_text.fit_content = true
	_credits_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_credits_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_credits_text.add_theme_font_size_override("normal_font_size", 14)
	_credits_text.meta_clicked.connect(func(url: Variant) -> void: OS.shell_open(str(url)))
	scroll.add_child(_credits_text)
	_credits_back_button = _menu_entry(_menu_credits, func() -> void: _show_menu_page(_menu_main))

	_menu_help = VBoxContainer.new()
	_menu_help.add_theme_constant_override("separation", 14)
	vb.add_child(_menu_help)
	_help_grid = HBoxContainer.new()
	_help_grid.add_theme_constant_override("separation", 36)
	_menu_help.add_child(_help_grid)
	_help_back_button = _menu_entry(_menu_help, func() -> void: _show_menu_page(_menu_main))


func _fill_help() -> void:
	for c in _help_grid.get_children():
		c.free()
	# One grid per column, so all actions in a column line up; section titles take the key cell.
	for column: Array in HELP:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 6)
		_help_grid.add_child(grid)
		for section: Array in column:
			if grid.get_child_count() > 0:
				grid.add_child(Control.new())  # gap between sections
				grid.add_child(Control.new())
			var title := _label(grid, 17, GOLD)
			title.add_theme_font_override("font", _title_font)
			title.text = tr(section[0])
			grid.add_child(Control.new())
			for row: Array in section[1]:
				var key := _keycap(tr(row[0]))
				key.size_flags_horizontal = Control.SIZE_SHRINK_END
				grid.add_child(key)
				var action := _label(grid, 15, TEXT)
				action.text = tr(row[1])


## Key name in a small framed box, like a keyboard key.
func _keycap(text: String) -> PanelContainer:
	var cap := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.15, 0.19)
	sb.border_color = Color(0.45, 0.43, 0.5)
	sb.set_border_width_all(1)
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 1
	sb.content_margin_bottom = 2
	cap.add_theme_stylebox_override("panel", sb)
	var l := _label(cap, 14, Color.WHITE)
	l.text = text
	return cap


func _build_day_report(root: Control) -> void:
	_report = ColorRect.new()
	_report.color = Color(0, 0, 0, 0.6)
	_report.set_anchors_preset(Control.PRESET_FULL_RECT)
	_report.mouse_filter = Control.MOUSE_FILTER_STOP
	_report.visible = false
	root.add_child(_report)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_report.add_child(center)
	var panel := PanelContainer.new()
	panel.theme_type_variation = "HeaderPanel"
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	_report_title = _header_label(vb, 26)
	_report_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_report_saved = _label(vb, 13, HINT)
	_report_saved.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Two columns, so the report fits a 900 px high screen: the numbers on the
	# left; the tasks, advertising and the next week's events on the right.
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 20)
	vb.add_child(cols)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = REPORT_COLUMN
	left.add_theme_constant_override("separation", 10)
	cols.add_child(left)
	cols.add_child(VSeparator.new())
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = REPORT_COLUMN
	right.add_theme_constant_override("separation", 10)
	cols.add_child(right)
	_report_rows = GridContainer.new()
	_report_rows.columns = 3
	_report_rows.add_theme_constant_override("h_separation", 10)
	_report_rows.add_theme_constant_override("v_separation", 4)
	left.add_child(_report_rows)
	_report_tip = _label(left, 15, RED)
	_report_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_report_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_report_tip.custom_minimum_size.x = REPORT_COLUMN
	_report_tasks = VBoxContainer.new()
	_report_tasks.add_theme_constant_override("separation", 4)
	right.add_child(_report_tasks)
	_report_rival = VBoxContainer.new()
	_report_rival.add_theme_constant_override("separation", 3)
	right.add_child(_report_rival)
	_report_ads = VBoxContainer.new()
	_report_ads.add_theme_constant_override("separation", 6)
	right.add_child(_report_ads)
	_report_forecast = VBoxContainer.new()
	_report_forecast.add_theme_constant_override("separation", 4)
	right.add_child(_report_forecast)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	vb.add_child(buttons)
	_report_next = _menu_entry(buttons, start_next_day)
	_report_stay = _menu_entry(buttons, close_day_report)
	for b in [_report_next, _report_stay]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_report_auto = CheckBox.new()
	_report_auto.add_theme_font_size_override("font_size", 15)
	_report_auto.toggled.connect(_set_auto_week)
	vb.add_child(_report_auto)


func _fill_day_report() -> void:
	var d := _report_data
	_report_title.text = tr("REPORT_TITLE") % d.week
	for c in _report_rows.get_children():
		c.free()
	var net: int = d.net
	var rep: float = d.rep_delta
	var rows := [
		["REPORT_BETS", money_str(d.bets), TEXT],
		["REPORT_PAYOUTS", "-" + money_str(d.payouts), TEXT],
		["REPORT_FEES", "+" + money_str(d.fees), TEXT],
		["REPORT_BAR", "+" + money_str(d.bar), TEXT],
		["REPORT_RESORT", "+" + money_str(d.get("resort", 0)), TEXT],
		["REPORT_EXPENSES", "-" + money_str(d.expenses), TEXT],
	]
	if d.get("ads", 0) > 0:
		rows.append(["REPORT_ADS", "-" + money_str(d.ads), TEXT])
	if d.get("rival_spent", 0) > 0:
		rows.append(["REPORT_RIVAL", "-" + money_str(d.rival_spent), TEXT])
	# Rows that only matter on days when they happened.
	if d.fines > 0:
		rows.append(["REPORT_FINES", "-" + money_str(d.fines), RED])
	if d.confiscated > 0 or d.caught > 0:
		rows.append(["REPORT_CAUGHT", "%d (+%s)" % [d.caught, money_str(d.confiscated)], GREEN])
	if d.cheat_loss > 0:
		rows.append(["REPORT_CHEAT_LOSS", "-" + money_str(d.cheat_loss), RED])
	if d.get("counter_loss", 0) > 0:
		rows.append(["REPORT_COUNTER_LOSS", "-" + money_str(d.counter_loss), RED])
	rows += [
		["REPORT_NET", ("+" if net >= 0 else "") + money_str(net), GREEN if net >= 0 else RED],
		["REPORT_GUESTS", str(d.guests), TEXT],
		["REPORT_LOST", str(d.lost), RED if d.lost > 0 else TEXT],
		["REPORT_REP", "%+.1f" % rep, GREEN if rep >= 0 else RED],
		["REPORT_STARS", "%d / 5" % d.get("stars", 1), GOLD],
	]
	if d.get("rewards", 0) > 0:
		rows.append(["REPORT_REWARDS", "+" + money_str(d.rewards), GREEN])
	if d.get("passive", 0) > 0:
		rows.append(["REPORT_PASSIVE", "+" + money_str(d.passive), GREEN])
	if d.mood_n > 0:
		var mood: int = d.mood_sum / d.mood_n
		rows.append(["REPORT_MOOD", "%d / 100" % mood, GREEN if mood >= 65 else RED if mood < 45 else TEXT])
	if d.rig_noticed > 0:
		rows.append(["REPORT_RIG", str(d.rig_noticed), RED])
	# Only for a casino that has anything across the road.
	if d.get("resort", 0) == 0:
		rows = rows.filter(func(r: Array) -> bool: return r[0] != "REPORT_RESORT")
	for r in rows:
		_report_rows.add_child(_icon(REPORT_ICONS.get(r[0], "star"), 18, r[2] if r[2] != TEXT else GOLD))
		var name_label := _label(_report_rows, 17, HINT)
		name_label.text = tr(r[0] + "_S")
		name_label.tooltip_text = tr(r[0])
		name_label.mouse_filter = Control.MOUSE_FILTER_PASS
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value := _label(_report_rows, 17, r[2])
		value.text = r[1]
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_report_tip.text = tr("REPORT_LOST_TIP") if d.lost > 0 else ""
	_report_tip.visible = d.lost > 0
	var slot: int = d.get("autosave_slot", 0)
	_report_saved.text = tr("REPORT_AUTOSAVED") % slot if slot > 0 else tr("REPORT_AUTOSAVE_FAILED")
	_report_saved.add_theme_color_override("font_color", HINT if slot > 0 else RED)
	_report_saved.visible = slot > 0 or SaveGame.enabled
	_fill_report_tasks(d.get("tasks", []))
	_fill_report_rival(d.get("rival", {}))
	_fill_ads(d.get("ad_choice", {}))
	_fill_forecast(d.get("forecast", []), d.get("rival_plan", []))
	_update_report_button()


## The week's tasks in the report: done (green) or missed.
func _fill_report_tasks(tasks: Array) -> void:
	for c in _report_tasks.get_children():
		c.free()
	_report_tasks.visible = not tasks.is_empty()
	if tasks.is_empty():
		return
	var title := _label(_report_tasks, 17, GOLD)
	title.add_theme_font_override("font", _title_font)
	title.text = tr("TASKS_TITLE")
	for t: Dictionary in tasks:
		var row := HBoxContainer.new()
		_report_tasks.add_child(row)
		var l := _label(row, 15, GREEN if t.done else HINT)
		l.text = _task_text(t)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := _label(row, 15, GREEN if t.done else HINT)
		v.text = "+" + money_str(int(t.reward)) if t.done else _task_progress(t)


## Advertising for the next weeks: a toggle per campaign, the running one pressed.
## data: {current, options: [{id, name, price, locked}]} (see Marketing.options).
func _fill_ads(data: Dictionary) -> void:
	for c in _report_ads.get_children():
		c.free()
	if data.is_empty():
		_report_ads.visible = false
		return
	_report_ads.visible = true
	_report_ads.add_child(HSeparator.new())
	var title := _label(_report_ads, 17, GOLD)
	title.add_theme_font_override("font", _title_font)
	title.text = tr("REPORT_ADS_TITLE")
	var hint := _label(_report_ads, 13, HINT)
	hint.text = tr("REPORT_ADS_HINT")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_report_ads.add_child(row)
	var group := ButtonGroup.new()
	for o: Dictionary in data.options:
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 13)
		var cost := tr("LICENSE_N") % o.locked if o.locked > 0 else (money_str(o.price) + tr("REPORT_ADS_DAY") if o.price > 0 else "")
		b.text = tr(o.name) + ("\n" + cost if cost != "" else "")
		b.disabled = o.locked > 0
		b.set_pressed_no_signal(o.id == data.current)
		if o.id != "":
			b.tooltip_text = tr("AD_LOYALTY_TIP") % Marketing.mood(o.id) if Marketing.mood(o.id) > 0 \
				else tr("AD_TIP") % [Marketing.attract(o.id)]
			b.tooltip_text += "\n" + tr("AD_REP_CAP_TIP") % roundi(Marketing.rep_cap(o.id))
		var id: String = o.id
		b.pressed.connect(func() -> void: ad_chosen.emit(id))
		row.add_child(b)


## "Next week" list in the report: weekday and event, ordinary days left out.
func _fill_forecast(events: Array, rival_plan: Array = []) -> void:
	for c in _report_forecast.get_children():
		c.free()
	_report_forecast.add_child(HSeparator.new())
	var title := _label(_report_forecast, 17, GOLD)
	title.add_theme_font_override("font", _title_font)
	title.text = tr("REPORT_FORECAST")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 4)
	_report_forecast.add_child(grid)
	for i in events.size():
		var id: String = events[i]
		if id == "":
			continue
		var day_label := _label(grid, 15, HINT)
		day_label.text = tr("WEEKDAY_%d" % (i + 1))
		var text := _label(grid, 15, DayEvents.color(id))
		text.text = "%s: %s" % [tr("EVENT_" + id.to_upper()), tr("EVENT_%s_DESC" % id.to_upper())]
	for m: Dictionary in rival_plan:
		var day_label := _label(grid, 15, HINT)
		day_label.text = tr("WEEKDAY_%d" % int(m.day))
		var text := _label(grid, 15, RED)
		text.text = tr("RIVAL_PLAN_LINE") % [tr("RIVAL_PLAN_" + String(m.id).to_upper()), tr("RIVAL_PLAN_%s_DESC" % String(m.id).to_upper())]


## "Go on to the next week by itself": the report's checkbox and the settings toggle.
func _set_auto_week(on: bool) -> void:
	Settings.set_value("auto_next_day", on)
	_report_auto.set_pressed_no_signal(on)
	_auto_week_toggle.set_pressed_no_signal(on)
	_restart_countdown()
	_update_report_button()


## Counts down in real time, since the game is paused while the report is open.
func _restart_countdown() -> void:
	_report_deadline_ms = Time.get_ticks_msec() + int(AUTO_NEXT_DAY_DELAY * 1000) if _report_auto.button_pressed else 0


func _update_report_button() -> void:
	if _report_deadline_ms > 0:
		var left := ceili((_report_deadline_ms - Time.get_ticks_msec()) / 1000.0)
		_report_next.text = tr("REPORT_NEXT_IN") % maxi(left, 1)
	else:
		_report_next.text = tr("REPORT_NEXT")


func _process(_delta: float) -> void:
	if not _report.visible or _report_deadline_ms == 0:
		return
	if Time.get_ticks_msec() >= _report_deadline_ms:
		start_next_day()
	else:
		_update_report_button()


func _on_theme_selected(i: int) -> void:
	_skin = UiSkin.ids()[i]
	Settings.set_value("ui_theme", _skin)
	_root.theme = UiSkin.make(_skin)


## A volume row on the settings page: name, slider, percent.
func _volume_row(bus: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_menu_settings.add_child(row)
	_volume_labels[bus] = _label(row, 18, TEXT)
	(_volume_labels[bus] as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.custom_minimum_size = Vector2(220, 32)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value = roundi(GameAudio.volume(bus) * 100)
	row.add_child(slider)
	var value := _label(row, 16, HINT)
	value.custom_minimum_size.x = 48
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.text = "%d%%" % slider.value
	_volume_values[bus] = value
	slider.value_changed.connect(func(v: float) -> void:
		value.text = "%d%%" % v
		volume_changed.emit(bus, v / 100.0))


func _theme_index(id: String) -> int:
	return maxi(UiSkin.ids().find(id), 0)


func _menu_entry(parent: Control, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _show_menu_page(page: Control) -> void:
	_menu_main.visible = page == _menu_main
	_menu_settings.visible = page == _menu_settings
	_menu_help.visible = page == _menu_help
	_menu_history.visible = page == _menu_history
	_menu_credits.visible = page == _menu_credits
	_menu_slots.visible = page == _menu_slots
	var any_save := false
	for slot in range(1, SaveGame.SLOTS + 1):
		any_save = any_save or SaveGame.exists(slot)
	_load_button.disabled = not any_save
	_language_option.select(Lang.current_index())
	_auto_week_toggle.set_pressed_no_signal(Settings.get_value("auto_next_day", false))
	_theme_option.select(_theme_index(Settings.get_value("ui_theme", UiSkin.DEFAULT)))
	_graphics_option.select(Graphics.current())
	_update_menu_title()


func _update_menu_title() -> void:
	_menu_title.text = tr("MENU_SETTINGS") if _menu_settings.visible else tr("MENU_HELP") if _menu_help.visible \
		else tr(SLOTS_TITLES[_slots_mode]) if _menu_slots.visible else tr("MENU_HISTORY") if _menu_history.visible \
		else tr("MENU_CREDITS") if _menu_credits.visible else tr("MENU_TITLE")


## "My casinos" in the license panel, from Main._casinos_data(): {casinos: [{name, here,
## income, built}], problem ("" | "max" | "license" | "money"), price, license, shown}.
## Shown once a second casino is in reach; rebuilt only when the data changes.
func _update_casinos(data: Dictionary) -> void:
	var shown: bool = data.get("shown", false)
	_casino_title.visible = shown
	_casino_rows.visible = shown
	var problem: String = data.get("problem", "max")
	_license_casino.visible = shown and problem != "max"
	_license_casino.disabled = problem == "license"
	_license_casino.text = tr("CASINO_OPEN") % money_str(int(data.get("price", 0))) if problem != "license" \
		else tr("CASINO_OPEN_LOCKED") % int(data.get("license", 0))
	var key := str(data.get("casinos", [])) + TranslationServer.get_locale()
	if not shown or key == _casinos_key:
		return
	_casinos_key = key
	_casino_title.text = tr("MENU_CASINOS")
	_casino_title.tooltip_text = tr("CASINOS_HINT")
	for c in _casino_rows.get_children():
		c.free()
	for i in (data.casinos as Array).size():
		var c: Dictionary = data.casinos[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		_casino_rows.add_child(row)
		row.add_child(_icon("building", 18, GOLD if c.here else HINT))
		var name_label := _label(row, 14, GOLD if c.here else TEXT)
		name_label.text = tr("CASINO_N") % c.name
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(spacer)
		# Where you are: a pin; elsewhere: what it earns alone a week.
		row.add_child(_icon("pin" if c.here else "coin", 16, GOLD if c.here else HINT))
		var status := _label(row, 13, HINT)
		status.text = "" if c.here else tr("CASINO_INCOME_SHORT") % money_short(int(c.income)) if c.built else "—"
		row.tooltip_text = tr("CASINO_HERE") if c.here else (tr("CASINO_INCOME") % money_str(int(c.income)) if c.built \
			else tr("CASINO_EMPTY")) + "\n" + tr("CASINOS_HINT")
		if not c.here:
			var go := Button.new()
			go.text = tr("CASINO_GO")
			go.add_theme_font_size_override("font_size", 13)
			var index := i
			go.pressed.connect(func() -> void: casino_switch_requested.emit(index))
			row.add_child(go)


func _open_slots(mode: String) -> void:
	_slots_mode = mode
	_slot_armed = 0
	_show_menu_page(_menu_slots)
	_fill_slots()


## One button per slot: what is saved there and when; the current game's slot is marked.
func _fill_slots() -> void:
	for i in SaveGame.SLOTS:
		var slot := i + 1
		var b := _slot_buttons[i]
		var d := SaveGame.read(slot)
		var current := tr("SLOT_CURRENT") if slot == SaveGame.active_slot else ""
		if slot == _slot_armed:
			b.text = tr("SLOT_CONFIRM_NEW" if _slots_mode == "new" else "SLOT_CONFIRM_SAVE") % slot
		elif d.is_empty():
			b.text = tr("SLOT_EMPTY") % slot + current
		else:
			var day := int(d.day)
			var minutes := int(float(d.day_time) / Main.DAY_LENGTH * 24.0 * 60.0)
			var date := tr("HUD_DAY") % [(day - 1) / Main.WEEK_DAYS + 1, tr("WEEKDAY_FULL_%d" % ((day - 1) % Main.WEEK_DAYS + 1)),
				"%02d:%02d" % [minutes / 60, minutes % 60]]
			var at: Dictionary = Time.get_datetime_dict_from_unix_time(int(d.get("saved_at", 0)) + Time.get_time_zone_from_system().bias * 60)
			var played := float(d.get("play_time", 0.0))
			b.text = "%s · %s%s%s\n%s" % [tr("SLOT_N") % slot, money_str(int(d.money)), current,
				"  ·  " + tr("SLOT_PLAYED") % play_time_str(played) if played > 0.0 else "",
				date + "  ·  " + tr("SLOT_SAVED_AT") % "%02d.%02d %02d:%02d" % [at.day, at.month, at.hour, at.minute]]
		b.disabled = _slots_mode == "load" and d.is_empty()


## "2 h 15 min", "40 min" (under a minute counts as one).
static func play_time_str(seconds: float) -> String:
	var minutes := maxi(1, floori(seconds / 60.0))
	if minutes < 60:
		return TranslationServer.translate("TIME_MIN") % minutes
	return TranslationServer.translate("TIME_H_MIN") % [minutes / 60, minutes % 60]


## Saving over another game or starting a new one in an occupied slot asks for a second click.
func _on_slot_pressed(slot: int) -> void:
	var occupied := SaveGame.exists(slot)
	match _slots_mode:
		"load":
			load_requested.emit(slot)
		"save":
			if occupied and slot != SaveGame.active_slot and _slot_armed != slot:
				_slot_armed = slot
				_fill_slots()
				return
			save_requested.emit(slot)
			_show_menu_page(_menu_main)
		"new":
			if occupied and _slot_armed != slot:
				_slot_armed = slot
				_fill_slots()
				return
			new_game_requested.emit(slot)


func _select_category(cat: String) -> void:
	_category = cat
	for k: String in _category_buttons:
		(_category_buttons[k] as Button).set_pressed_no_signal(k == cat)
	for item_id: String in _item_buttons:
		(_item_buttons[item_id] as Button).visible = Catalog.ITEMS[item_id].category == cat



## Title that sits inside the header band of a "HeaderPanel".
func _header_label(parent: Control, size: int) -> Label:
	var l := Label.new()
	l.theme_type_variation = "HeaderTitle"
	l.add_theme_font_size_override("font_size", size)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size.y = 44
	parent.add_child(l)
	return l


## A line icon (UiSkin.line_icon) as a small picture.
func _icon(name: String, size := 18, color := GOLD) -> TextureRect:
	var r := TextureRect.new()
	r.texture = UiSkin.line_icon(name, color, size)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(size, size)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## An icon and a label side by side; returns the label (its tooltip: _tip()).
func _icon_label(parent: Control, icon: String, size: int, color: Color, icon_size := 18) -> Label:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(box)
	box.add_child(_icon(icon, icon_size))
	return _label(box, size, color)


## Tooltip over an icon label's icon and text both.
func _tip(l: Control, text: String) -> void:
	(l.get_parent() as Control).tooltip_text = text


func _label(parent: Control, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


# --- model previews ----------------------------------------------------------

## Renders the event pictures, then each shop item once in an offscreen viewport
## (used as the button icon), then the theme previews.
func _render_thumbnails() -> void:
	var vp := SubViewport.new()
	vp.size = THUMB_SIZE
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.75, 0.85)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, 35, 0)
	light.light_energy = 1.3
	vp.add_child(light)
	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)

	# Card pictures: guest portraits and a hall with an opening ribbon.
	vp.size = PORTRAIT_SIZE
	for p: Array in PORTRAITS:
		var guest := (load(Catalog.CHAR_DIR + p[1] + ".glb") as PackedScene).instantiate() as Node3D
		vp.add_child(guest)
		var ap := CharUtil.get_player(guest)
		var pose := CharUtil.find_anim(ap, p[2])
		if pose != &"":
			ap.play(pose)
			ap.seek(ap.get_animation(pose).length * 0.45, true)
			ap.pause()
		await get_tree().process_frame
		var head := Vector3(0, _bounds(guest).end.y - 0.24, 0)
		cam.position = head + Vector3(0.35, 0.1, 1.0).normalized() * 1.45
		cam.look_at(head)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		_portraits[p[0]] = ImageTexture.create_from_image(vp.get_texture().get_image())
		guest.free()
	vp.size = HALL_PICTURE_SIZE
	var hall := _theme_room("")
	_add_ribbon(hall)
	vp.add_child(hall)
	var hall_center := Vector3(0, 0.6, 0)
	cam.position = hall_center + Vector3(0.9, 0.7, 1.0).normalized() * 6.4
	cam.look_at(hall_center)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	_hall_picture = ImageTexture.create_from_image(vp.get_texture().get_image())
	hall.free()

	vp.size = ITEM_PICTURE_SIZE
	for item_id: String in _item_buttons:
		var model := Placeable.new()
		vp.add_child(model)
		model.build(item_id, true)
		var box := _bounds(model)
		var radius := maxf(box.size.length() * 0.5, 0.1)
		var center := box.get_center()
		var dir := Vector3(0.8, 0.65, 1.0).normalized()
		cam.position = center + dir * radius / sin(deg_to_rad(cam.fov * 0.5)) * 0.9
		cam.look_at(center)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var picture := vp.get_texture().get_image()
		_item_pictures[item_id] = ImageTexture.create_from_image(picture.get_region(picture.get_used_rect()))
		var thumb := picture.duplicate() as Image
		thumb.resize(THUMB_SIZE.x, THUMB_SIZE.y, Image.INTERPOLATE_LANCZOS)
		(_item_buttons[item_id] as Button).icon = ImageTexture.create_from_image(thumb)
		model.free()
	_fill_rtp_watch()  # its rows were built before there were pictures

	# Theme previews: a corner of a hall in each style with its typical items.
	vp.size = THEME_THUMB_SIZE
	for t in Catalog.THEMES:
		var room := _theme_room(t[0])
		vp.add_child(room)
		var center := Vector3(0, 0.7, 0)
		cam.position = center + Vector3(0.9, 0.75, 1.0).normalized() * 6.2
		cam.look_at(center)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		(_hall_theme_buttons[t[0]] as Button).icon = ImageTexture.create_from_image(vp.get_texture().get_image())
		room.free()

	vp.queue_free()
	# Cards shown before their pictures were ready (the welcome one).
	for c: Dictionary in _cards.values():
		if is_instance_valid(c.slot) and c.picture is TextureRect and c.picture.texture == null:
			(c.picture as TextureRect).texture = _picture_texture(c.spec)


## Red ribbon with a bow between two gold posts across the open side of a preview hall.
func _add_ribbon(room: Node3D) -> void:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.78, 0.3)
	gold.metallic = 0.8
	gold.roughness = 0.3
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.85, 0.08, 0.12)
	red.roughness = 0.5
	var add := func(mesh: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position = pos
		mi.rotation = rot
		mi.material_override = mat
		room.add_child(mi)
	for x in [-1.3, 1.3]:
		var post := CylinderMesh.new()
		post.top_radius = 0.05
		post.bottom_radius = 0.08
		post.height = 0.9
		add.call(post, Vector3(x, 0.45, 1.25), gold)
		var knob := SphereMesh.new()
		knob.radius = 0.08
		knob.height = 0.16
		add.call(knob, Vector3(x, 0.94, 1.25), gold)
	var band := BoxMesh.new()
	band.size = Vector3(2.6, 0.12, 0.02)
	add.call(band, Vector3(0, 0.8, 1.25), red)
	for s: int in [-1, 1]:
		var loop := BoxMesh.new()
		loop.size = Vector3(0.24, 0.16, 0.04)
		add.call(loop, Vector3(0.12 * s, 0.8, 1.27), red, Vector3(0, 0, 0.5 * s))
		var tail := BoxMesh.new()
		tail.size = Vector3(0.07, 0.26, 0.02)
		add.call(tail, Vector3(0.07 * s, 0.66, 1.27), red, Vector3(0, 0, 0.35 * s))


## A 3x3 m hall corner: tinted floor, two walls, colored lights and themed items.
func _theme_room(theme: String) -> Node3D:
	var style: Dictionary = Main.THEME_STYLE[theme]
	var room := Node3D.new()
	var floor_tile := (load(Catalog.ASSET_DIR + "Floor_01.glb") as PackedScene).instantiate() as Node3D
	floor_tile.scale = Vector3(0.5, 1, 0.5)
	room.add_child(floor_tile)
	for mi: MeshInstance3D in floor_tile.find_children("*", "MeshInstance3D", true, false):
		var m := mi.get_active_material(0)
		if m is StandardMaterial3D:
			var tinted := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
			tinted.albedo_color *= style.floor
			mi.material_override = tinted
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = style.wall
	for w in [[Vector3(0, 1.0, -1.6), Vector3(3.2, 2.0, 0.2)], [Vector3(-1.6, 1.0, 0), Vector3(0.2, 2.0, 3.2)]]:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = w[1]
		mi.mesh = box
		mi.position = w[0]
		mi.material_override = wall_mat
		room.add_child(mi)
	for i in 2:
		var omni := OmniLight3D.new()
		omni.position = Vector3(-0.8 + 1.6 * i, 1.8, -0.6)
		omni.light_color = style.lights[i]
		omni.light_energy = 1.5
		omni.omni_range = 3.5
		room.add_child(omni)
	for it in THEME_PREVIEW_ITEMS[theme]:
		var p := Placeable.new()
		room.add_child(p)
		p.build(it[0], true)
		p.position = it[1]
		p.rotation.y = it[2] if it.size() > 2 else 0.0
	return room


func _bounds(node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box
