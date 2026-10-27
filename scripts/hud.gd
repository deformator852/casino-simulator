class_name Hud
extends CanvasLayer
## All 2D UI, built in code: stats bar, build menu with model previews,
## info panel, toasts and the pause/settings menu. Texts are translation keys.

signal build_requested(item_id: String)
signal speed_requested(scale: float)
signal sell_selected_requested
signal move_selected_requested
signal menu_toggled(open: bool)
## The player finished the day break (report or "start day" button).
signal next_day_requested
## Hall panel (shown instead of the shop when a hall is selected).
signal hall_theme_chosen(theme: String)
signal hall_expand_pressed
signal hall_new_pressed
signal hall_panel_closed
signal rtp_change_requested(delta: float)

const GOLD := Color(1.0, 0.8, 0.35)
const TEXT := Color(0.95, 0.92, 0.86)
const GREEN := Color(0.45, 1.0, 0.55)
const RED := Color(1.0, 0.42, 0.42)
const HINT := Color(0.72, 0.73, 0.78)
const THUMB_SIZE := Vector2i(96, 60)
const THEME_THUMB_SIZE := Vector2i(130, 78)
## Items shown in each theme's preview: [item id, position, yaw].
const THEME_PREVIEW_ITEMS := {
	"": [["slot_classic", Vector3(-0.4, 0, -0.5)], ["plant", Vector3(0.8, 0, -0.6)]],
	"vip": [["couch", Vector3(-0.3, 0, -1.0)], ["gold_safe", Vector3(0.9, 0, -1.0)], ["armchair", Vector3(-1.0, 0, 0.3), PI * 0.5]],
	"retro": [["arcade_machine", Vector3(-0.8, 0, -0.6)], ["record_player", Vector3(0.9, 0, -1.0)], ["fortune_teller", Vector3(0.2, 0, -0.8)]],
	"oriental": [["stone_lantern", Vector3(-1.0, 0, -1.0)], ["bamboo", Vector3(0.9, 0, -1.0)], ["red_lantern", Vector3(-1.0, 0, 0.5), PI * 0.5], ["vases", Vector3(0, 0, -1.0)]],
}
## Seconds before the day report closes by itself when "auto next day" is on.
const AUTO_NEXT_DAY_DELAY := 5.0
## UI art: Wenrexa "UI Casual Free #5" (CC0, recolored to graphite/gold), fonts Rubik and Russo One (OFL).
const UI_DIR := "res://assets/ui/"
## Interface themes: [id, name key, tint]. The graphite textures are multiplied by the tint.
const UI_THEMES := [
	["graphite", "THEME_GRAPHITE", Color(1, 1, 1)],
	["emerald", "THEME_EMERALD", Color(0.55, 1.05, 0.75)],
	["burgundy", "THEME_BURGUNDY", Color(1.25, 0.55, 0.62)],
	["navy", "THEME_NAVY", Color(0.6, 0.8, 1.35)],
	["black_gold", "THEME_BLACK", Color(0.5, 0.5, 0.52)],
	["neon", "THEME_NEON", Color(1.35, 0.6, 1.3)],
]

var _money: Label
var _day: Label
var _visitors: Label
var _rep: Label
var _today: Label
var _hint: Label
var _items_row: HBoxContainer
var _category_buttons := {}
var _item_buttons := {}
var _speed_buttons := {}
var _shop_row: HBoxContainer
var _hall_row: HBoxContainer
var _hall_title: Label
var _hall_status: Label
var _hall_theme_buttons := {}  # theme id -> Button
var _hall_expand: Button
var _hall_new: Button
var _hall_close: Button
var _hall_data := {}
var _menu_button: Button
var _info: PanelContainer
var _info_title: Label
var _info_body: Label
var _info_sell: Button
var _info_move: Button
var _info_sell_price := 0
var _info_rtp_row: HBoxContainer
var _info_rtp: Label
var _toasts: VBoxContainer
var _menu: ColorRect
var _menu_title: Label
var _menu_main: VBoxContainer
var _menu_settings: VBoxContainer
var _resume_button: Button
var _settings_button: Button
var _quit_button: Button
var _back_button: Button
var _language_label: Label
var _language_option: OptionButton
var _theme_label: Label
var _theme_option: OptionButton
var _report: ColorRect
var _report_title: Label
var _report_rows: GridContainer
var _report_tip: Label
var _report_next: Button
var _report_stay: Button
var _start_day_button: Button
var _next_day := 0
var _report_auto: CheckBox
var _report_data := {}
var _report_deadline_ms := 0  # 0 when the report waits for the player
var _root: Control
var _tint := Color.WHITE
var _category := "game"
var _mode := ""
var _mode_item := ""
var _stats := {}
var _title_font: Font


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
	_tint = _theme_tint(Settings.get_value("ui_theme", "graphite"))
	root.theme = _make_theme()
	# All texts are translated by hand in _retranslate().
	root.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(root)
	_build_top_bar(root)
	_build_bottom_bar(root)
	_build_info_panel(root)

	_toasts = VBoxContainer.new()
	_toasts.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toasts.offset_top = 64
	# Leave room for the info panel on the right.
	_toasts.offset_left = 310
	_toasts.offset_right = -310
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toasts)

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
	_day.text = tr("HUD_DAY") % [s.day, s.clock]
	_visitors.text = tr("HUD_GUESTS") % [s.visitors, s.capacity]
	_rep.text = tr("HUD_REP") % [roundi(s.reputation), s.attraction]
	var net: int = s.today_net
	_today.text = tr("HUD_TODAY") % (("+" if net >= 0 else "") + money_str(net))
	_today.add_theme_color_override("font_color", GREEN if net >= 0 else RED)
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
	for b: Button in _hall_theme_buttons.values():
		b.visible = not plot
	_hall_expand.visible = not plot
	_hall_new.visible = plot
	if plot:
		_hall_status.text = tr("PLOT_STATUS") % d.hall_number + "\n" + tr("HALL_MAX_SIZE") % [d.max_size.x, d.max_size.y]
		_hall_status.add_theme_color_override("font_color", HINT)
		_hall_new.text = "%s\n%s" % [tr("PLOT_BUY"), money_str(d.price)]
		_update_hall_buttons()
		return
	if d.theme == "":
		_hall_status.text = tr("HALL_STATUS_NONE")
		_hall_status.add_theme_color_override("font_color", HINT)
	else:
		_hall_status.text = tr("HALL_STATUS") % [d.theme_name, d.items, d.need] + "\n" \
			+ tr("HALL_BONUS_ON" if d.active else "HALL_BONUS_OFF")
		_hall_status.add_theme_color_override("font_color", GREEN if d.active else Color(1, 0.6, 0.4))
	for t: Dictionary in d.themes:
		var b: Button = _hall_theme_buttons[t.id]
		b.set_pressed_no_signal(t.current)
		b.text = "%s\n%s\n%s" % [t.name, t.desc, tr("THEME_CURRENT") if t.current else money_str(t.price)]
	var expand_line: String = money_str(d.expand_price) if d.can_expand else tr("HALL_MAX_SIZE") % [d.max_size.x, d.max_size.y]
	_hall_expand.text = "%s\n%s" % [tr("HALL_EXPAND"), expand_line]
	_update_hall_buttons()


func _update_hall_buttons() -> void:
	var d := _hall_data
	var cash: int = _stats.get("money", 0)
	if d.get("plot", false):
		_hall_new.disabled = d.price > cash
		return
	for t: Dictionary in d.themes:
		(_hall_theme_buttons[t.id] as Button).disabled = not t.current and t.price > cash
	_hall_expand.disabled = not d.can_expand or d.expand_price > cash


## mode: "" | "build" | "move" | "drag" | "move_pick" | "sell"
func set_mode(mode: String, item_id: String) -> void:
	_mode = mode
	_mode_item = item_id
	for k: String in _item_buttons:
		(_item_buttons[k] as Button).set_pressed_no_signal(mode == "build" and k == item_id)
	_update_hint()


func set_speed(scale: float) -> void:
	for k: float in _speed_buttons:
		(_speed_buttons[k] as Button).set_pressed_no_signal(is_equal_approx(k, scale))


## sell_price < 0 hides the sell button; can_move=false hides the move button.
## rtp < 0 hides the payout rate controls (items that aren't games).
func show_info(title: String, body: String, sell_price: int, can_move := true, rtp := -1.0, legal_rtp := 0.0) -> void:
	_info.visible = true
	_info_rtp_row.visible = rtp >= 0.0
	if rtp >= 0.0:
		_info_rtp.text = tr("INFO_RTP") % roundi(rtp * 100)
		_info_rtp.add_theme_color_override("font_color", RED if rtp < legal_rtp - 0.001 else GOLD)
	_info_move.visible = can_move
	_info_title.text = title
	_info_body.text = body
	_info_sell_price = sell_price
	_info_sell.visible = sell_price >= 0
	_info_sell.text = tr("HUD_SELL_FOR") % money_str(maxi(sell_price, 0))


func hide_info() -> void:
	_info.visible = false


func toast(text: String, color := GOLD, duration := 4.0) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 8)
	_toasts.add_child(l)
	var tw := l.create_tween().set_ignore_time_scale(true)
	tw.tween_interval(duration)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)
	if _toasts.get_child_count() > 5:
		_toasts.get_child(0).queue_free()


## Shows the end-of-day summary. data: day, bets, payouts, fees, expenses,
## guests, lost, rep_delta. The player either starts the next day right away
## (next_day_requested) or stays to rearrange the casino and starts it later
## with the button in the top bar.
func show_day_report(data: Dictionary) -> void:
	_next_day = data.day + 1
	_report_data = data
	_report_auto.set_pressed_no_signal(Settings.get_value("auto_next_day", false))
	_restart_countdown()
	_fill_day_report()
	_report.visible = true
	_report_next.grab_focus()


func is_day_report_open() -> bool:
	return _report.visible


## Closes the report and stays in the paused casino between days.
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
	_show_menu_page(_menu_main)
	_menu.visible = true
	menu_toggled.emit(true)


## Closes the settings page first, then the menu itself.
func close_menu() -> void:
	if not _menu.visible:
		return
	if _menu_settings.visible:
		_show_menu_page(_menu_main)
		return
	_menu.visible = false
	menu_toggled.emit(false)


# --- texts -------------------------------------------------------------------

func _retranslate() -> void:
	for pair in Catalog.CATEGORIES:
		(_category_buttons[pair[0]] as Button).text = tr(pair[1])
	for item_id: String in _item_buttons:
		var d: Dictionary = Catalog.ITEMS[item_id]
		var b: Button = _item_buttons[item_id]
		var tags: Array = d.get("tags", [])
		var badge := "  · " + tr("THEME_SHORT_" + String(tags[0]).to_upper()) if not tags.is_empty() else ""
		b.text = "%s\n%s%s" % [tr(d.name), money_str(d.price), badge]
		b.tooltip_text = "%s\n%s\n%s" % [Catalog.describe(d), tr("HUD_APPEAL") % d.attract, tr("HUD_UPKEEP") % d.upkeep]
	_menu_button.tooltip_text = tr("HUD_MENU") + " (Esc)"
	for k: float in _speed_buttons:
		var tip := tr("HUD_PAUSE_TIP") if k == 0.0 else tr("HUD_SPEED_TIP") if k == 1.0 else tr("HUD_FAST_TIP") % [k, k]
		(_speed_buttons[k] as Button).tooltip_text = tip
	_info_move.text = tr("HUD_MOVE_OBJECT") + " (M)"
	_info_sell.text = tr("HUD_SELL_FOR") % money_str(maxi(_info_sell_price, 0))
	_menu_title.text = tr("MENU_TITLE") if _menu_main.visible else tr("MENU_SETTINGS")
	_resume_button.text = tr("MENU_RESUME")
	_settings_button.text = tr("MENU_SETTINGS")
	_quit_button.text = tr("MENU_QUIT")
	_back_button.text = tr("MENU_BACK")
	_language_label.text = tr("SETTINGS_LANGUAGE")
	_theme_label.text = tr("SETTINGS_THEME")
	for i in UI_THEMES.size():
		_theme_option.set_item_text(i, tr(UI_THEMES[i][1]))
	_report_auto.text = tr("REPORT_AUTO")
	if not _hall_data.is_empty():
		_fill_hall_panel()
	_report_stay.text = tr("REPORT_STAY")
	_start_day_button.text = tr("HUD_START_DAY") % _next_day
	_start_day_button.tooltip_text = tr("HUD_START_DAY_TIP")
	if _report.visible:
		_fill_day_report()
	_update_hint()
	if not _stats.is_empty():
		update_stats(_stats)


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
		"sell":
			_hint.text = tr("MODE_SELL")
		"expand":
			_hint.text = tr("MODE_EXPAND")
		_:
			_hint.text = tr("HUD_HELP")
	_hint.add_theme_color_override("font_color", HINT if _mode == "" else GOLD)
	_hint.add_theme_font_size_override("font_size", 12 if _mode == "" else 14)


# --- construction ------------------------------------------------------------

func _build_top_bar(root: Control) -> void:
	var bar := PanelContainer.new()
	bar.theme_type_variation = "BarPanel"
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	root.add_child(bar)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 22)
	bar.add_child(hb)

	_money = _label(hb, 26, GOLD)
	_money.add_theme_font_override("font", _title_font)
	_day = _label(hb, 16, TEXT)
	_visitors = _label(hb, 16, TEXT)
	_rep = _label(hb, 16, TEXT)
	_today = _label(hb, 16, GREEN)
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
	for pair in [[0.0, "||"], [1.0, ">"], [2.0, ">>"]]:
		var b := Button.new()
		b.text = pair[1]
		b.toggle_mode = true
		b.theme_type_variation = "SquareButton"
		b.custom_minimum_size = Vector2(44, 44)
		var scale: float = pair[0]
		b.pressed.connect(func() -> void: speed_requested.emit(scale))
		buttons.add_child(b)
		_speed_buttons[scale] = b
	_menu_button = Button.new()
	_menu_button.theme_type_variation = "IconButton"
	_menu_button.icon = load(UI_DIR + "icon_menu.png")
	_menu_button.expand_icon = true
	_menu_button.custom_minimum_size = Vector2(44, 44)
	_menu_button.pressed.connect(open_menu)
	buttons.add_child(_menu_button)


func _build_bottom_bar(root: Control) -> void:
	var bar := PanelContainer.new()
	bar.theme_type_variation = "BarPanel"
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
	_info_body = _label(vb, 16, TEXT)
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
	_info_move = Button.new()
	_info_move.pressed.connect(func() -> void: move_selected_requested.emit())
	vb.add_child(_info_move)
	_info_sell = Button.new()
	_info_sell.pressed.connect(func() -> void: sell_selected_requested.emit())
	vb.add_child(_info_sell)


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
	_settings_button = _menu_entry(_menu_main, func() -> void: _show_menu_page(_menu_settings))
	_quit_button = _menu_entry(_menu_main, func() -> void: get_tree().quit())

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
	for th in UI_THEMES:
		_theme_option.add_item(th[1])
	_theme_option.item_selected.connect(_on_theme_selected)
	theme_row.add_child(_theme_option)
	_back_button = _menu_entry(_menu_settings, func() -> void: _show_menu_page(_menu_main))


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
	panel.custom_minimum_size = Vector2(440, 0)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	_report_title = _header_label(vb, 26)
	_report_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_report_rows = GridContainer.new()
	_report_rows.columns = 2
	_report_rows.add_theme_constant_override("h_separation", 24)
	_report_rows.add_theme_constant_override("v_separation", 6)
	vb.add_child(_report_rows)
	_report_tip = _label(vb, 15, RED)
	_report_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_report_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_report_next = _menu_entry(vb, start_next_day)
	_report_stay = _menu_entry(vb, close_day_report)
	_report_auto = CheckBox.new()
	_report_auto.add_theme_font_size_override("font_size", 15)
	_report_auto.toggled.connect(func(on: bool) -> void:
		Settings.set_value("auto_next_day", on)
		_restart_countdown()
		_update_report_button())
	vb.add_child(_report_auto)


func _fill_day_report() -> void:
	var d := _report_data
	_report_title.text = tr("REPORT_TITLE") % d.day
	for c in _report_rows.get_children():
		c.free()
	var net: int = d.bets - d.payouts + d.fees + d.confiscated - d.fines - d.expenses
	var rep: float = d.rep_delta
	var rows := [
		["REPORT_BETS", money_str(d.bets), TEXT],
		["REPORT_PAYOUTS", "-" + money_str(d.payouts), TEXT],
		["REPORT_FEES", "+" + money_str(d.fees), TEXT],
		["REPORT_EXPENSES", "-" + money_str(d.expenses), TEXT],
	]
	# Rows that only matter on days when they happened.
	if d.fines > 0:
		rows.append(["REPORT_FINES", "-" + money_str(d.fines), RED])
	if d.confiscated > 0 or d.caught > 0:
		rows.append(["REPORT_CAUGHT", "%d (+%s)" % [d.caught, money_str(d.confiscated)], GREEN])
	if d.cheat_loss > 0:
		rows.append(["REPORT_CHEAT_LOSS", "-" + money_str(d.cheat_loss), RED])
	rows += [
		["REPORT_NET", ("+" if net >= 0 else "") + money_str(net), GREEN if net >= 0 else RED],
		["REPORT_GUESTS", str(d.guests), TEXT],
		["REPORT_LOST", str(d.lost), RED if d.lost > 0 else TEXT],
		["REPORT_REP", "%+.1f" % rep, GREEN if rep >= 0 else RED],
	]
	if d.rig_noticed > 0:
		rows.append(["REPORT_RIG", str(d.rig_noticed), RED])
	for r in rows:
		var name_label := _label(_report_rows, 17, HINT)
		name_label.text = tr(r[0])
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value := _label(_report_rows, 17, r[2])
		value.text = r[1]
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_report_tip.text = tr("REPORT_LOST_TIP") if d.lost > 0 else ""
	_report_tip.visible = d.lost > 0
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
	Settings.set_value("ui_theme", UI_THEMES[i][0])
	_tint = UI_THEMES[i][2]
	_root.theme = _make_theme()


func _theme_index(id: String) -> int:
	for i in UI_THEMES.size():
		if UI_THEMES[i][0] == id:
			return i
	return 0


func _theme_tint(id: String) -> Color:
	return UI_THEMES[_theme_index(id)][2]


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
	_language_option.select(Lang.current_index())
	_theme_option.select(_theme_index(Settings.get_value("ui_theme", "graphite")))
	_menu_title.text = tr("MENU_TITLE") if _menu_main.visible else tr("MENU_SETTINGS")


func _select_category(cat: String) -> void:
	_category = cat
	for k: String in _category_buttons:
		(_category_buttons[k] as Button).set_pressed_no_signal(k == cat)
	for item_id: String in _item_buttons:
		(_item_buttons[item_id] as Button).visible = Catalog.ITEMS[item_id].category == cat



## Title that sits inside the header band of a "HeaderPanel".
func _header_label(parent: Control, size: int) -> Label:
	var l := _label(parent, size, Color.WHITE)
	l.add_theme_font_override("font", _title_font)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.1))
	l.custom_minimum_size.y = 44
	return l


func _label(parent: Control, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


# --- model previews ----------------------------------------------------------

## Renders each shop item once in an offscreen viewport and uses it as the button icon.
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
		(_item_buttons[item_id] as Button).icon = ImageTexture.create_from_image(vp.get_texture().get_image())
		model.free()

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


# --- theme -------------------------------------------------------------------

func _make_theme() -> Theme:
	var t := Theme.new()
	var body := FontVariation.new()
	body.base_font = load(UI_DIR + "fonts/Rubik.ttf")
	body.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 500}
	t.default_font = body
	t.default_font_size = 16
	_title_font = load(UI_DIR + "fonts/RussoOne-Regular.ttf")

	var panel := _tex_box("panel_body.png", 14, 12)
	panel.modulate_color = Color(_tint, 0.96)
	t.set_stylebox("panel", "PanelContainer", panel)
	var bar := _tex_box("panel_body.png", 14, 6)
	bar.modulate_color = Color(_tint, 0.96)
	t.set_type_variation("BarPanel", "PanelContainer")
	t.set_stylebox("panel", "BarPanel", bar)
	t.set_stylebox("panel", "TooltipPanel", _tex_box("panel_body.png", 14, 10))
	t.set_stylebox("panel", "PopupMenu", _tex_box("panel_body.png", 14, 8))
	t.set_stylebox("hover", "PopupMenu", _tex_box("button.png", 12, 4))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)

	# Panel with a title band; its title label fills the band (see _header_label).
	var header := _tex_box("panel.png", 14, 14)
	header.texture_margin_top = 66
	header.modulate_color = _tint
	t.set_type_variation("HeaderPanel", "PanelContainer")
	t.set_stylebox("panel", "HeaderPanel", header)

	_button_styles(t, "Button", "button.png", "button_gold.png", 14, Vector4(14, 6, 14, 8))
	_button_styles(t, "OptionButton", "button.png", "button_gold.png", 14, Vector4(14, 6, 30, 8))
	t.set_type_variation("CardButton", "Button")
	_button_styles(t, "CardButton", "panel_body.png", "panel_body_gold.png", 14, Vector4(6, 6, 6, 6))
	t.set_type_variation("SquareButton", "Button")
	_button_styles(t, "SquareButton", "square.png", "square_gold.png", 14, Vector4(6, 4, 6, 6))
	t.set_type_variation("IconButton", "Button")
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var empty := StyleBoxEmpty.new()
		t.set_stylebox(state, "IconButton", empty)
	t.set_color("icon_normal_color", "IconButton", _tint)
	t.set_color("icon_hover_color", "IconButton", _tint * Color(1.25, 1.2, 1.3))

	t.set_color("font_color", "Button", Color.WHITE)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(0.6, 0.55, 0.62))
	# Dark outline keeps text readable on both the graphite and the gold buttons.
	t.set_color("font_outline_color", "Button", Color(0.08, 0.08, 0.1))
	t.set_constant("outline_size", "Button", 5)
	t.set_font_size("font_size", "Button", 15)
	t.set_color("font_color", "OptionButton", Color.WHITE)
	t.set_color("font_hover_color", "OptionButton", Color.WHITE)

	var line := StyleBoxLine.new()
	line.vertical = true
	line.color = Color(Color(0.75, 0.75, 0.8) * _tint, 0.35)
	line.thickness = 2
	t.set_stylebox("separator", "VSeparator", line)

	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.08, 0.08, 0.1, 0.8)
	track.set_corner_radius_all(4)
	track.content_margin_top = 6
	t.set_stylebox("scroll", "HScrollBar", track)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var grab := StyleBoxFlat.new()
		grab.bg_color = Color(0.62, 0.63, 0.68) * _tint if state == "grabber" else GOLD
		grab.set_corner_radius_all(4)
		t.set_stylebox(state, "HScrollBar", grab)

	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.85))
	t.set_color("font_color", "TooltipLabel", TEXT)
	return t


func _tex_box(file: String, margin: float, content: float) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(UI_DIR + file)
	sb.set_texture_margin_all(margin)
	sb.set_content_margin_all(content)
	return sb


## normal/hover/disabled from `normal_file`, pressed states from `pressed_file`;
## hover and disabled are tinted versions. `content` = left, top, right, bottom.
func _button_styles(t: Theme, type: String, normal_file: String, pressed_file: String,
		margin: float, content: Vector4) -> void:
	var make := func(file: String, tint: Color) -> StyleBoxTexture:
		var sb := _tex_box(file, margin, 0)
		sb.content_margin_left = content.x
		sb.content_margin_top = content.y
		sb.content_margin_right = content.z
		sb.content_margin_bottom = content.w
		sb.modulate_color = tint
		return sb
	t.set_stylebox("normal", type, make.call(normal_file, _tint))
	t.set_stylebox("hover", type, make.call(normal_file, _tint * Color(1.25, 1.18, 1.3)))
	t.set_stylebox("pressed", type, make.call(pressed_file, Color.WHITE))
	t.set_stylebox("hover_pressed", type, make.call(pressed_file, Color(1.1, 1.08, 1.05)))
	t.set_stylebox("disabled", type, make.call(normal_file, _tint * Color(0.45, 0.4, 0.5)))
	t.set_stylebox("focus", type, StyleBoxEmpty.new())
