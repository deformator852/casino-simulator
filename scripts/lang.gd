class_name Lang
## Language setup and switching. Translations live in res://locale/translations.csv
## and are registered at runtime, so no project settings are required.

## [code, native name]
const LANGUAGES := [["en", "English"], ["uk", "Українська"], ["ru", "Русский"]]


static func setup() -> void:
	for l in LANGUAGES:
		var path := "res://locale/translations.%s.translation" % l[0]
		if ResourceLoader.exists(path):
			TranslationServer.add_translation(load(path))
	var lang: String = Settings.get_value("language", "")
	if lang == "":
		lang = OS.get_locale_language()
	if _index(lang) < 0:
		lang = "en"
	TranslationServer.set_locale(lang)


static func current_index() -> int:
	return maxi(_index(TranslationServer.get_locale()), 0)


static func set_language(code: String) -> void:
	TranslationServer.set_locale(code)
	Settings.set_value("language", code)


static func _index(code: String) -> int:
	for i in LANGUAGES.size():
		if code.begins_with(LANGUAGES[i][0]):
			return i
	return -1
