class_name Visitor
extends Node3D
## A casino guest: walks in, looks for a free machine, gambles until broke,
## bored or out of patience, maybe visits an ATM, then walks out.
## Guests come in kinds (see KINDS); the inspector is a special guest who walks
## from game to game checking payout rates instead of playing.

enum State { WALK, SIT_IN, PLAY, SIT_OUT, IDLE }

const SPEED := 1.35
const MODELS := ["36", "75"]
## kind -> wallet range, rounds range, models. Bets and seat choice depend on the
## kind too (see Main.pick_seat and _bet()).
const KINDS := {
	# "cc": put together from parts (CreativeGuest); listed more often to come more often.
	"tourist": {"wallet": [130, 800], "rounds": [15, 60], "models": ["36", "75", "cc", "cc", "cc"]},
	"student": {"wallet": [60, 200], "rounds": [10, 25], "models": ["36", "75", "cc", "cc", "cc"]},
	"regular": {"wallet": [240, 650], "rounds": [30, 70], "models": ["36", "75", "cc", "cc"]},
	"high_roller": {"wallet": [5000, 13000], "rounds": [20, 40], "models": ["75", "cc"]},
	# A celebrity (4+ stars, see Rating): plays like a high roller, draws a crowd while
	# inside, and his mood moves the reputation when he leaves.
	"celebrity": {"wallet": [15000, 30000], "rounds": [45, 75], "models": ["75"]},
	# Comes once a week to a 5-star casino (see Rating): bets far over the limits.
	"millionaire": {"wallet": [80000, 150000], "rounds": [60, 100], "models": ["75"]},
	"cheater": {"wallet": [320, 960], "rounds": [15, 40], "models": ["36", "75", "cc"]},
	# Card counter: plays fair but wins at the card tables (see Placeable.COUNTER_RTP).
	"counter": {"wallet": [500, 1500], "rounds": [30, 60], "models": ["36", "75", "cc"]},
	# Comes for a match (Sportsbook.fan_due): bets at the sportsbook only.
	"fan": {"wallet": [80, 450], "rounds": [6, 12], "models": ["36", "75", "cc", "cc"]},
	"inspector": {"wallet": [0, 0], "rounds": [0, 0], "models": ["1_Cashier"]},
	# A guard who left his post to walk a guest out (see escort()); not a guest himself.
	"guard": {"wallet": [0, 0], "rounds": [0, 0], "models": ["18_Security"]},
}
## Needs grow while the guest is inside (points per second, 0..100). From NEED_SEEK the
## guest looks for the service between rounds; from NEED_INTERRUPT he leaves the game
## for it if the casino has one; at NEED_LEAVE he gives up and goes home.
const NEED_RATES := {"drink": 0.8, "toilet": 0.5}
const NEED_START := {"drink": 40.0, "toilet": 30.0}
const NEED_SERVICE := {"drink": "bar", "toilet": "toilet"}
const NEED_SEEK := 70.0
const NEED_INTERRUPT := 80.0
const NEED_LEAVE := 100.0
## Mood (0..100) is how the guest feels about the casino; when he leaves it pulls
## the reputation towards it (see Main.visitor_left()).
const NEEDS_STEP := 0.25
## Who a save keeps (guards and inspectors come with their own plans).
const SAVED_KINDS := ["tourist", "student", "regular", "high_roller", "celebrity", "millionaire", "cheater", "counter", "fan"]
const RESTORE_WAIT := 2.0
## High rollers bet from this share of the table maximum up to it: big bets, but not
## every round the same all-in, so one lucky guest swings the day less.
const RICH_BET_FROM := 0.6
const PUSH_SPEED := 6.0  # m/s, stepping out of the way of something just placed
const MOOD_START := 65.0
const MOOD_NEED_MET := 12.0
const MOOD_NEED_DRAIN := 0.3  # per second per need past NEED_SEEK
const MOOD_NO_SERVICE := 10.0  # looked for a bar/restroom and there is none
const MOOD_SERVICE_BUSY := 3.0  # there is one, but every seat is taken
const MOOD_GAVE_UP := 15.0
const MOOD_WAITING := 4.0  # each failed look for a free game
const MOOD_BIG_WIN := 4.0
const MOOD_RIGGED := 30.0
## Seconds the inspector spends at each game.
const INSPECT_TIME := 3.0

var main: Main
var state := State.WALK
var wallet := 0
var returning := false  # back from the lots across the road: a stop a visit is enough
var spent_total := 0
var won_total := 0
var rounds_left := 0
var leaving := false
var wished := false  # tossed a coin into a fountain this visit
var kind := "tourist"
## Character model file name (without .glb), used for its portrait in the HUD.
var model_id := ""
## What he looks like (GuestBodies.roll_look()), and the body he has while in view.
var _look: Dictionary
var _body: GuestBodies.Body
var _ap: AnimationPlayer  # his body's, null without one
var _clip := ""  # the animation he is in, shown when a body comes
var _clip_loops := true
var _face := "usual"
var _last_tick := 0.0
var _path := PackedVector3Array()
var _anim_wait := 0.0
var _needs_wait := 0.0
## Being moved out of the way of something just placed (see push_to()).
var _pushing := false
var _push_to := Vector3.ZERO
var _sit_out_to := Vector3.ZERO  # where he is getting up to (State.SIT_OUT)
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
var needs := {}
var mood := MOOD_START
var _complained := {}  # needs the guest already complained about (no service found)
var rounds_played := 0
## Card counters: spotted by a dealer, the open decision about him (0: none), and his
## winnings when the player last chose to let him stay.
var spotted := false
var decision_id := 0
var kept_net := 0
## Asked to leave: waits where he is until a guard comes for him (see wait_for_guard()).
var escorted := false
var sports_bet: Sportsbook.Match = null  # the match he has a bet on
## Guard only: the guest he walks out, his post, and how many times he has set off after him.
var _escort_target: Variant  # the guest being walked out; untyped: he may leave and be freed first
var _post: Placeable
var _chases := 0


func setup(m: Main, start: Vector3, guest_kind := "tourist") -> void:
	main = m
	position = start
	kind = guest_kind
	var k: Dictionary = KINDS[kind]
	model_id = (k.models as Array).pick_random()
	_look = main.bodies.roll_look(model_id, kind)
	_last_tick = main.guest_clock
	set_process(false)
	_anim_wait = randf() * GuestBodies.ANIM_STEP
	_needs_wait = randf() * NEEDS_STEP
	wallet = randi_range(k.wallet[0], k.wallet[1])
	rounds_left = randi_range(k.rounds[0], k.rounds[1])
	_jitter = Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
	for n: String in NEED_RATES:
		needs[n] = randf_range(0.0, NEED_START[n])
	match kind:
		"high_roller":
			_add_tag("VIP", Hud.GOLD)
		"celebrity":
			_add_tag(tr("TAG_CELEBRITY"), Color(1.0, 0.55, 0.9))
		"millionaire":
			_add_tag(tr("TAG_MILLIONAIRE"), Hud.GOLD)
		"inspector":
			_add_tag(tr("TAG_INSPECTOR"), Color(0.55, 0.8, 1.0))


## What a save keeps of this guest; empty when he isn't worth keeping (on his way out, or
## in the middle of a scene with the guards or the player).
func to_save() -> Dictionary:
	if leaving or escorted or decision_id > 0 or kind not in SAVED_KINDS:
		return {}
	return {"kind": kind, "x": snappedf(position.x, 0.01), "z": snappedf(position.z, 0.01), "wallet": wallet,
		"spent": spent_total, "won": won_total, "rounds": rounds_left, "played": rounds_played, "mood": snappedf(mood, 0.1),
		"drink": snappedf(needs.drink, 0.1), "toilet": snappedf(needs.toilet, 0.1), "atm": _used_atm, "wished": wished,
		"returning": returning, "spotted": spotted, "kept": kept_net}


## Back from a save: where he was and how his visit has gone, about to choose what to do next
## (not all in the same frame).
func restore(s: Dictionary) -> void:
	wallet = int(s.wallet)
	spent_total = int(s.spent)
	won_total = int(s.won)
	rounds_left = int(s.rounds)
	rounds_played = int(s.played)
	mood = float(s.mood)
	needs.drink = float(s.drink)
	needs.toilet = float(s.toilet)
	_used_atm = bool(s.atm)
	wished = bool(s.wished)
	returning = bool(s.returning)
	kept_net = int(s.kept)
	if bool(s.spotted):
		mark_counter()
	_idle(randf_range(0.1, RESTORE_WAIT), _decide)


## The HUD portrait for cards about this guest (Hud.PORTRAITS has the casino models).
func portrait() -> String:
	return "36" if model_id == CreativeGuest.ID else model_id


## High rollers and celebrities: max bets, pricier drinks, a higher bar to be asked out.
func is_rich() -> bool:
	return kind in ["high_roller", "celebrity", "millionaire"]


## Marks a card counter the dealer has noticed.
func mark_counter() -> void:
	spotted = true
	_add_tag(tr("TAG_COUNTER"), Color(1.0, 0.6, 0.25))


## Floating label above the head (high rollers, the inspector, spotted card counters).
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


## Walks to `approach` on the sidewalk in front of the door, then to the door.
func enter(street_cell: Vector2i, approach: Vector3) -> void:
	_set_path(PackedVector3Array([approach, main.cell_center(street_cell)]))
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
	if escorted:
		_idle(1.0, _decide)
		return
	if sports_bet != null and _urgent_need() == "":
		_watch_match()
		return
	if rounds_left <= 0:
		_go_home()
		return
	var urgent := _urgent_need()
	if urgent != "":
		if _try_reserve(NEED_SERVICE[urgent]):
			_walk_to(_target.seats[_seat].access, _on_reach_seat)
			return
		if not _complained.has(urgent):
			_complained[urgent] = true
			var exists: bool = main.has_service(NEED_SERVICE[urgent])
			add_mood(-(MOOD_SERVICE_BUSY if exists else MOOD_NO_SERVICE))
			main.float_text(global_position + Vector3.UP * 2.1, tr("FLOAT_BUSY" if exists else "FLOAT_NEED_" + urgent.to_upper()),
				Color(1, 0.75, 0.45), 30)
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
	# A fan waits longer for his turn at the betting counter.
	add_mood(-MOOD_WAITING * (0.3 if kind == "fan" else 1.0))
	if _no_seat_tries > (12 if kind == "fan" else 4):
		main.visitor_turned_away(self)
		_go_home()
		return
	if _no_seat_tries == 1:
		main.float_text(global_position + Vector3.UP * 2.1, tr("FLOAT_WAITING"), Color(1, 0.85, 0.5), 32)
	_walk_to(main.random_free_cell(), func() -> void: _idle(randf_range(2.0, 4.0), _decide))


## Watches the match he bet on: from a fan sofa if one is free, else standing in the
## sportsbook facing the screen.
func _watch_match() -> void:
	if _try_reserve("watch"):
		_walk_to(_target.seats[_seat].access, _on_reach_seat)
		return
	if main.in_sports_hall(position):
		_idle(2.0, _decide)
		return
	_walk_to(main.sports_spot(), _decide)


## A goal: cheers (`happy`) or groans while standing and watching.
func react(happy: bool) -> void:
	if state == State.IDLE and sports_bet != null:
		_play("_Clap" if happy else "_Sad", 0.2, false)
		_timer = maxf(_timer, 2.2)


## The match he bet on is over: up from the sofa, or a moment of joy or grief.
func match_over(won: bool) -> void:
	sports_bet = null
	add_mood(8.0 if won else -3.0)
	if state == State.PLAY and _target != null and is_instance_valid(_target) and _target.def.game.type == "watch":
		_stand_up(true)
	elif state == State.IDLE and not leaving:
		_play("_Happy" if won else "_Sad", 0.2, false)
		_timer = 2.5
		_idle_cb = _decide


func _inspect_next() -> void:
	while not _inspect_queue.is_empty() and not is_instance_valid(_inspect_queue[0]):
		_inspect_queue.pop_front()
	if _inspect_queue.is_empty() or rounds_left < 0:
		_go_home()
		return
	var obj: Placeable = _inspect_queue.pop_front()
	var spot: Vector2i = obj.seats[0].access if obj.seats.size() > 0 else main.world_to_cell(obj.position)
	# The game may be sold while he walks or looks at it: the callbacks look it up by
	# id instead of holding it (a freed capture is an engine error).
	var obj_id := obj.get_instance_id()
	_walk_to(spot, func() -> void:
		var o := instance_from_id(obj_id) as Placeable
		if o == null or o.removed:
			_inspect_next()
			return
		_yaw_goal = atan2(o.position.x - position.x, o.position.z - position.z)
		rotation.y = _yaw_goal
		state = State.IDLE
		_timer = INSPECT_TIME
		_play("_TalkGestureActive", 0.3, true)
		_idle_cb = func() -> void:
			var checked := instance_from_id(obj_id) as Placeable
			if checked != null and not checked.removed:
				main.inspector_check(self, checked)
			_inspect_next())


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
	var out: Vector3 = main.cell_center(street) + Vector3(0, 0, 1.3)
	# One stop a visit at the lots across the road (see Resort).
	var stop: Dictionary = {} if returning or escorted else main.resort_stop(self)
	if stop.is_empty():
		_walk_to(street, _despawn, PackedVector3Array([out, main.sidewalk_point(out.x)]))
		return
	_walk_to(street, func() -> void:
		main.visitor_checked_in(self, stop)
		_despawn(), PackedVector3Array([out]) + main.resort_way(stop.lot))


## Back from a meal or a night at the lots (`s`, see Resort.stop()), along `way` to the
## casino's door: rested, needs seen to, with what is left or a fresh wallet.
func come_back(s: Dictionary, way: PackedVector3Array) -> void:
	returning = true
	if int(s.wallet) >= 0:
		wallet = int(s.wallet)
	rounds_left = maxi(1, roundi(rounds_left * float(s.rounds)))
	for n: String in needs:
		needs[n] = 0.0
	add_mood(Resort.MOOD)
	_set_path(way + PackedVector3Array([main.cell_center(main.exit_cell())]))


## Goes to the rival instead (see Main._send_to_rival()): along `way`, then gone.
func walk_away(way: PackedVector3Array) -> void:
	leaving = true
	_dest_cell = Vector2i(-1, -1)
	_set_path(way)
	_arrive_cb = _despawn


## Comes over from the rival (see Main._poach_from_rival()): along `way`, then in by the door.
func walk_in(way: PackedVector3Array) -> void:
	_set_path(way + PackedVector3Array([main.cell_center(main.exit_cell())]))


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
	_play(s.anim)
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
	elif _target.def.game.type == "sports":
		_timer = 2.5
	elif _target.def.game.type == "watch":
		_timer = 2.0
	elif _target.def.game.type in ["bar", "toilet"]:
		_timer = randf_range(3.5, 5.0)
		# Inside a stall nobody is seen.
		visible = _target.def.game.type != "toilet"
	else:
		_timer = randf_range(0.5, 1.5)
		if not _oriental_bonus and main.hall_bonus_of(_target) == "oriental":
			_oriental_bonus = true
			rounds_left = roundi(rounds_left * 1.5)


func _play_tick() -> void:
	var g: Dictionary = _target.def.game
	if g.type == "watch":
		# Watching until the match is over, unless a pressing need takes him away.
		var need := _urgent_need()
		if sports_bet == null or (need != "" and needs[need] >= NEED_INTERRUPT and main.has_service(NEED_SERVICE[need])):
			_stand_up(true)
		else:
			_timer = 2.0
		return
	if g.type == "sports":
		if main.place_sports_bet(self, _target):
			rounds_left = maxi(rounds_left - 5, 1)
		_stand_up(true)
		return
	if g.type in ["bar", "toilet"]:
		var need := "drink" if g.type == "bar" else "toilet"
		needs[need] = 0.0
		_complained.erase(need)
		add_mood(MOOD_NEED_MET)
		if g.type == "bar":
			main.on_bar(_target, self)
		else:
			_target.rounds += 1
		_stand_up(true)
		return
	# A pressing need takes the guest away from the game, if there is somewhere to go.
	var urgent := _urgent_need()
	if urgent != "" and needs[urgent] >= NEED_INTERRUPT and main.has_service(NEED_SERVICE[urgent]):
		_stand_up(true)
		return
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
	rounds_played += 1
	_timer = float(g.time) * randf_range(0.9, 1.25) * _target.round_time_factor()
	if kind != "cheater":
		main.on_guest_round(self, _target)
	if kind == "cheater" and main.try_catch_cheater(self, _target):
		return
	# Guests may notice a rigged machine and walk away (regulars notice sooner).
	var rig: float = _target.rigging()
	if rig > 0.0 and randf() < rig * (3.0 if kind == "regular" else 1.5):
		main.on_rig_noticed(self, _target)
		add_mood(-MOOD_RIGGED)
		rounds_left = 0
	if payout >= bet * 5:
		add_mood(MOOD_BIG_WIN)
		_lose_streak = 0
		_play("_Slot_Win" if _seated() else "_Happy", 0.25, false)
		_set_face("happy")
	elif payout == 0:
		_lose_streak += 1
		if _lose_streak >= 4 and randf() < 0.4:
			_lose_streak = 0
			_play("_Slot_Lose" if _seated() else "_Sad", 0.25, false)
			_set_face("angry")
	else:
		_lose_streak = 0


## High rollers bet near the table maximum (RICH_BET_FROM); VIP halls double every bet.
func _bet(bet_min: int, bet_max: int) -> int:
	var bet := randi_range(maxi(bet_min, roundi(bet_max * RICH_BET_FROM)), bet_max) if is_rich() else randi_range(bet_min, bet_max)
	if kind == "student":
		bet = bet_min
	if kind == "millionaire":
		bet = roundi(bet * Rating.MILLIONAIRE_BET)
	return roundi(bet * main.bet_multiplier(_target))


## Caught cheaters are escorted out at once.
func throw_out() -> void:
	rounds_left = 0
	_stand_up(true)


## Asked to leave: finishes the current round, then waits for the guard on the spot.
func wait_for_guard() -> void:
	escorted = true
	rounds_left = 0


## The guard has come: off to the exit now.
func leave_with_guard() -> void:
	escorted = false
	rounds_left = 0
	match state:
		State.SIT_IN, State.PLAY:
			_stand_up(true)
		State.IDLE:
			_go_home()
		# Walking or getting up: _decide() sends him home when he gets there.


## Where the guest can be reached: the access cell of his seat, or the cell he stands on.
func reach_cell() -> Vector2i:
	if _target != null and is_instance_valid(_target) and _seat >= 0:
		return _target.seats[_seat].access
	return main.world_to_cell(position)


# --- guard ---------------------------------------------------------------------

## Guard: walks up to `target` and sees him out, then goes back to `post`.
func escort(target: Visitor, post: Placeable) -> void:
	_escort_target = target
	_post = post
	_chase()


func _chase() -> void:
	if not is_instance_valid(_escort_target) or (_escort_target as Visitor).leaving:
		_return_to_post()
		return
	var t := _escort_target as Visitor
	if position.distance_to(t.position) < 1.6 or _chases >= 8:
		# Close enough (or he can't be reached): he goes, the guard follows him out.
		t.leave_with_guard()
		_walk_to(main.exit_cell(), _return_to_post)
		return
	_chases += 1
	_walk_to(t.reach_cell(), _chase)


## Guard: his post was picked up; when he is done he goes off duty.
func forget_post(post: Placeable) -> void:
	if _post == post:
		_post = null


func _return_to_post() -> void:
	# The post was sold or moved meanwhile: the guard just goes off duty.
	if _post == null or not is_instance_valid(_post) or _post.removed:
		main.guard_back(self)
		return
	_walk_to(main.world_to_cell(_post.position), func() -> void:
		if is_instance_valid(_post):
			_post.set_npc_visible(true)
		main.guard_back(self))


## Whether the current seat is a chair (some games are played standing).
func _seated() -> bool:
	return _target.seats[_seat].anim == "_Slot_Sitting"


func _stand_up(release: bool) -> void:
	visible = true
	if release:
		_release_seat()
	else:
		_last_target = null
	var back: Vector3 = main.cell_center(main.world_to_cell(position))
	if _target != null and is_instance_valid(_target) and _seat >= 0:
		back = main.cell_center(_target.seats[_seat].access)
	_target = null
	_seat = -1
	_sit_out_to = back
	state = State.SIT_OUT
	_play("_Walk")
	var tw := _new_tween()
	tw.tween_property(self, "position", back, 0.45)
	tw.tween_callback(_decide)


func _new_tween() -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	return _tween


func _on_anim_finished(_anim_name: StringName) -> void:
	_set_face("usual")
	_clip_loops = true
	if state == State.PLAY and _target != null and is_instance_valid(_target) and _seat >= 0:
		_play(_target.seats[_seat].anim)


# --- body --------------------------------------------------------------------

func _play(suffix: String, blend := 0.25, loop := true, random_start := false) -> void:
	_clip = suffix
	_clip_loops = loop
	if _ap:
		CharUtil.play(_ap, suffix, blend, loop, random_start)


func _set_face(mood: String) -> void:
	_face = mood
	if _body:
		main.bodies.set_face(_body, mood)


## Main looks at each guest now and then: `near` is whether he is in view.
func update_view(near: bool) -> void:
	if near and _body == null:
		_get_body()
	elif not near and _body:
		_lose_body()
	# Without a body (out of view, or none left) nobody sees him: big steps will do.
	set_process(_body != null)
	if _body == null:
		tick(main.guest_clock - _last_tick)


func _get_body() -> void:
	_body = main.bodies.acquire(_look)
	if _body == null:
		return
	add_child(_body.root)
	_ap = _body.ap
	_ap.animation_finished.connect(_on_anim_finished)
	main.bodies.set_face(_body, _face)
	# A one-off clip he was in would start over: back to what he is doing instead.
	if not _clip_loops or _clip == "":
		_clip_loops = true
		_clip = _current_clip()
	CharUtil.play(_ap, _clip, 0.0, true, true)
	_ap.advance(0.0)
	rotation.y = _yaw_goal if state == State.WALK else rotation.y


func _current_clip() -> String:
	match state:
		State.PLAY, State.SIT_IN:
			if _target != null and is_instance_valid(_target) and _seat >= 0:
				return _target.seats[_seat].anim
		State.IDLE:
			return "_TalkGestureListen"
	return "_Walk"


func _lose_body() -> void:
	_ap.animation_finished.disconnect(_on_anim_finished)
	remove_child(_body.root)
	main.bodies.release(_body)
	_body = null
	_ap = null


func _exit_tree() -> void:
	if _body:
		_lose_body()


# --- movement ----------------------------------------------------------------

func _walk_to(cell: Vector2i, cb: Callable, tail := PackedVector3Array()) -> void:
	_dest_cell = cell
	_path_tail = tail
	_arrive_cb = cb
	var p := _route_to_dest()
	if p.is_empty():
		p = PackedVector3Array([main.cell_center(_dest_cell)])
	_set_path(p + tail)


## The way to _dest_cell. Cut off by what was built since: as near as he can get
## instead, not straight through it.
func _route_to_dest() -> PackedVector3Array:
	var p: PackedVector3Array = main.find_path(position, _dest_cell)
	if p.is_empty() and main.plan.floor.has(_dest_cell):
		_dest_cell = main.nearest_free_cell(_dest_cell)
		p = main.find_path(position, _dest_cell)
	return p


func _set_path(p: PackedVector3Array) -> void:
	_path = p
	# Small per-visitor offset on intermediate points so crowds don't walk single file.
	for i in _path.size() - 1:
		_path[i] += _jitter
	_path_i = 0
	state = State.WALK
	_play("_Walk")


## The part of the casino the guest is in moved by `dx` cells (a hall next to it
## grew); `moves(x)` tells which columns moved. Seats moved along with their games.
func shift(dx: int, moves: Callable) -> void:
	position.x += dx
	if _pushing and moves.call(floori(_push_to.x)):
		_push_to.x += dx
	if _dest_cell.x >= 0 and moves.call(_dest_cell.x):
		_dest_cell.x += dx
	for i in _path_tail.size():
		if moves.call(floori(_path_tail[i].x)):
			_path_tail[i].x += dx
	# The grid is rebuilt only after everything has moved, so nothing is planned on
	# it here: the walk keeps its shifted points until Main re-plans every walk, and
	# the next decision waits for the end of the frame.
	for i in _path.size():
		if moves.call(floori(_path[i].x)):
			_path[i].x += dx
	match state:
		State.SIT_IN:
			# Sit down on the seat where it is now.
			_on_reach_seat()
		State.SIT_OUT:
			_tween.kill()
			_decide.call_deferred()


## Whether something placed may move him: not while at a game (its seats are reserved).
func can_be_pushed() -> bool:
	return state in [State.WALK, State.IDLE, State.SIT_OUT]


## The cell that matters for him: where he is being moved or getting up to, or his own.
func standing_cell() -> Vector2i:
	if _pushing:
		return main.world_to_cell(_push_to)
	return main.world_to_cell(_sit_out_to if state == State.SIT_OUT else position)


## Moves him quickly to `point`, then he carries on with what he was doing. While the
## game is paused he is there at once, so nobody stands inside what was just placed.
func push_to(point: Vector3) -> void:
	if state == State.SIT_OUT and _tween:
		_tween.kill()
	_push_to = Vector3(point.x, position.y, point.z)
	_pushing = true
	if Engine.time_scale == 0.0:
		_end_push()


func _end_push() -> void:
	position = _push_to
	_pushing = false
	if state == State.SIT_OUT:
		_decide()
	else:
		repath()


## The walk's destination was built over: he goes to the nearest free cell instead.
func avoid_cells(cells: Array) -> void:
	if state == State.WALK and _dest_cell in cells:
		_dest_cell = main.nearest_free_cell(_dest_cell)


## Re-plans the current walk after the grid changed.
func repath() -> void:
	if _pushing or state != State.WALK or _dest_cell.x < 0:
		return
	var p := _route_to_dest()
	if not p.is_empty():
		var cb := _arrive_cb
		_set_path(p + _path_tail)
		_arrive_cb = cb


func _idle(t: float, cb: Callable) -> void:
	state = State.IDLE
	_timer = t
	_idle_cb = cb
	_play("_TalkGestureListen", 0.3, true, true)


func add_mood(delta: float) -> void:
	mood = clampf(mood + delta, 0.0, 100.0)


## The most pressing need past NEED_SEEK, "" if none.
func _urgent_need() -> String:
	var best := ""
	for n: String in needs:
		if needs[n] >= NEED_SEEK and (best == "" or needs[n] > needs[best]):
			best = n
	return best


func _update_needs(delta: float) -> void:
	for n: String in needs:
		# Not while already being served.
		if _target != null and is_instance_valid(_target) and _target.def.game.type == NEED_SERVICE[n]:
			continue
		needs[n] += NEED_RATES[n] * delta
		if needs[n] >= NEED_SEEK:
			add_mood(-MOOD_NEED_DRAIN * delta)
		if needs[n] >= NEED_LEAVE:
			needs[n] = 0.0
			add_mood(-MOOD_GAVE_UP)
			var left_text := "FLOAT_LEFT_WAIT" if main.has_service(NEED_SERVICE[n]) else "FLOAT_LEFT_" + n.to_upper()
			main.float_text(global_position + Vector3.UP * 2.1, tr(left_text), Color(1, 0.45, 0.4), 30)
			rounds_left = 0
			if state == State.PLAY:
				_stand_up(true)


func _process(delta: float) -> void:
	tick(delta)


## Everything he does in `delta` seconds, however long they are: guests out of view are
## updated in big steps and must come out the same as those updated every frame.
func tick(delta: float) -> void:
	_last_tick = main.guest_clock
	if delta <= 0.0:
		return
	if _ap:
		_advance_animation(delta)
	_needs_wait += delta
	if _needs_wait >= NEEDS_STEP:
		if kind != "inspector" and kind != "guard" and not leaving:
			_update_needs(_needs_wait)
		_needs_wait = 0.0
	if _pushing:
		var to := _push_to - position
		var step := PUSH_SPEED * delta
		if to.length() <= step:
			_end_push()
		else:
			position += to.normalized() * step
		return
	match state:
		State.WALK:
			_move(delta)
		State.PLAY:
			_timer -= delta
			if _timer <= 0.0:
				var late := _timer
				_play_tick()
				if state == State.PLAY:
					_timer += late  # the next round started that long ago
		State.IDLE:
			_timer -= delta
			if _timer <= 0.0:
				var cb := _idle_cb
				_idle_cb = Callable()
				_timer = INF  # until something gives him a new wait
				if cb.is_valid():
					cb.call()


## Crowds are costly to animate: the pose updates anim_step() apart. The guests' random
## offsets spread the work over the frames.
func _advance_animation(delta: float) -> void:
	_anim_wait += delta
	if _anim_wait >= main.bodies.anim_step():
		_ap.advance(_anim_wait)
		_anim_wait = 0.0


## Walks for `delta` seconds, past as many path points as that takes.
func _move(delta: float) -> void:
	var left := SPEED * delta
	while left > 0.0 and state == State.WALK and _path_i < _path.size():
		var goal := _path[_path_i]
		var to := goal - position
		to.y = 0.0
		var dist := to.length()
		if dist > left:
			position += to / dist * left
			_yaw_goal = atan2(to.x, to.z)
			break
		left -= dist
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
	if _body:
		rotation.y = lerp_angle(rotation.y, _yaw_goal, 1.0 - exp(-12.0 * delta))
	else:
		rotation.y = _yaw_goal
