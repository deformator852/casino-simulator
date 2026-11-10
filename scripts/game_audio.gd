class_name GameAudio
extends Node
## Sound and music. The game asks for a sound by name (play("slot_spin", where));
## a name stands for a few recordings picked at random. Sounds in the world are
## positional (louder near the camera); too many of one kind at once are skipped, so
## a full casino at high speed stays a hum, not a roar. Music comes from the casino
## radio: a few stations (STATIONS), each a shuffled playlist; the player switches
## them, "off" is silence. Volumes are per bus (Master, Music, SFX); they and the
## station are kept in Settings.
## Every Button in the game clicks: buttons are found as they enter the tree.

const DIR := "res://assets/audio/"
## name -> [recordings], how many may play at once, base volume (dB); optional
## "gap": seconds (real time) before the same sound may start again, "cut": seconds
## after which it fades out. Slots run a round every few seconds each: without gaps
## and cuts a hall of them is one endless whirr.
const SOUNDS := {
	"slot_spin": {"files": ["mixkit/slot-spin.mp3"], "max": 1, "db": -17.0, "gap": 3.0, "cut": 1.2},
	"win_small": {"files": ["mixkit/win-small.mp3", "mixkit/coin-prize.mp3"], "max": 1, "db": -14.0, "gap": 3.0},
	"win_big": {"files": ["mixkit/win-big.mp3"], "max": 1, "db": -6.0, "gap": 2.0},
	"jackpot": {"files": ["mixkit/jackpot.mp3"], "max": 1, "db": 0.0, "flat": true},
	"cards": {"files": ["kenney/card-place-1.ogg", "kenney/card-place-2.ogg", "kenney/card-place-3.ogg",
		"kenney/card-slide-1.ogg", "kenney/card-slide-2.ogg"], "max": 2, "db": -6.0, "gap": 0.8},
	"shuffle": {"files": ["kenney/card-shuffle.ogg"], "max": 1, "db": -4.0},
	"chips": {"files": ["kenney/chips-stack-1.ogg", "kenney/chips-stack-2.ogg", "kenney/chips-stack-3.ogg",
		"kenney/chip-lay-1.ogg", "kenney/chip-lay-2.ogg", "kenney/chips-collide-1.ogg", "kenney/chips-collide-2.ogg"],
		"max": 2, "db": -6.0, "gap": 0.8},
	"dice": {"files": ["kenney/dice-throw-1.ogg", "kenney/dice-throw-2.ogg", "kenney/dice-throw-3.ogg"], "max": 1, "db": -6.0, "gap": 1.0},
	"roulette": {"files": ["mixkit/roulette-ball.mp3"], "max": 1, "db": -10.0, "gap": 2.0, "cut": 2.5},
	"coins": {"files": ["mixkit/coins.mp3"], "max": 2, "db": -6.0},
	# Interface and announcements: not in the world, always at full volume.
	"click": {"files": ["kenney/ui-click1.ogg", "kenney/ui-click2.ogg", "kenney/ui-click3.ogg"], "max": 2, "db": -6.0, "flat": true},
	"buy": {"files": ["mixkit/coins.mp3"], "max": 1, "db": -6.0, "flat": true},
	"task_done": {"files": ["mixkit/task-done.mp3"], "max": 1, "db": -4.0, "flat": true},
	"license_up": {"files": ["mixkit/license-up.mp3"], "max": 1, "db": -2.0, "flat": true},
}
## Radio stations in the order the switch goes through them: name key, color (of
## the switch and its card), tracks [file, title]. `loop`: the tracks are short loops, each plays this long (s).
const STATIONS := {
	"lounge": {"name": "RADIO_LOUNGE", "color": Color("c79bff"), "tracks": [
		["music/lobby_time.ogg", "Lobby Time"], ["music/bossa_antigua.ogg", "Bossa Antigua"],
		["music/local_forecast_elevator.ogg", "Local Forecast - Elevator"], ["music/smooth_lovin.ogg", "Smooth Lovin"],
		["music/ether_vox.ogg", "Ether Vox"], ["music/cool_vibes.ogg", "Cool Vibes"]]},
	"swing": {"name": "RADIO_SWING", "color": Color("ffb44d"), "tracks": [
		["music/hep_cats.ogg", "Hep Cats"], ["music/bass_walker.ogg", "Bass Walker"],
		["music/george_street_shuffle.ogg", "George Street Shuffle"], ["music/hot_swing.ogg", "Hot Swing"],
		["music/jazz_brunch.ogg", "Jazz Brunch"]]},
	"retro": {"name": "RADIO_RETRO", "color": Color("4fe3c1"), "loop": 150.0, "tracks": [
		["music/chip_stage_1.ogg", "Chiptune Adventures: Stage 1"], ["music/chip_stage_2.ogg", "Chiptune Adventures: Stage 2"],
		["music/chip_stage_select.ogg", "Chiptune Adventures: Stage Select"]]},
	"off": {"name": "RADIO_OFF", "color": Color(0.72, 0.73, 0.78), "tracks": []},
}
const DEFAULT_STATION := "lounge"
const MUSIC_DB := -9.0  # the music sits under the sounds
## Volume per bus, 0..1, when the player hasn't set one: half the sound overall.
const DEFAULTS := {"Master": 0.5, "Music": 1.0, "SFX": 1.0}
const BUSES := ["Master", "Music", "SFX"]
## How far positional sounds carry: full volume within UNIT_SIZE m of the camera
## (it hangs 15-25 m above the floor), fading out by MAX_DISTANCE.
const UNIT_SIZE := 9.0
const MAX_DISTANCE := 45.0
const CUT_FADE := 0.3

var _streams := {}  # file -> AudioStream
var _playing := {}  # name -> players still sounding
var _last_start := {}  # name -> Time.get_ticks_msec() of its last start (see "gap")
var _music: AudioStreamPlayer
var _playlist: Array = []
var _station := DEFAULT_STATION
var _loop_timer: Timer  # ends a looping track (see "loop" in STATIONS)

## A track started on the radio (title "" when the radio is off).
signal track_started(station: String, title: String)


static func saved_station() -> String:
	var id := String(Settings.get_value("radio", DEFAULT_STATION))
	return id if STATIONS.has(id) else DEFAULT_STATION


static func volume(bus: String) -> float:
	return float(Settings.get_value("vol_" + bus.to_lower(), DEFAULTS[bus]))


## Sets a bus's volume (0..1) and remembers it.
static func set_volume(bus: String, value: float) -> void:
	Settings.set_value("vol_" + bus.to_lower(), clampf(value, 0.0, 1.0))
	_apply(bus)


static func _apply(bus: String) -> void:
	var i := AudioServer.get_bus_index(bus)
	var v := volume(bus)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(i, v <= 0.001)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # music and clicks go on in the paused menu
	for bus: String in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
		_apply(bus)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	_music.volume_db = MUSIC_DB
	_music.finished.connect(_next_track)
	add_child(_music)
	_loop_timer = Timer.new()
	_loop_timer.one_shot = true
	_loop_timer.timeout.connect(_next_track)
	add_child(_loop_timer)
	set_station(saved_station())
	get_tree().node_added.connect(_on_node_added)
	for b in get_tree().root.find_children("*", "BaseButton", true, false):
		_on_node_added(b)


## Stops everything on the way out, so no stream is left playing as the game quits.
func _exit_tree() -> void:
	_music.stop()
	_music.stream = null
	for p in get_children():
		if p is AudioStreamPlayer or p is AudioStreamPlayer3D:
			p.call("stop")


## Plays sound `name`, at `where` in the world (a Vector3) or flat (null).
func play(name: String, where: Variant = null) -> void:
	# A button's click comes after its own handler, which may have just closed the game
	# (a load, the main menu): there is nothing left to play it in.
	if not is_inside_tree():
		return
	var s: Dictionary = SOUNDS[name]
	var list: Array = _playing.get(name, [])
	list = list.filter(func(p: Variant) -> bool: return is_instance_valid(p))
	if list.size() >= int(s.max):
		return
	var now := Time.get_ticks_msec()
	if s.has("gap") and now - int(_last_start.get(name, -100000)) < float(s.gap) * 1000.0:
		return
	_last_start[name] = now
	var stream := _stream(DIR + (s.files as Array).pick_random())
	var player: Node
	if where is Vector3 and not s.get("flat", false):
		var p3 := AudioStreamPlayer3D.new()
		p3.stream = stream
		p3.unit_size = UNIT_SIZE
		p3.max_distance = MAX_DISTANCE
		p3.volume_db = s.db
		p3.bus = "SFX"
		p3.position = where
		player = p3
	else:
		var p2 := AudioStreamPlayer.new()
		p2.stream = stream
		p2.volume_db = s.db
		p2.bus = "SFX"
		player = p2
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	player.call("play")
	player.connect("finished", player.queue_free)
	if s.has("cut"):
		var tw := player.create_tween().set_ignore_time_scale(true)
		tw.tween_interval(float(s.cut))
		tw.tween_property(player, "volume_db", float(s.db) - 40.0, CUT_FADE)
		tw.tween_callback(player.queue_free)
	list.append(player)
	_playing[name] = list


func _stream(path: String) -> AudioStream:
	if not _streams.has(path):
		_streams[path] = load(path)
	return _streams[path]


## Tunes the radio to station `id` (remembered) and starts its music.
func set_station(id: String) -> void:
	_station = id if STATIONS.has(id) else DEFAULT_STATION
	Settings.set_value("radio", _station)
	_playlist.clear()
	_next_track()


## The next station after the current one, round the list.
func next_station() -> void:
	var ids := STATIONS.keys()
	set_station(ids[(ids.find(_station) + 1) % ids.size()])


func station() -> String:
	return _station


func _next_track() -> void:
	_loop_timer.stop()
	var st: Dictionary = STATIONS[_station]
	if (st.tracks as Array).is_empty():
		_music.stop()
		track_started.emit(_station, "")
		return
	if _playlist.is_empty():
		_playlist = (st.tracks as Array).duplicate()
		_playlist.shuffle()
	var track: Array = _playlist.pop_back()
	var stream := _stream(DIR + track[0])
	var looping := st.has("loop")
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = looping
	_music.stream = stream
	_music.play()
	if looping:
		_loop_timer.start(float(st.loop))
	track_started.emit(_station, track[1])


func _on_node_added(n: Node) -> void:
	var b := n as BaseButton
	if b and not b.has_meta("silent"):
		b.pressed.connect(func() -> void: play("click"))
