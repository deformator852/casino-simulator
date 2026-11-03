extends TestCase
## Guests' bodies: merged looks, lent while in view, and guests out of view coming out
## the same as those updated every frame.

const SCENE := "res://scenes/main.tscn"


func _new_game() -> Main:
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	return main


func test_a_look_of_every_kind_is_one_mesh_with_all_clips() -> void:
	var b := GuestBodies.new()
	for kind: String in Visitor.KINDS:
		for id: String in Visitor.KINDS[kind].models:
			var look := b.roll_look(id, kind)
			var mesh := b._mesh(id, look.parts)
			check(mesh.get_surface_count() <= 2, "%s as %s: %d surfaces" % [id, kind, mesh.get_surface_count()])
			check(mesh.get_surface_count() >= 1, "%s as %s has a mesh" % [id, kind])
			var body := b.acquire(look)
			check(body != null, "%s as %s gets a body" % [id, kind])
			for clip in ["_Walk", "_Happy", "_Sad"]:
				check(CharUtil.find_anim(body.ap, clip) != &"", "%s plays %s" % [id, clip])
			b.release(body)
	b.free_all()


func test_bodies_are_lent_and_given_back() -> void:
	var b := GuestBodies.new()
	var look := b.roll_look("36", "tourist")
	b._mesh("36", look.parts)
	var one := b.acquire(look)
	check_eq(b.in_use, 1, "one in use")
	b.release(one)
	check_eq(b.in_use, 0, "given back")
	check(b.acquire(look) == one, "and used again")
	b.release(one)
	b.free_all()


func test_no_more_bodies_than_the_limit() -> void:
	var b := GuestBodies.new()
	var look := b.roll_look("36", "tourist")
	b._mesh("36", look.parts)
	b.in_use = GuestBodies.MAX_BODIES
	check(b.acquire(look) == null, "none left")
	b.in_use = 0
	b.free_all()


func test_a_guest_has_a_body_only_in_view() -> void:
	var main := _new_game()
	var v := main._spawn_visitor("tourist")
	main.bodies._mesh(v._look.model, v._look.parts)
	v.update_view(true)
	check(v._body != null and v._body.root.get_parent() == v, "in view: a body")
	check(v.is_processing(), "updated every frame")
	v.update_view(false)
	check(v._body == null, "out of view: none")
	check(v._ap == null, "and no animation")
	check(not v.is_processing(), "updated now and then")
	v._play("_Walk")  # nothing to play it on: no error
	v._set_face("happy")
	main.queue_free()


func test_a_guest_comes_into_view_in_the_right_animation() -> void:
	var main := _new_game()
	var v := main._spawn_visitor("tourist")
	main.bodies._mesh(v._look.model, v._look.parts)
	v._play("_Clap", 0.2, false)  # a one-off, missed out of view
	v.state = Visitor.State.IDLE
	v.update_view(true)
	check(String(v._ap.current_animation).ends_with("_TalkGestureListen"), "what he is doing now, not the one-off")
	main.queue_free()


## Big steps must add up like small ones: round after round and along a path.
func test_big_steps_equal_small_steps() -> void:
	var main := _new_game()
	var slot: Placeable = null
	for c: Vector2i in main._floor.keys():
		if main.can_place("slot_classic", c, 0):
			slot = main.place_object("slot_classic", c, 0, false)
			break
	var rounds := []
	for step: float in [1.0 / 60.0, 0.5]:
		var v := main._spawn_visitor("tourist")
		v.wallet = 100_000_000
		v.rounds_left = 100000
		v._target = slot
		v._seat = 0
		slot.seats[0].occupant = v
		v.state = Visitor.State.PLAY
		v._timer = 1.0
		v.needs = {}
		var t := 0.0
		var before := v.rounds_played
		seed(7)
		while t < 600.0:
			v.tick(step)
			t += step
			if v.state != Visitor.State.PLAY:
				v.state = Visitor.State.PLAY
				v._target = slot
				v._seat = 0
				slot.seats[0].occupant = v
				v._timer = 1.0
		rounds.append(v.rounds_played - before)
		slot.seats[0].occupant = null
		v._target = null
		v.queue_free()
	check_near(float(rounds[1]), float(rounds[0]), maxf(rounds[0] * 0.05, 3.0), "rounds in 10 minutes: %s" % str(rounds))
	# Walking: the same distance in one step as in many.
	var a := main._spawn_visitor("tourist")
	var b := main._spawn_visitor("tourist")
	for w: Visitor in [a, b]:
		w.position = Vector3.ZERO
		w._jitter = Vector3.ZERO
		w._dest_cell = Vector2i(-1, -1)
		w._set_path(PackedVector3Array([Vector3(3, 0, 0), Vector3(3, 0, 4), Vector3(9, 0, 4)]))
	a._move(4.0)
	for i in 240:
		b._move(4.0 / 240.0)
	check_near(a.position.distance_to(b.position), 0.0, 0.01, "same place: %s, %s" % [a.position, b.position])
	main.queue_free()
