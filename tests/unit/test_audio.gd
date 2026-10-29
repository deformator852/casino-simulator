extends TestCase
## GameAudio: every named sound has its files, volumes default to half and are remembered.


func test_every_sound_and_track_exists() -> void:
	for name: String in GameAudio.SOUNDS:
		for f: String in GameAudio.SOUNDS[name].files:
			check(ResourceLoader.exists(GameAudio.DIR + f), "%s: %s" % [name, f])
	for id: String in GameAudio.STATIONS:
		for t: Array in GameAudio.STATIONS[id].tracks:
			check(ResourceLoader.exists(GameAudio.DIR + t[0]), "%s: %s" % [id, t[0]])
	check(GameAudio.STATIONS.has(GameAudio.DEFAULT_STATION), "the default station exists")


func test_volume_defaults_and_is_kept() -> void:
	var before = Settings.get_value("vol_master", "unset")
	if before is String:
		check_eq(GameAudio.volume("Master"), 0.5, "half the sound by default")
	GameAudio.set_volume("Master", 0.3)
	check_near(GameAudio.volume("Master"), 0.3, 0.001, "remembered")
	GameAudio.set_volume("Master", 1.7)
	check_eq(GameAudio.volume("Master"), 1.0, "at most full")
	Settings.set_value("vol_master", GameAudio.DEFAULTS.Master if before is String else before)


func test_too_many_of_a_kind_are_skipped() -> void:
	var a := GameAudio.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(a)
	for i in 10:
		a.play("slot_spin", Vector3.ZERO)
	var spins := a.get_children().filter(func(n: Node) -> bool: return n is AudioStreamPlayer3D).size()
	check_eq(spins, int(GameAudio.SOUNDS.slot_spin.max), "capped")
	a.free()


func test_radio_goes_round_the_stations() -> void:
	var before := GameAudio.saved_station()
	var a := GameAudio.new()
	var heard := []
	a.track_started.connect(func(st: String, title: String) -> void: heard.append([st, title]))
	(Engine.get_main_loop() as SceneTree).root.add_child(a)
	for i in GameAudio.STATIONS.size():
		a.next_station()
	check_eq(a.station(), before, "all the way round")
	check_eq(heard.size(), GameAudio.STATIONS.size() + 1, "a track (or silence) on each")
	a.set_station("off")
	check_eq(heard[-1][1], "", "off is silence")
	check_eq(GameAudio.saved_station(), "off", "remembered")
	a.set_station(before)
	a.free()
