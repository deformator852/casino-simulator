class_name Visitor
extends Node3D
## A casino guest: walks in, looks for a free machine, gambles until broke,
## bored or out of patience, maybe visits an ATM, then walks out.
## Guests come in kinds (see KINDS); the inspector is a special guest who walks
## from game to game checking payout rates instead of playing.

enum State { WALK, SIT_IN, PLAY, SIT_OUT, IDLE }

const SPEED := 1.35
## Guests hurry to a show that has already started.
const SHOW_SPEED := 2.2
const MODELS := ["36", "75"]
## kind -> wallet range, rounds range, models. Bets and seat choice depend on the
## kind too (see Main.pick_seat and _bet()).
const KINDS := {
	"tourist": {"wallet": [130, 800], "rounds": [15, 60], "models": ["36", "75"]},
	"student": {"wallet": [60, 200], "rounds": [10, 25], "models": ["36", "75"]},
	"regular": {"wallet": [240, 650], "rounds": [30, 70], "models": ["36", "75"]},
	"high_roller": {"wallet": [5000, 13000], "rounds": [20, 40], "models": ["75"]},
	"cheater": {"wallet": [320, 960], "rounds": [15, 40], "models": ["36", "75"]},
	"inspector": {"wallet": [0, 0], "rounds": [0, 0], "models": ["1_Cashier"]},
}
## Seconds the inspector spends at each game.
const INSPECT_TIME := 3.0

var main: Node
var state := State.WALK
var wallet := 0
var spent_total := 0
var won_total := 0
var rounds_left := 0
var leaving := false
var kind := "tourist"
## Character model file name (without .glb), used for its portrait in the HUD.
var model_id := ""

var _ap: AnimationPlayer
var _path := PackedVector3Array()
var _path_i := 0
var _dest_cell := Vector2i(-1, -1)
var _path_tail := PackedVector3Array()
var _arrive_cb := Callable()
var _timer := 0.0
var _idle_cb := Callable()
var _target: Placeable
var _seat := -1
var _last_target: Placeable
var _lose_streak := 0
var _no_seat_tries := 0
var _used_atm := false
var _yaw_goal := 0.0
var _jitter := Vector3.ZERO
var _tween: Tween
var _inspect_queue: Array[Placeable] = []
var _oriental_bonus := false  # longer stay in an oriental hall is granted once
var _watching := false  # walking to or standing at a spot in front of the stage


func setup(m: Node, start: Vector3, guest_kind := "tourist") -> void:
	main = m
	position = start
	kind = guest_kind
	var k: Dictionary = KINDS[kind]
	model_id = (k.models as Array).pick_random()
	var model := (load(Catalog.CHAR_DIR + model_id + ".glb") as PackedScene).instantiate()
	add_child(model)
	_ap = CharUtil.get_player(model)
	_ap.animation_finished.connect(_on_anim_finished)
	wallet = randi_range(k.wallet[0], k.wallet[1])
	rounds_left = randi_range(k.rounds[0], k.rounds[1])
	_jitter = Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
	match kind:
		"high_roller":
			_add_tag("VIP", Hud.GOLD)
		"inspector":
			_add_tag(tr("TAG_INSPECTOR"), Color(0.55, 0.8, 1.0))


## Floating label above the head (high rollers and the inspector).
func _add_tag(text: String, color: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.modulate = color
	l.font_size = 30
	l.outline_size = 8
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = Vector3(0, 2.15, 0)
	add_child(l)


## The inspector checks these games one by one, then leaves.
func start_inspection(targets: Array[Placeable]) -> void:
	_inspect_queue = targets


func enter(street_cell: Vector2i) -> void:
	_set_path(PackedVector3Array([main.cell_center(street_cell)]))
	_arrive_cb = _decide


func get_target() -> Placeable:
	return _target


# --- decisions ---------------------------------------------------------------

func _decide() -> void:
	_target = null
	_seat = -1
	if leaving:
		return
	if kind == "inspector":
		_inspect_next()
		return
	if rounds_left <= 0:
		_go_home()
		return
	var spot: Variant = main.take_show_spot(self)
	if spot != null:
		_watching = true
		_walk_to(spot, _watch)
		return
	if wallet < main.min_bet():
		if not _used_atm and randf() < 0.7 and _try_reserve("atm"):
			_walk_to(_target.seats[_seat].access, _on_reach_seat)
		else:
			_go_home()
		return
	if _try_reserve("game"):
		_no_seat_tries = 0
		_walk_to(_target.seats[_seat].access, _on_reach_seat)
		return
	_no_seat_tries += 1
	if _no_seat_tries > 4:
		main.visitor_turned_away(self)
		_go_home()
		return
	if _no_seat_tries == 1:
		main.float_text(global_position + Vector3.UP * 2.1, tr("FLOAT_WAITING"), Color(1, 0.85, 0.5), 32)
	_walk_to(main.random_free_cell(), func() -> void: _idle(randf_range(2.0, 4.0), _decide))


func _inspect_next() -> void:
	while not _inspect_queue.is_empty() and not is_instance_valid(_inspect_queue[0]):
		_inspect_queue.pop_front()
	if _inspect_queue.is_empty() or rounds_left < 0:
		_go_home()
		return
	var obj: Placeable = _inspect_queue.pop_front()
	var spot: Vector2i = obj.seats[0].access if obj.seats.size() > 0 else main.world_to_cell(obj.position)
	_walk_to(spot, func() -> void:
		if not is_instance_valid(obj) or obj.removed:
			_inspect_next()
			return
		_yaw_goal = atan2(obj.position.x - position.x, obj.position.z - position.z)
		rotation.y = _yaw_goal
		state = State.IDLE
		_timer = INSPECT_TIME
		CharUtil.play(_ap, "_TalkGestureActive", 0.3, true)
		_idle_cb = func() -> void:
			if is_instance_valid(obj) and not obj.removed:
				main.inspector_check(self, obj)
			_inspect_next())


## A show started: leave the game (or the way to it) to watch.
func join_show() -> void:
	if leaving or kind == "inspector" or _watching:
		return
	match state:
		State.SIT_IN, State.PLAY:
			_stand_up(true)
		State.WALK, State.IDLE:
			_release_seat()
			_decide()


func _watch() -> void:
	if not _watching:
		_decide()
		return
	var stage: Vector3 = main.show_stage_position()
	_yaw_goal = atan2(stage.x - position.x, stage.z - position.z)
	rotation.y = _yaw_goal
	state = State.IDLE
	_timer = INF
	CharUtil.play(_ap, ["_Clap", "_Happy", "_TalkGestureListen"].pick_random(), 0.3, true, true)


## The show is over: back to the games (a guest still on the way turns back on arrival).
func stop_watching() -> void:
	if not _watching:
		return
	_watching = false
	if state == State.IDLE:
		_decide()


func _try_reserve(seat_kind: String) -> bool:
	# The last game may have been sold or moved since (a moved one is a new object).
	var avoid: Placeable = _last_target if is_instance_valid(_last_target) else null
	var pick: Dictionary = main.pick_seat(self, seat_kind, avoid)
	if pick.is_empty():
		return false
	_target = pick.obj
	_seat = pick.idx
	_target.seats[_seat].occupant = self
	return true


func _release_seat() -> void:
	if _target != null and is_instance_valid(_target) and _seat >= 0:
		if _target.seats[_seat].occupant == self:
			_target.seats[_seat].occupant = null
	_last_target = _target if is_instance_valid(_target) else null


func _go_home() -> void:
	_release_seat()
	_target = null
	leaving = true
	var street: Vector2i = main.exit_cell()
	_walk_to(street, _despawn, PackedVector3Array([main.cell_center(street) + Vector3(0, 0, 6)]))


func _despawn() -> void:
	main.visitor_left(self)
	queue_free()


## Called by the target when it is sold while reserved or in use.
func on_target_removed() -> void:
	match state:
		State.SIT_IN, State.PLAY:
			_stand_up(false)
		State.WALK, State.IDLE:
			if not leaving:
				_decide()


# --- seats -------------------------------------------------------------------

func _on_reach_seat() -> void:
	if _target == null or not is_instance_valid(_target) or _target.removed:
		_decide()
		return
	var s: Dictionary = _target.seats[_seat]
	state = State.SIT_IN
	CharUtil.play(_ap, s.anim)
	var yaw: float = rotation.y + wrapf(s.yaw - rotation.y, -PI, PI)
	var tw := _new_tween().set_parallel()
	tw.tween_property(self, "position", s.pos, 0.45)
	tw.tween_property(self, "rotation:y", yaw, 0.45)
	tw.chain().tween_callback(_on_seated)


func _on_seated() -> void:
	if _target == null or not is_instance_valid(_target):
		_stand_up(false)
		return
	state = State.PLAY
	if _target.def.game.type == "atm":
		_timer = 3.0
	else:
		_timer = randf_range(0.5, 1.5)
		if not _oriental_bonus and main.hall_bonus_of(_target) == "oriental":
			_oriental_bonus = true
			rounds_left = roundi(rounds_left * 1.5)


func _play_tick() -> void:
	var g: Dictionary = _target.def.game
	if g.type == "atm":
		var cash := randi_range(80, 250)
		wallet += cash
		_used_atm = true
		main.on_atm(_target, cash)
		_stand_up(true)
		return
	var bet_min: int = g.bet[0]
	var bet_max: int = g.bet[1]
	if wallet < bet_min or rounds_left <= 0 or randf() < 0.03:
		_stand_up(true)
		return
	var bet := mini(_bet(bet_min, bet_max), wallet)
	wallet -= bet
	spent_total += bet
	var payout := _target.play_round(bet, self)
	wallet += payout
	won_total += payout
	rounds_left -= 1
	_timer = float(g.time) * randf_range(0.9, 1.25)
	if kind == "cheater" and main.try_catch_cheater(self, _target):
		return
	# Guests may notice a rigged machine and walk away (regulars notice sooner).
	var rig: float = _target.rigging()
	if rig > 0.0 and randf() < rig * (3.0 if kind == "regular" else 1.5):
		main.on_rig_noticed(self, _target)
		rounds_left = 0
	if payout >= bet * 5:
		_lose_streak = 0
		CharUtil.play(_ap, "_Slot_Win" if _seated() else "_Happy", 0.25, false)
	elif payout == 0:
		_lose_streak += 1
		if _lose_streak >= 4 and randf() < 0.4:
			_lose_streak = 0
			CharUtil.play(_ap, "_Slot_Lose" if _seated() else "_Sad", 0.25, false)
	else:
		_lose_streak = 0


## High rollers always bet the table maximum; VIP halls double every bet.
func _bet(bet_min: int, bet_max: int) -> int:
	var bet := bet_max if kind == "high_roller" else randi_range(bet_min, bet_max)
	if kind == "student":
		bet = bet_min
	return bet * main.bet_multiplier(_target)


## Caught cheaters are escorted out at once.
func throw_out() -> void:
	rounds_left = 0
	_stand_up(true)


## Whether the current seat is a chair (some games are played standing).
func _seated() -> bool:
	return _target.seats[_seat].anim == "_Slot_Sitting"


func _stand_up(release: bool) -> void:
	if release:
		_release_seat()
	else:
		_last_target = null
	var back: Vector3 = main.cell_center(main.world_to_cell(position))
	if _target != null and is_instance_valid(_target) and _seat >= 0:
		back = main.cell_center(_target.seats[_seat].access)
	_target = null
	_seat = -1
	state = State.SIT_OUT
	CharUtil.play(_ap, "_Walk")
	var tw := _new_tween()
	tw.tween_property(self, "position", back, 0.45)
	tw.tween_callback(_decide)


func _new_tween() -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	return _tween


func _on_anim_finished(_anim_name: StringName) -> void:
	if state == State.PLAY and _target != null and is_instance_valid(_target) and _seat >= 0:
		CharUtil.play(_ap, _target.seats[_seat].anim)


# --- movement ----------------------------------------------------------------

func _walk_to(cell: Vector2i, cb: Callable, tail := PackedVector3Array()) -> void:
	_dest_cell = cell
	_path_tail = tail
	_arrive_cb = cb
	var p: PackedVector3Array = main.find_path(position, cell)
	if p.is_empty():
		p = PackedVector3Array([main.cell_center(cell)])
	_set_path(p + tail)


func _set_path(p: PackedVector3Array) -> void:
	_path = p
	# Small per-visitor offset on intermediate points so crowds don't walk single file.
	for i in _path.size() - 1:
		_path[i] += _jitter
	_path_i = 0
	state = State.WALK
	CharUtil.play(_ap, "_WalkFast" if _watching else "_Walk")


## Re-plans the current walk after the grid changed.
func repath() -> void:
	if state != State.WALK or _dest_cell.x < 0:
		return
	var p: PackedVector3Array = main.find_path(position, _dest_cell)
	if not p.is_empty():
		var cb := _arrive_cb
		_set_path(p + _path_tail)
		_arrive_cb = cb


func _idle(t: float, cb: Callable) -> void:
	state = State.IDLE
	_timer = t
	_idle_cb = cb
	CharUtil.play(_ap, "_TalkGestureListen", 0.3, true, true)


func _process(delta: float) -> void:
	match state:
		State.WALK:
			_move(delta)
		State.PLAY:
			_timer -= delta
			if _timer <= 0.0:
				_play_tick()
		State.IDLE:
			_timer -= delta
			if _timer <= 0.0:
				var cb := _idle_cb
				_idle_cb = Callable()
				cb.call()


func _move(delta: float) -> void:
	if _path_i >= _path.size():
		return
	var goal := _path[_path_i]
	var to := goal - position
	to.y = 0.0
	var dist := to.length()
	var step := (SHOW_SPEED if _watching else SPEED) * delta
	if dist <= step:
		position = goal
		_path_i += 1
		if _path_i >= _path.size():
			var cb := _arrive_cb
			_arrive_cb = Callable()
			state = State.IDLE
			_timer = INF
			if cb.is_valid():
				cb.call()
			return
	else:
		position += to / dist * step
		_yaw_goal = atan2(to.x, to.z)
	rotation.y = lerp_angle(rotation.y, _yaw_goal, 1.0 - exp(-12.0 * delta))
