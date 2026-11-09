class_name UiSkin
extends RefCounted
## The look of the whole 2D interface, drawn in code (no textures): dark velvet panels,
## thin gold edges, Yeseva One for titles and money, Lobster for the big banners;
## line icons for the stats (line_icon()). Hud asks for a Theme by palette id and
## uses the type variations below; changing the look is a change here only.
##
## Type variations: TopBar, BottomBar (full-width bars), HeaderPanel (+ HeaderTitle, the
## title on its top), CardButton (pictured buttons), SquareButton, IconButton.

const FONT_DIR := "res://assets/ui/fonts/"
const DEFAULT := "burgundy"
## Palettes: id -> name key, panel color, button color, accent (edges, the selected state).
const PALETTES := {
	"burgundy": {"name": "THEME_BURGUNDY", "panel": Color("1c0910"), "button": Color("3b1420"), "accent": Color("d6b25e")},
	"emerald": {"name": "THEME_EMERALD", "panel": Color("0a1d16"), "button": Color("143a2b"), "accent": Color("d6b25e")},
	"navy": {"name": "THEME_NAVY", "panel": Color("0b1226"), "button": Color("18264a"), "accent": Color("d6b25e")},
	"black_gold": {"name": "THEME_BLACK", "panel": Color("0e0d0c"), "button": Color("23201b"), "accent": Color("e0bd63")},
	"graphite": {"name": "THEME_GRAPHITE", "panel": Color("16171b"), "button": Color("2a2c33"), "accent": Color("c9cdd6")},
	"neon": {"name": "THEME_NEON", "panel": Color("150a22"), "button": Color("2c1446"), "accent": Color("ff5ad9")},
}
const TEXT := Color("f4ead6")
const DIM := Color(0.6, 0.56, 0.52)
## Text on a filled accent (the selected button).
const INK := Color("1a0d08")
const PANEL_ALPHA := 0.95
const RADIUS := 8


static func ids() -> Array:
	return PALETTES.keys()


static func palette(id: String) -> Dictionary:
	return PALETTES.get(id, PALETTES[DEFAULT])


static func body_font() -> Font:
	var f := FontVariation.new()
	f.base_font = load(FONT_DIR + "Rubik.ttf")
	f.variation_opentype = {_tag("wght"): 500}
	return f


## Titles, money, panel headers: a high-contrast display serif, like a casino's sign.
static func title_font() -> Font:
	return load(FONT_DIR + "YesevaOne-Regular.ttf")


## The big banners (new license, grand opening, jackpot): a neon-sign script.
static func show_font() -> Font:
	return load(FONT_DIR + "Lobster-Regular.ttf")


static func make(id: String) -> Theme:
	var p := palette(id)
	var accent: Color = p.accent
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = 16

	t.set_stylebox("panel", "PanelContainer", panel_box(p))
	t.set_stylebox("panel", "TooltipPanel", panel_box(p, 10))
	t.set_stylebox("panel", "PopupMenu", panel_box(p, 6))
	t.set_stylebox("hover", "PopupMenu", _box(Color(accent, 0.18), Color.TRANSPARENT, 0, 4, 4))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)

	# Full-width bars: square corners, one gold line towards the game.
	t.set_type_variation("TopBar", "PanelContainer")
	t.set_stylebox("panel", "TopBar", _bar(p, false))
	t.set_type_variation("BottomBar", "PanelContainer")
	t.set_stylebox("panel", "BottomBar", _bar(p, true))

	t.set_type_variation("HeaderPanel", "PanelContainer")
	var header := panel_box(p, 14)
	header.content_margin_top = 6
	t.set_stylebox("panel", "HeaderPanel", header)
	t.set_type_variation("HeaderTitle", "Label")
	var band := StyleBoxFlat.new()
	band.bg_color = Color.TRANSPARENT
	band.border_color = Color(accent, 0.55)
	band.border_width_bottom = 1
	band.content_margin_bottom = 6
	t.set_stylebox("normal", "HeaderTitle", band)
	t.set_font("font", "HeaderTitle", title_font())
	t.set_color("font_color", "HeaderTitle", accent.lightened(0.15))

	_buttons(t, "Button", p, Vector4(16, 7, 16, 8))
	_buttons(t, "OptionButton", p, Vector4(14, 6, 32, 7))
	t.set_type_variation("CardButton", "Button")
	_buttons(t, "CardButton", p, Vector4(6, 6, 6, 6))
	t.set_type_variation("SquareButton", "Button")
	_buttons(t, "SquareButton", p, Vector4(6, 4, 6, 4))
	t.set_type_variation("IconButton", "Button")
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		t.set_stylebox(state, "IconButton", StyleBoxEmpty.new())
	t.set_color("icon_normal_color", "IconButton", TEXT)
	t.set_color("icon_hover_color", "IconButton", accent)
	t.set_color("icon_pressed_color", "IconButton", accent)
	for type in ["Button", "OptionButton"]:
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, Color.WHITE)
		t.set_color("font_focus_color", type, TEXT)
		t.set_color("font_pressed_color", type, INK)
		t.set_color("font_hover_pressed_color", type, INK)
		t.set_color("font_disabled_color", type, DIM)
		t.set_color("icon_normal_color", type, TEXT)
		t.set_color("icon_hover_color", type, Color.WHITE)
		t.set_color("icon_pressed_color", type, INK)
		t.set_color("icon_hover_pressed_color", type, INK)
		t.set_constant("outline_size", type, 0)
	t.set_font_size("font_size", "Button", 15)
	# A picture keeps its colors on a selected card.
	t.set_color("icon_pressed_color", "CardButton", Color.WHITE)
	t.set_color("icon_hover_pressed_color", "CardButton", Color.WHITE)

	# Text fields (the dev speed box): like a button, the edge lights up with focus.
	t.set_stylebox("normal", "LineEdit", _box(p.button.darkened(0.25), Color(accent, 0.35), 1, RADIUS, 8))
	t.set_stylebox("focus", "LineEdit", _box(Color.TRANSPARENT, accent, 1, RADIUS, 8))
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("caret_color", "LineEdit", accent)
	t.set_color("selection_color", "LineEdit", Color(accent, 0.35))

	# Volume sliders: a thin dark track, the filled part and the knob in the accent.
	var slider_track := _box(Color(0, 0, 0, 0.45), Color(accent, 0.25), 1, 4, 0)
	slider_track.content_margin_top = 4
	slider_track.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", slider_track)
	var filled := _box(Color(accent, 0.75), Color.TRANSPARENT, 0, 4, 0)
	filled.content_margin_top = 4
	filled.content_margin_bottom = 4
	t.set_stylebox("grabber_area", "HSlider", filled)
	t.set_stylebox("grabber_area_highlight", "HSlider", filled)
	t.set_icon("grabber", "HSlider", knob(accent))
	t.set_icon("grabber_highlight", "HSlider", knob(accent.lightened(0.25)))

	# Goal and task progress: a thin track, filled in the accent (green when done).
	var bar_bg := _box(Color(0, 0, 0, 0.4), Color(accent, 0.2), 1, 3, 0)
	bar_bg.content_margin_top = 3
	bar_bg.content_margin_bottom = 3
	for type in ["GoalBar", "GoalBarDone"]:
		t.set_type_variation(type, "ProgressBar")
		t.set_stylebox("background", type, bar_bg)
		t.set_constant("outline_size", type, 0)
		t.set_font_size("font_size", type, 1)
	t.set_stylebox("fill", "GoalBar", _box(accent, Color.TRANSPARENT, 0, 3, 0))
	t.set_stylebox("fill", "GoalBarDone", _box(Color("5fd36e"), Color.TRANSPARENT, 0, 3, 0))

	var line := StyleBoxLine.new()
	line.vertical = true
	line.color = Color(accent, 0.3)
	line.thickness = 1
	t.set_stylebox("separator", "VSeparator", line)

	var track := _box(Color(0, 0, 0, 0.35), Color.TRANSPARENT, 0, 4, 0)
	track.content_margin_top = 6
	t.set_stylebox("scroll", "HScrollBar", track)
	t.set_stylebox("grabber", "HScrollBar", _box(Color(accent, 0.45), Color.TRANSPARENT, 0, 4, 0))
	t.set_stylebox("grabber_highlight", "HScrollBar", _box(accent, Color.TRANSPARENT, 0, 4, 0))
	t.set_stylebox("grabber_pressed", "HScrollBar", _box(accent, Color.TRANSPARENT, 0, 4, 0))

	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.85))
	t.set_color("font_color", "TooltipLabel", TEXT)
	return t


## A floating panel: velvet, a thin gold edge, a soft shadow.
static func panel_box(p: Dictionary, content := 12) -> StyleBoxFlat:
	var sb := _box(Color(p.panel, PANEL_ALPHA), Color(p.accent, 0.5), 1, RADIUS + 2, content)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 3)
	return sb


## Icons drawn for the interface, by name: pause, play, fast, menu.
static func icon(name: String, color := TEXT, size := 22) -> Texture2D:
	var c := "#" + color.to_html(false)
	var shapes := {
		"pause": "<rect x='5' y='4' width='5' height='16' rx='1.5'/><rect x='14' y='4' width='5' height='16' rx='1.5'/>",
		"play": "<path d='M7 4.5v15a1 1 0 0 0 1.5.9l12-7.5a1 1 0 0 0 0-1.7l-12-7.5A1 1 0 0 0 7 4.5z'/>",
		"fast": "<path d='M2 5.5v13a1 1 0 0 0 1.6.8l8.4-6.5a1 1 0 0 0 0-1.6L3.6 4.7A1 1 0 0 0 2 5.5z'/>"
			+ "<path d='M12 5.5v13a1 1 0 0 0 1.6.8l8.4-6.5a1 1 0 0 0 0-1.6l-8.4-6.5A1 1 0 0 0 12 5.5z'/>",
		"faster": "<path d='M1 6v12a.8.8 0 0 0 1.3.6L8.5 12.6a.8.8 0 0 0 0-1.2L2.3 5.4A.8.8 0 0 0 1 6z'/>"
			+ "<path d='M8.5 6v12a.8.8 0 0 0 1.3.6l6.2-6a.8.8 0 0 0 0-1.2l-6.2-6A.8.8 0 0 0 8.5 6z'/>"
			+ "<path d='M16 6v12a.8.8 0 0 0 1.3.6l6.2-6a.8.8 0 0 0 0-1.2l-6.2-6A.8.8 0 0 0 16 6z'/>",
		"note": "<path d='M9 17.5V5.2l11-2.2v12.3'/><circle cx='6.5' cy='17.5' r='3'/><circle cx='17.5' cy='15.3' r='3'/>"
			+ "<path d='M9 5.2l11-2.2' stroke-width='2.4'/>",
		"up": "<path d='M12 5l8.5 13.5h-17z'/>",
		"down": "<path d='M12 19L3.5 5.5h17z'/>",
		"menu": "<rect x='3' y='5' width='18' height='2.2' rx='1.1'/><rect x='3' y='10.9' width='18' height='2.2' rx='1.1'/>"
			+ "<rect x='3' y='16.8' width='18' height='2.2' rx='1.1'/>",
	}
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24' fill='%s' stroke='%s' stroke-width='%s'>%s</svg>" \
		% [c, c, "1.6" if name == "note" else "0", shapes.get(name, "")]
	var img := Image.new()
	img.load_svg_from_string(svg, size / 24.0 * 2.0)  # twice the size, crisp when scaled down
	return ImageTexture.create_from_image(img)


## Line icons (24x24, drawn with a 2 px stroke): what the stats, goals and report
## rows are about. Elements with a fill='c' attribute are filled in the icon's color.
const LINE_ICONS := {
	"calendar": "<rect x='3' y='5' width='18' height='16' rx='2'/><path d='M3 10h18M8 3v4M16 3v4'/>",
	"clock": "<circle cx='12' cy='12' r='9'/><path d='M12 7v5l3 2'/>",
	"guests": "<circle cx='9' cy='8' r='3.2'/><path d='M3 20c0-3.3 2.7-6 6-6s6 2.7 6 6'/><circle cx='17' cy='9' r='2.5'/><path d='M16.5 14.2c2.6.3 4.5 2.5 4.5 5.3'/>",
	"medal": "<path d='M8 2.5l2.6 7M16 2.5l-2.6 7'/><circle cx='12' cy='15' r='6.5'/><path d='M12 11.4l1.1 2.3 2.5.3-1.8 1.7.5 2.5-2.3-1.2-2.3 1.2.5-2.5-1.8-1.7 2.5-.3z' fill='c'/>",
	"sparkle": "<path d='M11 3.5c.7 4.6 2.4 6.3 7 7-4.6.7-6.3 2.4-7 7-.7-4.6-2.4-6.3-7-7 4.6-.7 6.3-2.4 7-7z' fill='c'/><path d='M18.5 15v5M16 17.5h5M18.5 3v3M17 4.5h3'/>",
	"trend": "<path d='M3 17l6-6 4 4 8-8'/><path d='M15 7h6v6'/>",
	"swords": "<path d='M14.5 17.5L3 6V3h3l11.5 11.5M13 19l6-6M16 16l4 4M19 21l2-2'/><path d='M14.5 6.5L18 3h3v3l-3.5 3.5M5 14l4 4M7 17l-3 3M3 19l2 2'/>",
	"coin": "<circle cx='12' cy='12' r='9'/><path d='M14.8 9.3c-.6-.8-1.6-1.3-2.8-1.3-1.7 0-2.8.9-2.8 2s1 1.6 2.8 2 2.8 1 2.8 2.1-1.2 1.9-2.8 1.9c-1.3 0-2.4-.5-2.9-1.4M12 6.5V8M12 16v1.5'/>",
	"building": "<path d='M3 21h18M5 21V9l7-5 7 5v12'/><path d='M9.5 21v-5h5v5'/>",
	"palette": "<path d='M12 3a9 9 0 1 0 0 18c1 0 1.5-.7 1.5-1.5 0-.9-.6-1.3-.6-2.1 0-.9.7-1.6 1.6-1.6H17a4 4 0 0 0 4-4C21 6.9 17 3 12 3z'/><circle cx='7.5' cy='11' r='1.2' fill='c'/><circle cx='10' cy='7' r='1.2' fill='c'/><circle cx='15' cy='7.5' r='1.2' fill='c'/>",
	"cards": "<rect x='3.5' y='6' width='10' height='14' rx='1.5'/><path d='M16 4.5l4.6 1.3-3.6 13.7'/><path d='M13.5 8.5l2.5-4'/>",
	"star": "<path d='M12 3l2.7 5.6 6.1.8-4.5 4.3 1.1 6.1L12 17l-5.4 2.8 1.1-6.1-4.5-4.3 6.1-.8z'/>",
	"check": "<circle cx='12' cy='12' r='9'/><path d='M7.5 12.5l3 3 6-6.5'/>",
	"shield": "<path d='M12 3l7 3v6c0 4.5-3 7.6-7 9-4-1.4-7-4.5-7-9V6z'/><path d='M9 12l2 2 4-4'/>",
	"crown": "<path d='M3 8l4.5 4 4.5-7 4.5 7L21 8l-2 11H5z'/><path d='M6 15.5h12'/>",
	"cuffs": "<circle cx='7' cy='15' r='3.6'/><circle cx='17' cy='15' r='3.6'/><path d='M10.6 15h2.8M7 11.4V8.5a2 2 0 0 1 4 0M17 11.4V8.5a2 2 0 0 0-4 0'/>",
	"glass": "<path d='M5 4h14l-7 8z'/><path d='M12 12v8M8 20h8'/>",
	"ball": "<circle cx='12' cy='12' r='9'/><path d='M12 7.5l3.5 2.5-1.3 4h-4.4l-1.3-4z'/><path d='M12 3v4.5M15.5 10L20 8.5M14.2 14l2.6 3.8M9.8 14l-2.6 3.8M8.5 10L4 8.5'/>",
	"dice": "<rect x='4' y='4' width='16' height='16' rx='3'/><circle cx='9' cy='9' r='1.4' fill='c'/><circle cx='15' cy='15' r='1.4' fill='c'/><circle cx='12' cy='12' r='1.4' fill='c'/>",
	"seat": "<path d='M7 11V4h10v7'/><path d='M5 11h14v3H5z'/><path d='M7 14v6M17 14v6'/>",
	"wrench": "<circle cx='15.5' cy='8.5' r='4.5'/><path d='M12.3 11.7L4 20'/><path d='M15.5 8.5l2-2'/>",
	"lock": "<rect x='5' y='11' width='14' height='10' rx='2'/><path d='M8 11V8a4 4 0 0 1 8 0v3'/>",
	"door": "<path d='M6 21V4h10v17'/><path d='M3 21h18'/><circle cx='13' cy='12.5' r='1' fill='c'/><path d='M19 9l2 2-2 2'/>",
	"gavel": "<path d='M13 3l8 8-3 3-8-8z'/><path d='M11.5 9.5L4 17l3 3 7.5-7.5'/><path d='M14 21h7'/>",
	"thief": "<circle cx='9' cy='8' r='3.5'/><path d='M3 20c0-3.3 2.7-6 6-6 2.6 0 4.6 1.4 5.4 3.4'/><path d='M16 15l5 5M21 15l-5 5'/>",
	"chip": "<circle cx='12' cy='12' r='9'/><circle cx='12' cy='12' r='4.5'/><path d='M12 3v3M12 18v3M3 12h3M18 12h3'/>",
	"trophy": "<path d='M8 4h8v5a4 4 0 0 1-8 0z'/><path d='M8 6H5a3 3 0 0 0 3 4M16 6h3a3 3 0 0 1-3 4'/><path d='M12 13v4M8 20h8M10 17h4'/>",
	"atm": "<rect x='3' y='6' width='18' height='12' rx='2'/><path d='M3 10h18M7 14.5h4'/>",
	"megaphone": "<path d='M4 10v4h3l7 4V6l-7 4z'/><path d='M17 9a4 4 0 0 1 0 6M8 14l1 5h2.5'/>",
	"gift": "<rect x='4' y='9' width='16' height='4'/><rect x='5' y='13' width='14' height='8'/><path d='M12 9v12'/><path d='M12 9C10.5 5.5 7 5 7 7.2S10 9 12 9zM12 9c1.5-3.5 5-4 5-1.8S14 9 12 9z'/>",
	"smile": "<circle cx='12' cy='12' r='9'/><path d='M8.5 14.5c1 1.3 2.2 2 3.5 2s2.5-.7 3.5-2'/><circle cx='9' cy='10' r='1.1' fill='c'/><circle cx='15' cy='10' r='1.1' fill='c'/>",
	"warning": "<path d='M12 3.5l9.5 17h-19z'/><path d='M12 10v5'/><circle cx='12' cy='17.8' r='1' fill='c'/>",
	"pin": "<path d='M12 21s7-6.2 7-11.5a7 7 0 0 0-14 0C5 14.8 12 21 12 21z'/><circle cx='12' cy='9.5' r='2.5'/>",
	"bank": "<path d='M3 10l9-6 9 6z'/><path d='M5 10v8M9.5 10v8M14.5 10v8M19 10v8M3 21h18'/>",
	"joystick": "<rect x='4' y='14' width='16' height='6' rx='2'/><path d='M12 14V8.5'/><circle cx='12' cy='6' r='2.5'/>",
	"lantern": "<path d='M9 4h6M12 4v2'/><path d='M8 6h8l1.5 3v6L16 18H8l-1.5-3V9z'/><path d='M6.5 12h11M10 18v2.5h4V18'/>",
	"bus": "<rect x='4' y='4' width='16' height='13' rx='2'/><path d='M4 11h16M8 17v3M16 17v3'/><circle cx='8' cy='14' r='1' fill='c'/><circle cx='16' cy='14' r='1' fill='c'/>",
}

static var _icons := {}


## Line icon `name` (see LINE_ICONS) in `color`, `size` px; cached.
static func line_icon(name: String, color := TEXT, size := 18) -> Texture2D:
	var key := "%s|%s|%d" % [name, color.to_html(), size]
	if _icons.has(key):
		return _icons[key]
	var c := "#" + color.to_html(false)
	var body := String(LINE_ICONS.get(name, LINE_ICONS["star"])).replace("fill='c'", "fill='%s' stroke='none'" % c)
	var svg := ("<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24' fill='none' "
		+ "stroke='%s' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'>%s</svg>") % [c, body]
	var img := Image.new()
	img.load_svg_from_string(svg, size / 24.0 * 2.0)
	var tex := ImageTexture.create_from_image(img)
	_icons[key] = tex
	return tex


## A round slider knob in `color` with a dark ring.
static func knob(color: Color) -> Texture2D:
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='20' height='20'><circle cx='10' cy='10' r='8' fill='#%s' stroke='#1a0d08' stroke-width='2'/></svg>" % color.to_html(false)
	var img := Image.new()
	img.load_svg_from_string(svg, 1.0)
	return ImageTexture.create_from_image(img)


static func _bar(p: Dictionary, bottom: bool) -> StyleBoxFlat:
	var sb := _box(Color(p.panel, PANEL_ALPHA), Color(p.accent, 0.55), 0, 0, 6)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	if bottom:
		sb.border_width_top = 1
	else:
		sb.border_width_bottom = 1
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 8
	return sb


## normal / hover / pressed (selected: filled with the accent) / disabled.
static func _buttons(t: Theme, type: String, p: Dictionary, content: Vector4) -> void:
	var accent: Color = p.accent
	var button: Color = p.button
	var states := {
		"normal": _box(button, Color(accent, 0.35), 1, RADIUS, 0),
		"hover": _box(button.lightened(0.1), Color(accent, 0.9), 1, RADIUS, 0),
		"pressed": _box(accent, accent.lightened(0.3), 1, RADIUS, 0),
		"hover_pressed": _box(accent.lightened(0.1), accent.lightened(0.4), 1, RADIUS, 0),
		"disabled": _box(Color(button.darkened(0.35), 0.8), Color(accent, 0.12), 1, RADIUS, 0),
	}
	for state: String in states:
		var sb: StyleBoxFlat = states[state]
		sb.content_margin_left = content.x
		sb.content_margin_top = content.y
		sb.content_margin_right = content.z
		sb.content_margin_bottom = content.w
		if state != "disabled":
			# A lighter top edge reads as a slight bevel.
			sb.border_width_top = 1
			sb.shadow_color = Color(0, 0, 0, 0.3)
			sb.shadow_size = 3
			sb.shadow_offset = Vector2(0, 2)
		t.set_stylebox(state, type, sb)
	t.set_stylebox("focus", type, StyleBoxEmpty.new())


static func _box(bg: Color, border: Color, border_width: int, radius: int, content: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(content)
	sb.anti_aliasing = true
	return sb


static func _tag(name: String) -> int:
	return TextServerManager.get_primary_interface().name_to_tag(name)
