extends TestCase
## Graphics presets: what each one switches, and that a preset never touches the game.

const SCENE := "res://scenes/main.tscn"


func test_high_is_the_game_as_it_was_and_low_saves_the_most() -> void:
	var high: Dictionary = Graphics.PRESETS[Graphics.HIGH]
	check_eq(high.scale, 1.0, "full resolution")
	check(high.shadows and high.glow, "shadows and glow")
	check_eq(high.lod, 1.0, "the engine's detail")
	check_eq(high.shadow_map, 4096, "the engine's shadow map")
	var low: Dictionary = Graphics.PRESETS[Graphics.LOW]
	check(low.scale < Graphics.PRESETS[Graphics.MEDIUM].scale and Graphics.PRESETS[Graphics.MEDIUM].scale < high.scale, "resolution by steps")
	check(not low.shadows and not low.glow, "no shadows, no glow")
	check_eq(Graphics.NAMES.size(), Graphics.PRESETS.size(), "a name for each")
	for key: String in Graphics.NAMES:
		check(TranslationServer.translate(key) != key, "%s is translated" % key)


func test_a_preset_reaches_the_world_and_can_come_back() -> void:
	SaveGame.enabled = false
	var main: Main = (load(SCENE) as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	var view := main.get_viewport()
	var scale := view.scaling_3d_scale
	var lod := view.mesh_lod_threshold
	var glow: bool = main._env.glow_enabled
	var shadow: bool = main._sun.shadow_enabled
	Graphics.apply(Graphics.LOW, view, main._env, main._sun)
	check_near(view.scaling_3d_scale, Graphics.PRESETS[Graphics.LOW].scale, 0.001, "resolution")
	check(not main._env.glow_enabled, "glow off")
	check(not main._sun.shadow_enabled, "shadows off")
	Graphics.apply(Graphics.HIGH, view, main._env, main._sun)
	check_near(view.scaling_3d_scale, 1.0, 0.001, "resolution back")
	check(main._env.glow_enabled, "glow back")
	check(main._sun.shadow_enabled, "shadows back")
	view.scaling_3d_scale = scale
	view.mesh_lod_threshold = lod
	main._env.glow_enabled = glow
	main._sun.shadow_enabled = shadow
	main.queue_free()
