class_name Graphics
extends RefCounted
## Graphics quality, one preset from the settings page, for weak graphics cards. HIGH
## is the game as it always looked and is the default. Nothing here touches the game
## itself: only how the same picture is drawn.

const LOW := 0
const MEDIUM := 1
const HIGH := 2
const NAMES: Array[String] = ["SETTINGS_GRAPHICS_LOW", "SETTINGS_GRAPHICS_MEDIUM", "SETTINGS_GRAPHICS_HIGH"]
## scale: share of the window's resolution the 3D world is drawn at (the interface stays
## sharp); shadows: the sun casts them, in a map of shadow_map pixels; glow: the bloom
## around lights and signs; lod: how soon far models lose detail (1 = the engine's default).
const PRESETS: Array[Dictionary] = [
	{"scale": 0.7, "shadows": false, "shadow_map": 2048, "glow": false, "lod": 4.0},
	{"scale": 0.85, "shadows": true, "shadow_map": 2048, "glow": true, "lod": 2.0},
	{"scale": 1.0, "shadows": true, "shadow_map": 4096, "glow": true, "lod": 1.0},
]


static func current() -> int:
	return clampi(int(Settings.get_value("graphics", HIGH)), LOW, HIGH)


static func apply(level: int, view: Viewport, env: Environment, sun: DirectionalLight3D) -> void:
	var p: Dictionary = PRESETS[level]
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = p.scale
	view.mesh_lod_threshold = p.lod
	env.glow_enabled = p.glow
	sun.shadow_enabled = p.shadows
	RenderingServer.directional_shadow_atlas_set_size(p.shadow_map, true)
