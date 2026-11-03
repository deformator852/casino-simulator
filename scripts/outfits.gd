class_name Outfits
extends RefCounted
## Clothes for the guests: the character models are put together from parts (jacket,
## shirt, pants, shorts, shoes, hair, hat), so each guest gets the parts recolored from
## his kind's palette, and some lose the hat. Two models make many different people.
##
## The recolor keeps the texture's light and shade (folds, buttons) and replaces its
## hue, see SHADER.

## Model parts by what they are; a part's mesh name contains one of the words.
const PARTS := {
	"top": ["Jacket", "Shirt", "Outerwear"],
	"bottom": ["Pants", "Shorts"],
	"shoes": ["Shoes", "Shoe_"],
	"hair": ["Hairstyle"],
	"hat": ["_Hat_"],
}
## Colors by guest kind; a part takes a random one of its list. Kinds not listed
## (staff) keep the model's own colors.
const PALETTES := {
	"tourist": {
		"top": ["2ec4b6", "ff9f1c", "ffd166", "ef476f", "06d6a0", "f4a261", "8ecae6"],
		"bottom": ["e9d8a6", "f1faee", "90be6d", "577590", "dda15e"],
		"hat": ["f1e3b6", "f8f9fa", "e9c46a", "8ecae6"],
		"hat_chance": 0.7,
	},
	"student": {
		"top": ["3a86ff", "8338ec", "06d6a0", "ff006e", "fb5607", "4361ee"],
		"bottom": ["264653", "3d405b", "6c757d", "1d3557"],
		"hat_chance": 0.25,
	},
	"regular": {
		"top": ["6b705c", "8d99ae", "7f5539", "5e548e", "9a8c98", "a44a3f"],
		"bottom": ["2b2d42", "463f3a", "4a4e69", "3c3c3c"],
		"hat_chance": 0.4,
	},
	"high_roller": {
		"top": ["15151a", "f8f9fa", "5a0f1d", "1b263b"],
		"bottom": ["111111", "1b1b1f", "e9ecef"],
		"shoes": ["0b0b0b", "5c3d2e"],
		"hat_chance": 0.3,
	},
	"celebrity": {
		"top": ["ff4fd8", "ffd60a", "f8f9fa", "7b2cbf"],
		"bottom": ["111111", "f8f9fa"],
		"hat_chance": 0.5,
	},
	"millionaire": {
		"top": ["f8f9fa", "111111", "ffd60a"],
		"bottom": ["111111", "f8f9fa"],
		"shoes": ["0b0b0b"],
		"hat_chance": 0.7,
	},
	"cheater": {
		"top": ["22223b", "2f3e46", "3d3d3d", "4a4e69"],
		"bottom": ["1b1b1b", "2b2d42"],
		"hat_chance": 0.85,
	},
	"counter": {
		"top": ["495057", "6c757d", "386641", "43aa8b"],
		"bottom": ["343a40", "495057"],
		"hat_chance": 0.3,
	},
	# Fans wear their team's colors.
	"fan": {
		"top": ["d62828", "1d4ed8", "16a34a", "facc15", "f97316"],
		"bottom": ["1f2937", "374151", "f1faee"],
		"hat_chance": 0.5,
	},
}
## Hair for everyone: dark to fair, a few dyed.
const HAIR := ["1b1b1b", "3b2a20", "5a3825", "8b5a2b", "c8a165", "e3cfa3", "a3a3a3", "b5179e", "e76f51"]
const SHOES := ["1b1b1b", "f8f9fa", "6f4e37", "8d99ae", "c1121f"]
const HATS := ["1b1b1b", "2b2d42", "6f4e37", "4a4e69", "7f5539"]

const SHADER := """
shader_type spatial;
render_mode cull_back;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float roughness_value = 0.85;
void fragment() {
	vec3 t = texture(tex, UV).rgb;
	float shade = dot(t, vec3(0.299, 0.587, 0.114));
	// Mid grey keeps the tint as it is; lighter and darker texels shade it.
	ALBEDO = tint.rgb * clamp(0.45 + shade * 1.1, 0.35, 1.35);
	ROUGHNESS = roughness_value;
}
"""

static var _shader: Shader
## Recolor materials by texture and color, shared between guests in the same clothes.
static var _cache := {}


## Recolors the parts of `model` for a guest of `kind`; `rng` picks the colors.
static func dress(model: Node, kind: String, rng: RandomNumberGenerator) -> void:
	var p: Dictionary = PALETTES.get(kind, {})
	if p.is_empty():
		return
	var colors := {
		"top": _pick(p.top, rng),
		"bottom": _pick(p.bottom, rng),
		"shoes": _pick(p.get("shoes", SHOES), rng),
		"hair": _pick(HAIR, rng),
		"hat": _pick(p.get("hat", HATS), rng),
	}
	var hat := rng.randf() < float(p.hat_chance)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var part := part_of(mi.name)
		# Only a hat the model wears can come off (CreativeGuest hides the ones not chosen).
		if part == "hat" and mi.visible:
			mi.visible = hat
		if colors.has(part):
			_recolor(mi, colors[part])


## Which part a mesh is ("top", "hat", ...), "" for the rest (body, face, jewelry).
static func part_of(mesh_name: String) -> String:
	if mesh_name.begins_with("Hat_"):
		return "hat"
	for part: String in PARTS:
		for word: String in PARTS[part]:
			if word in mesh_name:
				return part
	return ""


static func _pick(list: Array, rng: RandomNumberGenerator) -> Color:
	return Color(list[rng.randi_range(0, list.size() - 1)])


static func _recolor(mi: MeshInstance3D, color: Color) -> void:
	for s in mi.mesh.get_surface_count():
		var base := mi.get_active_material(s) as BaseMaterial3D
		if base == null or base.albedo_texture == null:
			continue
		var key := "%s|%s" % [base.albedo_texture.resource_path, color.to_html()]
		if not _cache.has(key):
			if _shader == null:
				_shader = Shader.new()
				_shader.code = SHADER
			var m := ShaderMaterial.new()
			m.shader = _shader
			m.set_shader_parameter("tex", base.albedo_texture)
			m.set_shader_parameter("tint", color)
			_cache[key] = m
		mi.set_surface_override_material(s, _cache[key])
