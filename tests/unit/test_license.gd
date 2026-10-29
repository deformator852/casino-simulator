extends TestCase
## License: what each level opens, with a picture for the "new license" banner.


func test_every_level_opens_something_with_a_picture() -> void:
	Lang.setup()  # names come from the translations, as in the game
	for level in range(2, License.MAX_LEVEL + 1):
		var u := License.unlocked(level)
		check(not u.is_empty(), "license %d opens something" % level)
		for e: Dictionary in u:
			check(e.text != "", "a name (license %d)" % level)
			var kind := String(e.picture).get_slice(":", 0)
			check(kind in ["item", "theme", "stars", "hall"], "a known picture: %s" % e.picture)
			if kind == "item":
				check(Catalog.ITEMS.has(String(e.picture).get_slice(":", 1)), "a real item: %s" % e.picture)
		check_eq(License.unlocks(level).size(), u.size(), "the tooltip lists the same (license %d)" % level)


func test_tables_fit_the_levels() -> void:
	check_eq(License.HALLS.size(), License.MAX_LEVEL, "a hall limit per level")
	for level in range(2, License.MAX_LEVEL + 1):
		check(License.GOALS.has(level), "goals for license %d" % level)


func test_titles() -> void:
	check_eq(License.title(4), "", "no title before license 5")
	check_eq(License.title(5), "TITLE_YEAR", "Casino of the Year")
	check_eq(License.title(6), "TITLE_RESORT", "then a world-class resort")
	check_eq(License.MAX_LEVEL, 6, "six licenses")
	var opens := License.unlocked(License.SECOND_CASINO_LEVEL).map(func(u: Dictionary) -> String: return u.text)
	check(opens.has(TranslationServer.translate("LICENSE_SECOND_CASINO")), "the last opens a second casino")
