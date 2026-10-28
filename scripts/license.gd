class_name License
## Casino license levels: higher ones unlock pricier games, themes and more halls.
## The next level comes once all its goals are met (see Main._check_license()).
## Items name their level in the catalog ("license", 1 when absent).

const MAX_LEVEL := 4
## Halls allowed at each level (index = level - 1).
const HALLS := [2, 3, 5, 8]
## Themes by the level that unlocks them.
const THEMES := {"retro": 2, "oriental": 2, "vip": 3}
## Goals to reach each level: [kind, target]. profit: casino profit over the last
## 7 days; halls: open halls; reputation; theme: halls with a working theme bonus;
## tournament: poker tournaments held.
const GOALS := {
	2: [["profit", 20000], ["halls", 2]],
	3: [["profit", 60000], ["reputation", 60], ["theme", 1]],
	4: [["profit", 150000], ["halls", 4], ["tournament", 1]],
}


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


## What reaching `level` unlocks: game and item names, themes, the hall limit.
static func unlocks(level: int) -> Array[String]:
	var out: Array[String] = []
	for id: String in Catalog.ITEMS:
		var d: Dictionary = Catalog.ITEMS[id]
		if d.category != "" and item_level(id) == level:
			out.append(TranslationServer.translate(d.name))
	for t in Catalog.THEMES:
		if theme_level(t[0]) == level:
			out.append(TranslationServer.translate("LICENSE_THEME") % TranslationServer.translate(t[1]))
	if HALLS[level - 1] > HALLS[level - 2]:
		out.append(TranslationServer.translate("LICENSE_HALLS") % HALLS[level - 1])
	return out
