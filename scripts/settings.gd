class_name Settings
## Player preferences stored in user://settings.cfg (language, UI theme, ...).

const PATH := "user://settings.cfg"
const SECTION := "general"


static func get_value(key: String, default: Variant = null) -> Variant:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return default
	return cfg.get_value(SECTION, key, default)


static func set_value(key: String, value: Variant) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value(SECTION, key, value)
	cfg.save(PATH)
