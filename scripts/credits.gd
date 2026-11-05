class_name Credits
## The text of the menu's Credits page (BBCode for a RichTextLabel): who made the
## assets and under which licenses, as those licenses require. CC BY needs the
## title, author, source, license and whether it was changed; the SIL OFL needs its
## own text along with the fonts; Godot's MIT license needs its notice and those of
## the third-party code built into the engine.

const GOLD := "#ffcc59"
const HINT := "#a8a2b8"

## [title, author, source] of the Poly Pizza models (CC BY 3.0), see assets/polypizza/CREDITS.txt.
const POLY_PIZZA := [
	["Pool Table", "Evol-Love", "https://poly.pizza/m/7GzmqI1M0fC"],
	["Dart Game", "Jarlan Perez", "https://poly.pizza/m/2H7s0_GS5UD"],
	["ZOLTAR", "Don Carson", "https://poly.pizza/m/bXfXFB8N7Ub"],
	["Arcade Machine", "J-Toastie", "https://poly.pizza/m/GLDkMhiynM"],
	["red lantern", "Sophie Kim", "https://poly.pizza/m/7PZhxLFiGc2"],
	["Bamboo", "Poly by Google", "https://poly.pizza/m/auVD_m-ugF0"],
	["Gong", "Poly by Google", "https://poly.pizza/m/c3iMv3-DFuh"],
	["Torii Gate", "Hattie Stroud", "https://poly.pizza/m/07__lYTDdEH"],
	["Record player", "Poly by Google", "https://poly.pizza/m/4-d0cvpHjpS"],
	["Piano", "jeremy", "https://poly.pizza/m/7U-93vxPOER"],
	["Phone Booth", "Zsky", "https://poly.pizza/m/nx9Cqdzq97"],
	["Retro TV", "Alex Safayan", "https://poly.pizza/m/2tfjTOK1Lh4"],
	["Vending Machine", "J-Toastie", "https://poly.pizza/m/ZhziWexNWk"],
	["High striker", "Zgeal", "https://poly.pizza/m/aubwCF1Xf-v"],
	["Standing lamp", "jeremy", "https://poly.pizza/m/7AqWZQIaCQf"],
	["Wine Table", "Jarlan Perez", "https://poly.pizza/m/bI7aNQEm2Fq"],
]

## Kevin MacLeod's tracks (CC BY 4.0), each credited as the license asks.
const MUSIC := ["Lobby Time", "Bossa Antigua", "Local Forecast - Elevator", "Smooth Lovin", "Ether Vox", "Hep Cats",
	"Bass Walker", "George Street Shuffle", "Cool Vibes", "Hot Swing", "Jazz Brunch"]

## [name, file with its copyright line and the OFL text]
const FONTS := [
	["Rubik", "res://assets/ui/fonts/OFL-Rubik.txt"],
	["Yeseva One", "res://assets/ui/fonts/OFL-YesevaOne.txt"],
	["Lobster", "res://assets/ui/fonts/OFL-Lobster.txt"],
]

static var _engine_part := ""  # built once: it is long and never changes


static func bbcode() -> String:
	var t := PackedStringArray()
	t.append(_hint(_tr("CREDITS_INTRO")))

	t.append(_header(_tr("CREDITS_MODELS")))
	t.append(_entry("Casino Free", "ithappy studios", "https://ithappystudios.com/free/casino-free/",
		_tr("CREDITS_ITHAPPY"), "https://ithappystudios.com/free-asset-usage-policy/"))
	t.append(_entry("Creative Characters Free", "ithappy studios", "https://ithappystudios.com/free/creative-characters-free/",
		_tr("CREDITS_ITHAPPY"), "https://ithappystudios.com/free-asset-usage-policy/"))
	t.append(_entry("KayKit : City Builder Bits", "Kay Lousberg", "https://kaylousberg.itch.io/city-builder-bits",
		"CC0 1.0", "https://creativecommons.org/publicdomain/zero/1.0/"))
	t.append(_entry("Car Kit", "Kenney", "https://kenney.nl/assets/car-kit",
		"CC0 1.0", "https://creativecommons.org/publicdomain/zero/1.0/"))
	t.append(_entry("Free Low Poly Vehicles Pack", "Raphael Gonçalves (rgsdev)",
		"https://opengameart.org/content/free-low-poly-vehicles-pack",
		"CC0 1.0", "https://creativecommons.org/publicdomain/zero/1.0/"))
	t.append(_entry("Horse Statue", "Quaternius", "https://poly.pizza/m/AK9CmjFnL6",
		"CC0 1.0", "https://creativecommons.org/publicdomain/zero/1.0/"))
	t.append(_tr("CREDITS_CC_BY") % _link("CC BY 3.0", "https://creativecommons.org/licenses/by/3.0/"))
	for m: Array in POLY_PIZZA:
		t.append("  • \"%s\" — %s · %s" % [m[0], m[1], _link(m[2], m[2])])
	t.append(_hint(_tr("CREDITS_CHANGED")))

	t.append(_header(_tr("CREDITS_AUDIO")))
	t.append(_entry("Casino Audio", "Kenney", "https://kenney.nl/assets/casino-audio",
		"CC0 1.0", "https://creativecommons.org/publicdomain/zero/1.0/"))
	t.append(_entry("UI Audio", "Kenney", "https://kenney.nl/assets/ui-audio",
		"CC0 1.0", "https://creativecommons.org/publicdomain/zero/1.0/"))
	t.append(_entry("Casino and slot machine sound effects", "Mixkit", "https://mixkit.co/free-sound-effects/casino/",
		"Mixkit Sound Effects Free License", "https://mixkit.co/license/#sfxFree"))
	for m: String in MUSIC:
		t.append("\"%s\" Kevin MacLeod (%s)\n%s" % [m, _link("incompetech.com", "https://incompetech.com"),
			_hint(_tr("CREDITS_LICENSE") % _link("Creative Commons: By Attribution 4.0", "https://creativecommons.org/licenses/by/4.0/"))])
	t.append(_entry("Chiptune Adventures", "Juhani Junkala", "https://opengameart.org/content/4-chiptunes-adventure",
		"CC0 1.0", "https://creativecommons.org/publicdomain/zero/1.0/"))
	t.append(_hint(_tr("CREDITS_MUSIC_CHANGED")))

	t.append(_header(_tr("CREDITS_UI")))
	t.append(_entry("UI Casual Free #5", "Wenrexa", "https://wenrexa.itch.io/free-ui5",
		"CC0 1.0", "https://creativecommons.org/publicdomain/zero/1.0/"))

	t.append(_header(_tr("CREDITS_FONTS")))
	var ofl := ""
	for f: Array in FONTS:
		var text := FileAccess.get_file_as_string(f[1])
		t.append("%s — %s" % [f[0], text.get_slice("\n", 0)])
		if ofl == "" and text != "":
			ofl = text.substr(text.find("\n") + 1).strip_edges()
	t.append(_tr("CREDITS_OFL"))

	t.append(_header(_tr("CREDITS_ENGINE")))
	t.append(_engine())

	if ofl != "":
		t.append(_header("SIL Open Font License 1.1"))
		t.append(_hint(_escape(ofl)))
	return "\n\n".join(t)


## Godot's license, then each third-party component with its copyright lines and
## license, then the text of each of those licenses.
static func _engine() -> String:
	if _engine_part != "":
		return _engine_part
	var t := PackedStringArray()
	t.append(_tr("CREDITS_GODOT") % _link("godotengine.org", "https://godotengine.org"))
	t.append(_hint(_escape(Engine.get_license_text())))
	t.append(_header(_tr("CREDITS_THIRD_PARTY"), 17))
	var used := {}
	for c: Dictionary in Engine.get_copyright_info():
		var lines := PackedStringArray()
		for p: Dictionary in c.parts:
			for holder: String in p.copyright:
				lines.append("© " + holder)
			lines.append(_tr("CREDITS_LICENSE") % p.license)
			used[p.license] = true
		t.append("%s\n%s" % [c.name, _hint(_escape("\n".join(lines)))])
	var texts: Dictionary = Engine.get_license_info()
	for name: String in texts:
		if used.has(name):
			t.append(_header(name, 15))
			t.append(_hint(_escape(texts[name])))
	_engine_part = "\n\n".join(t)
	return _engine_part


static func _entry(title: String, author: String, url: String, license: String, license_url: String) -> String:
	return "\"%s\" — %s · %s\n%s" % [title, author, _link(url, url), _hint(_tr("CREDITS_LICENSE") % _link(license, license_url))]


static func _header(text: String, size := 20) -> String:
	return "[font_size=%d][color=%s]%s[/color][/font_size]" % [size, GOLD, text]


static func _hint(text: String) -> String:
	return "[color=%s]%s[/color]" % [HINT, text]


static func _link(text: String, url: String) -> String:
	return "[url=%s]%s[/url]" % [url, text]


## License texts contain brackets; shown literally, not as BBCode.
static func _escape(text: String) -> String:
	return text.replace("[", "[lb]")


static func _tr(key: String) -> String:
	return String(TranslationServer.translate(key))
