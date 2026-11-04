class_name SaveGame
## Saved games in SLOTS slots, user://saves/slot_<n>.json. Every game is played
## in a slot (active_slot): Main writes it from the pause menu, at the end of
## every day and on quitting. The game starts by continuing the latest save.

const SLOTS := 5
const SAVES_DIR := "user://saves/"
## Before slots there was a single save; it becomes slot 1.
const LEGACY_PATH := "user://save.json"
const VERSION := 1

## Off in test scripts so they never read or overwrite the player's saves.
static var enabled := true
## Where the slots live; a test that really saves points this somewhere else.
static var dir := SAVES_DIR
## The slot the current game is saved to (1..SLOTS).
static var active_slot := 1
## What the next start of the main scene does: 0 continues the latest save,
## n > 0 loads slot n, n < 0 starts a new game in slot -n.
static var next_start := 0


static func path(slot: int) -> String:
	return dir + "slot_%d.json" % slot


static func exists(slot: int) -> bool:
	return enabled and FileAccess.file_exists(path(slot))


static func write(slot: int, data: Dictionary) -> bool:
	if not enabled:
		return false
	DirAccess.make_dir_recursive_absolute(dir)
	data.version = VERSION
	data.saved_at = Time.get_unix_time_from_system()
	# Into a side file first: a crash or a full disk mid-write must not cost the
	# slot, the only copy of this game.
	var side := path(slot) + ".tmp"
	var f := FileAccess.open(side, FileAccess.WRITE)
	if f == null:
		return false
	var written := f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if not written:
		DirAccess.remove_absolute(side)
		return false
	return DirAccess.rename_absolute(side, path(slot)) == OK


## The saved game in `slot`, or {} when there is none (or it is from an unknown version).
static func read(slot: int) -> Dictionary:
	if not exists(slot):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path(slot)))
	if d is Dictionary and int(d.get("version", 0)) == VERSION:
		return d
	return {}


## The most recently saved slot, 0 if there are no saves.
static func latest_slot() -> int:
	_migrate_legacy()
	var best := 0
	var best_at := -1.0
	for slot in range(1, SLOTS + 1):
		var d := read(slot)
		if d.is_empty():
			continue
		var at := float(d.get("saved_at", 0.0))
		if at > best_at:
			best = slot
			best_at = at
	return best


static func first_free_slot() -> int:
	for slot in range(1, SLOTS + 1):
		if not exists(slot):
			return slot
	return 1


static func _migrate_legacy() -> void:
	if not enabled or not FileAccess.file_exists(LEGACY_PATH) or exists(1):
		return
	DirAccess.make_dir_recursive_absolute(dir)
	DirAccess.rename_absolute(LEGACY_PATH, path(1))
