class_name License
## Casino license levels: higher ones unlock pricier games, themes and more halls.
## The next level comes once all its goals are met (see Main._check_license()).
## Items name their level in the catalog ("license", 1 when absent).

const MAX_LEVEL := 6
## Halls allowed at each level (index = level - 1).
const HALLS := [2, 3, 5, 8, 8, 8]
## Themes by the level that unlocks them.
const THEMES := {"retro": 2, "oriental": 2, "vip": 3}
## Goals to reach each level: [kind, target]. profit: casino profit over the last
## 7 days; halls: open halls; reputation; theme: halls with a working theme bonus;
## tournament: poker tournaments held; stars: the rating; tasks: weekly tasks done;
## clean: days in a row without an inspector's fine.
const GOALS := {
	2: [["profit", 20000], ["halls", 2]],
	3: [["profit", 60000], ["reputation", 60], ["theme", 1]],
	4: [["profit", 150000], ["halls", 4], ["tournament", 1]],
	5: [["profit", 300000], ["stars", 5], ["halls", 6], ["tasks", 10]],
	6: [["profit", 500000], ["halls", 8], ["reputation", 75], ["clean", 7]],
}
## Titles the casino earns with a license: level -> [name key, unlock text key, records key].
const TITLES := {
	5: ["TITLE_YEAR", "LICENSE_TOP_TITLE", "title_week"],
	6: ["TITLE_RESORT", "LICENSE_RESORT_TITLE", "resort_week"],
}
## What the last license opens besides its title (the second casino).
const SECOND_CASINO_LEVEL := 6


## The casino's title at `level` ("" before the first one): the highest earned.
static func title(level: int) -> String:
	var best := ""
	for l: int in TITLES:
		if level >= l:
			best = TITLES[l][0]
	return best


static func item_level(id: String) -> int:
	return Catalog.ITEMS[id].get("license", 1)


static func theme_level(theme: String) -> int:
	return THEMES.get(theme, 1)


## The lowest level that allows `count` halls.
static func level_for_halls(count: int) -> int:
	for i in HALLS.size():
		if HALLS[i] >= count:
			return i + 1
	return MAX_LEVEL


## What reaching `level` unlocks, as names (the license panel's tooltip).
static func unlocks(level: int) -> Array[String]:
	var out: Array[String] = []
	for u in unlocked(level):
		out.append(u.text)
	return out


## What reaching `level` unlocks: [{text, picture}], where picture is a HUD picture
## spec ("item:<id>", "theme:<id>", "stars:<upgrade level>", "hall").
static func unlocked(level: int) -> Array[Dictionary]:
	var tr := TranslationServer.translate
	var out: Array[Dictionary] = []
	for id: String in Catalog.ITEMS:
		var d: Dictionary = Catalog.ITEMS[id]
		if d.category != "" and item_level(id) == level:
			out.append({"text": tr.call(d.name), "picture": "item:" + id})
	for t in Catalog.THEMES:
		if theme_level(t[0]) == level:
			out.append({"text": tr.call("LICENSE_THEME") % tr.call(t[1]), "picture": "theme:" + t[0]})
	if HALLS[level - 1] > HALLS[level - 2]:
		out.append({"text": tr.call("LICENSE_HALLS") % HALLS[level - 1], "picture": "hall"})
	for l in Upgrades.LICENSE.size():
		if l > 0 and Upgrades.LICENSE[l] == level and level > 1:
			out.append({"text": tr.call("LICENSE_UPGRADE") % tr.call("UPGRADE_%d" % l), "picture": "stars:%d" % l})
	if TITLES.has(level):
		out.append({"text": tr.call(TITLES[level][1]), "picture": "hall"})
	if level == SECOND_CASINO_LEVEL:
		out.append({"text": tr.call("LICENSE_SECOND_CASINO"), "picture": "hall"})
	return out
