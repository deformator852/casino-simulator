class_name Visitor
extends Node3D
## A casino guest: walks in, looks for a free machine, gambles until broke,
## bored or out of patience, maybe visits an ATM, then walks out.

enum State { WALK, SIT_IN, PLAY, SIT_OUT, IDLE }

const SPEED := 1.35
const MODELS := ["36", "75"]

var main: Node
var state := State.WALK
var wallet := 0
var spent_total := 0
var won_total := 0
var rounds_left := 0
var leaving := false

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


func setup(m: Node, start: Vector3) -> void:
	main = m
	position = start
	var model := (load(Catalog.CHAR_DIR + MODELS.pick_random() + ".glb") as PackedScene).instantiate()
	add_child(model)
	_ap = CharUtil.get_player(model)
	_ap.animation_finished.connect(_on_anim_finished)
	wallet = randi_range(80, 500)
	if randf() < 0.15:
		wallet *= 4  # high roller
	rounds_left = randi_range(15, 60)
	_jitter = Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))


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
	if rounds_left <= 0:
		_go_home()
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


func _try_reserve(kind: String) -> bool:
	var pick: Dictionary = main.pick_seat(self, kind, _last_target)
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
	_last_target = _target


func _go_home() -> void:
	_release_seat()
	_target = null
	leaving = true
	var street: Vector2i = main.exit_cell()
	_walk_to(street, _despawn, PackedVector3Array([main.cell_center(street) + Vector3(0, 0, 6)]))


func _despawn() -> void:
	main.visitor_left(self)
	queue_free()


## Closing time: finish the current round, then head for the exit.
func last_call() -> void:
	rounds_left = 0


## The casino closed for the night: leave at once.
func leave_now() -> void:
	_release_seat()
	_target = null
	_despawn()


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
	var bet := mini(randi_range(bet_min, bet_max), wallet)
	wallet -= bet
	spent_total += bet
	var payout := _target.play_round(bet, self)
	wallet += payout
	won_total += payout
	rounds_left -= 1
	_timer = float(g.time) * randf_range(0.9, 1.25)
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
	CharUtil.play(_ap, "_Walk")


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
	var step := SPEED * delta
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
