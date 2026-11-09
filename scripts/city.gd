class_name City
extends Node3D
## The night city around the casino, built from KayKit City Builder Bits (CC0, Kay
## Lousberg): the street in front with lamps and passing cars, a row of buildings
## across it, and a plaza with bushes and benches around the casino. Rebuilt when the
## halls change so nothing stands where the casino or the plot for its next hall is.
##
## World layout (z grows towards the camera): the casino front wall is at z = front;
## the road runs in front of it; the halls never reach further back than BACK_LIMIT.
## The lots the casino may buy (Resort) are in the row of buildings across the road,
## and so is the rival's casino (Rival).

const SIDEWALK := 3.5
const ROAD := 9.0
const BACK_LIMIT := -16.0  # deepest a hall can grow (12 rows - 27 + margin)
const K := 4.5  # the models are 1/4.5 of real size
const TILE := 9.0  # one road or building tile at that size
const GAP := 3.0  # free ground between the casino walls and the city
const FAR := TILE * 25.0  # how far the road and the buildings across it go on each side
const DIR := "res://assets/kaykit_city/"
const BUILDINGS := ["building_A", "building_B", "building_C", "building_D",
	"building_E", "building_F", "building_G", "building_H"]
const CARS := ["car_sedan", "car_hatchback", "car_stationwagon", "car_taxi", "car_sedan", "car_police"]
const NEON_WORDS := ["HOTEL", "BAR", "MOTEL", "DINER", "LUCKY", "24/7", "PAWN", "CLUB", "TAXI", "PIZZA"]
const NEON_COLORS := [Color(2.4, 0.5, 1.6), Color(0.5, 1.6, 2.4), Color(2.4, 1.6, 0.4), Color(0.6, 2.4, 0.9), Color(2.4, 0.5, 0.5)]
const PAVEMENT := Color(0.15, 0.15, 0.17)
const CAR_SPEED := 9.0  # m/s
const BUS_MODEL := "res://assets/vehicles/tour_bus.fbx"  # rgsdev, CC0; 13.7 m long, front towards +z
const BUS_SCALE := 0.85
const BUS_COLOR := Color(0.42, 0.1, 0.5)  # instead of the model's blue
## VIP cars (Kenney Car Kit, CC0): model, the hue of its paint in the texture (0..1),
## paints it may get instead. Front towards +z; the models are 1/SCALE of real size.
const VIP_DIR := "res://assets/kenney_cars/"
const VIP_SCALE := 1.5
const VIP_CARS := {
	"sedan-sports": {"hue": 0.03, "paints": ["0b0b0f", "f2f2f5", "7a1024", "e3b63c"]},
	"suv-luxury": {"hue": 0.10, "paints": ["0b0b0f", "1a1d24", "f2f2f5", "2b2b33"]},
}
## Paint recolor: texels with the paint's hue and some saturation take the new paint
## (keeping their light and shade); glass, tyres and chrome are greyish and stay.
const PAINT_SHADER := """
shader_type spatial;
uniform sampler2D tex : source_color, filter_nearest;
uniform vec4 paint : source_color;
uniform float hue = 0.05;
vec3 hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	vec3 h = hsv(c);
	float dh = abs(fract(h.x - hue + 0.5) - 0.5);
	float body = step(0.4, h.y) * (1.0 - smoothstep(0.06, 0.1, dh));
	// Glossy paint: a clear coat's highlights rather than metal (there is no sky to reflect).
	ALBEDO = mix(c, paint.rgb * (0.75 + 0.35 * h.z), body);
	METALLIC = 0.25 * body;
	ROUGHNESS = mix(0.8, 0.3, body);
	SPECULAR = mix(0.5, 0.9, body);
}
"""

var _front := 12.0
var _road := Vector2(-60.0, 120.0)  # x range where cars appear and vanish
var _mats := {}
var _scenes := {}
var _night_road: Material  # the road's own material, darkened for the night
var _traffic: Node3D  # vehicles driving through; kept when the city is rebuilt
var _curb_busy := false
var _next_car := 2.0
var _paint_shader: Shader


func _ready() -> void:
	_traffic = Node3D.new()
	add_child(_traffic)


## Cars pass by now and then in both lanes (the casino's lane stays free for the bus).
func _process(delta: float) -> void:
	_next_car -= delta
	if _next_car > 0.0:
		return
	_next_car = randf_range(2.5, 7.0)
	var near := randf() < 0.5
	if near and _curb_busy:
		return
	var car := _model(CARS.pick_random(), _traffic)
	var from := _road.y if near else _road.x
	var to := _road.x if near else _road.y
	var lane := _front + SIDEWALK + ROAD * (0.25 if near else 0.75)
	car.position = Vector3(from, 0, lane)
	car.rotation.y = -PI * 0.5 if near else PI * 0.5
	var tw := car.create_tween()
	tw.tween_property(car, "position:x", to, absf(to - from) / CAR_SPEED)
	tw.tween_callback(car.queue_free)


## Rebuilds everything around `casino` (the halls' bounds) leaving `keep` (the plot)
## free; `door_x` is the middle of the street door.
## `lots`: what stands on the lots across the road: {id, rect, built, text}.
func rebuild(casino: Rect2i, keep: Rect2i, front: int, door_x: float, lots: Array[Dictionary] = []) -> void:
	_front = float(front)
	for c in get_children():
		if c != _traffic:
			c.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7  # the same city every time
	var left := float(casino.position.x) - GAP
	var right := float(maxi(casino.end.x, keep.end.x)) + GAP
	var x0 := left - TILE
	var x1 := right + TILE
	var back := BACK_LIMIT - 2.0  # the plaza reaches a little past the deepest hall

	# Ground: pavement as far as the camera can see, then the road over it.
	_plane(Rect2(x0 - 400.0, back - 400.0, x1 - x0 + 800.0, _front - back + 800.0), -0.02, PAVEMENT)
	_road = Vector2(x0 - TILE * 6.0, x1 + TILE * 6.0)
	var road_z := _front + SIDEWALK + ROAD * 0.5
	var x := door_x
	while x > x0 - FAR:
		x -= TILE
	while x < x1 + FAR:
		var piece := _model("road_straight_crossing" if absf(x - door_x) < 1.0 else "road_straight", self)
		piece.position = Vector3(x, -0.07 * K + 0.003, road_z)  # the asphalt is 0.07 up in the model
		_darken(piece)
		piece.rotation.y = PI * 0.5
		x += TILE

	# Lamps on both sides of the road, none right at the door.
	x = door_x + TILE
	while x < x1 + TILE * 4.0:
		_lamp(Vector3(x, 0, _front + SIDEWALK - 0.3), -PI * 0.5)
		_lamp(Vector3(door_x - (x - door_x), 0, _front + SIDEWALK - 0.3), -PI * 0.5)
		x += TILE * 2.0
	# Nor in front of the rival's door.
	var rival_door := INF
	for l: Dictionary in lots:
		if l.id == "rival":
			rival_door = (l.rect as Rect2i).get_center().x
	x = door_x
	while x < x1 + TILE * 4.0:
		# None at the crossing's far end once guests walk over it to the lots.
		if (x != door_x or lots.is_empty()) and absf(x - rival_door) > 3.0:
			_lamp(Vector3(x, 0, road_z + ROAD * 0.5 + 0.3), PI * 0.5)
		if x != door_x and absf(door_x - (x - door_x) - rival_door) > 3.0:
			_lamp(Vector3(door_x - (x - door_x), 0, road_z + ROAD * 0.5 + 0.3), PI * 0.5)
		x += TILE * 2.0

	# Buildings across the road, facing the casino.
	x = x0 - FAR
	while x < x1 + FAR:
		var free := not lots.any(func(l: Dictionary) -> bool:
			return x + TILE > (l.rect as Rect2i).position.x and x < (l.rect as Rect2i).end.x)
		_building(Vector3(x + TILE * 0.5, 0, road_z + ROAD * 0.5 + SIDEWALK + TILE * 0.5 - 1.0), PI, rng, free)
		x += TILE
	for l: Dictionary in lots:
		if l.id == "rival":
			_rival_building(l)
		elif l.built:
			_lot_building(l.id, l.rect)
		else:
			Props.dashed_plot(self, l.rect, l.text)
	# Bushes and benches beside and behind the casino, clear of it and of its plot.
	var z := _front + SIDEWALK - TILE * 0.5
	while z > back:
		_plaza(Vector3(left - TILE * 0.5, 0, z), rng)
		_plaza(Vector3(right + TILE * 0.5, 0, z), rng)
		z -= TILE
	var free_box := Rect2(casino.merge(keep)).grow(1.5)
	for i in 14:
		var p := Vector3(rng.randf_range(left, right), 0, rng.randf_range(back + 1.0, _front - 1.0))
		if not free_box.has_point(Vector2(p.x, p.z)):
			_model("bush" if rng.randf() < 0.7 else "bench", self).position = p


## A KayKit model scaled to real size.
func _model(model: String, parent: Node3D) -> Node3D:
	if not _scenes.has(model):
		_scenes[model] = load(DIR + model + ".gltf")
	var n: Node3D = (_scenes[model] as PackedScene).instantiate()
	n.scale = Vector3.ONE * K
	parent.add_child(n)
	return n


## Gives a road piece the darker night material (the model's own is made for daylight).
func _darken(piece: Node3D) -> void:
	for mi: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
		if _night_road == null:
			var m := mi.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
			m.albedo_color = Color(0.42, 0.42, 0.47)
			_night_road = m
		mi.material_override = _night_road


## A building standing in the middle of a tile, front towards +z turned by `rot`;
## some get a neon sign over the door. Not `shown`: the dice are thrown all the same, so
## the buildings around a lot stay what they were.
func _building(at: Vector3, rot: float, rng: RandomNumberGenerator, shown := true) -> void:
	var model: String = BUILDINGS[rng.randi_range(0, BUILDINGS.size() - 1)]
	if shown:
		var b := _model(model + "_withoutBase", self)
		b.position = at + Vector3(0, -0.1 * K, 0)
		b.rotation.y = rot
	if rng.randf() < 0.35:
		var word: String = NEON_WORDS[rng.randi_range(0, NEON_WORDS.size() - 1)]
		var color: Color = NEON_COLORS[rng.randi_range(0, NEON_COLORS.size() - 1)]
		if shown:
			var sign := _neon(word, color, at + Basis(Vector3.UP, rot) * Vector3(0, 4.6, 0.68 * K), 120)
			sign.rotation.y = rot


func _neon(word: String, color: Color, at: Vector3, font_size: int) -> Label3D:
	var sign := Label3D.new()
	sign.text = word
	sign.font_size = font_size
	sign.outline_size = 20
	sign.pixel_size = 0.01
	sign.modulate = color
	sign.outline_modulate = Color(color * 0.25, 1.0)
	sign.position = at
	add_child(sign)
	return sign


## What the casino built on a lot (see Resort). Fronts look at the casino, over the road;
## the neon on the roof turns to the camera, which mostly looks from behind.
func _lot_building(id: String, r: Rect2i) -> void:
	var c := Vector3(r.get_center().x, 0, r.get_center().y)
	var gold := Color(2.4, 1.6, 0.4)
	match id:
		"hotel":
			_facades("building_H_withoutBase", c, Vector3(1.5, 1.0, 0.72))
			_roof_neon("HOTEL", gold, c + Vector3(0, 15.0, 0), 180)
			Props.red_carpet(self, c.x - 1.5, c.x + 1.5, r.position.y - 2.2, r.position.y + 1.2)
			_lot_light(Vector3(c.x, 3.0, r.position.y - 1.0), Color(1.0, 0.8, 0.5))
		"restaurant":
			_facades("building_B_withoutBase", c + Vector3(0, 0, 1.0), Vector3(1.5, 1.0, 0.6))
			_roof_neon("RESTAURANT", Color(2.4, 0.5, 0.5), c + Vector3(0, 8.8, 1.0), 160)
			# A terrace in front, facing the street.
			for dx: float in [-3.6, -1.2, 1.2, 3.6]:
				var t := Vector3(c.x + dx, 0, r.position.y + 0.8)
				Props.spawn_asset(self, "Table_01", t, 0.0)
				Props.spawn_asset(self, "Chair_06", t + Vector3(-0.6, 0, 0), PI * 0.5)
				Props.spawn_asset(self, "Chair_06", t + Vector3(0.6, 0, 0), -PI * 0.5)
			_lot_light(Vector3(c.x, 2.8, r.position.y + 0.6), Color(1.0, 0.65, 0.4))
		"parking":
			_lot_parking(r, c)


## The rival's casino (see Rival): a building site with his name on it, then his casino,
## built like the player's (RivalCasino).
func _rival_building(l: Dictionary) -> void:
	var r: Rect2i = l.rect
	var c := Vector3(r.get_center().x, 0, r.get_center().y)
	if not l.built:
		Props.dashed_plot(self, r, l.text)
		var rng := RandomNumberGenerator.new()
		rng.seed = 5  # the same site every time
		for i in 7:
			var m := _model(["box_A", "box_B", "dumpster"][i % 3], self)
			m.position = c + Vector3(rng.randf_range(-6.0, 6.0), 0, rng.randf_range(-2.5, 3.0))
			m.rotation.y = rng.randf() * TAU
		return
	var casino := RivalCasino.new()
	add_child(casino)
	casino.build(r, String(l.name), l.get("bought", false))


## A building with a street front on both long sides, two models back to back: the
## camera mostly looks from behind, and these models have bare backs.
func _facades(model: String, c: Vector3, stretch: Vector3) -> void:
	for side: int in [-1, 1]:
		var b := _model(model, self)
		b.scale = stretch * K
		b.rotation.y = 0.0 if side > 0 else PI
		# The model's middle is about its own origin: each half stands on its side.
		var depth := 5.85 * stretch.z
		b.position = c + Vector3(0, -0.1 * K, side * depth * 0.5)


## A sign over a roof that turns to wherever the camera is.
func _roof_neon(word: String, color: Color, at: Vector3, font_size: int) -> void:
	var sign := _neon(word, color, at, font_size)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED


func _lot_parking(r: Rect2i, c: Vector3) -> void:
	_plane(Rect2(r.position.x, r.position.y, r.size.x, r.size.y), 0.012, Color(0.1, 0.1, 0.12))
	var lines := []
	var white := _mat(Color(0.75, 0.75, 0.7))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11  # the same cars every time
	for row: int in [0, 1]:
		var z_mid: float = r.position.y + (2.0 if row == 0 else r.size.y - 2.0)
		var stall := float(r.position.x) + 0.6
		while stall < r.end.x - 0.5:
			lines.append([Vector3(0.1, 0.02, 3.6), Vector3(stall, 0.02, z_mid), white])
			if rng.randf() < 0.7 and stall + 2.9 < r.end.x:
				var car := _model(CARS[rng.randi_range(0, 3)], self)
				car.scale = Vector3.ONE * K * 0.62
				car.position = Vector3(stall + 1.45, 0, z_mid)
				car.rotation.y = 0.0 if row == 0 else PI
			stall += 2.9
	Props.add_boxes(self, lines)
	_roof_neon("PARKING", Color(0.5, 1.6, 2.4), c + Vector3(0, 3.6, 0), 160)
	_lot_light(c + Vector3(0, 4.0, 0), Color(0.75, 0.85, 1.0))


func _lot_light(at: Vector3, color: Color) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = 2.0
	light.omni_range = 11.0
	add_child(light)


## A plaza tile: a couple of bushes, maybe a bench or a hydrant.
func _plaza(at: Vector3, rng: RandomNumberGenerator) -> void:
	for i in rng.randi_range(1, 3):
		var what: String = "bush" if rng.randf() < 0.6 else ["bench", "firehydrant", "trash_A"][rng.randi_range(0, 2)]
		var m := _model(what, self)
		m.position = at + Vector3(rng.randf_range(-3.5, 3.5), 0, rng.randf_range(-3.5, 3.5))
		m.rotation.y = rng.randi_range(0, 3) * PI * 0.5


## A street lamp turned by `rot` (-PI/2: the arm reaches towards +z), with a warm light.
func _lamp(at: Vector3, rot: float) -> void:
	var lamp := _model("streetlight", self)
	lamp.position = at
	lamp.rotation.y = rot
	var light := OmniLight3D.new()
	light.position = at + Vector3(0, 4.0, 0) + Basis(Vector3.UP, rot) * Vector3(-0.9, 0, 0)
	light.light_color = Color(1.0, 0.8, 0.55)
	light.light_energy = 1.6
	light.omni_range = 9.0
	add_child(light)


func _mat(c: Color, emit := 0.0) -> StandardMaterial3D:
	var key := "%s/%s" % [c, emit]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.8
		if emit > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = emit
		_mats[key] = m
	return _mats[key]


func _plane(r: Rect2, y: float, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = r.size
	mi.mesh = pm
	mi.position = Vector3(r.get_center().x, y, r.get_center().y)
	mi.material_override = _mat(c)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## A VIP car pulls up at the door (`door_x`), lets one guest out on the sidewalk
## side, calling `unload(where)`, and drives away. Returns false when the bus or
## another car is at the curb (the guest walks in instead).
func vip_car(door_x: float, unload: Callable) -> bool:
	if _curb_busy:
		return false
	_curb_busy = true
	var model_id: String = VIP_CARS.keys().pick_random()
	var spec: Dictionary = VIP_CARS[model_id]
	var car := (load(VIP_DIR + model_id + ".glb") as PackedScene).instantiate() as Node3D
	car.scale = Vector3.ONE * VIP_SCALE
	car.rotation.y = -PI * 0.5  # its front (+z) leads the way, towards -x
	if _paint_shader == null:
		_paint_shader = Shader.new()
		_paint_shader.code = PAINT_SHADER
	var paint := ShaderMaterial.new()
	paint.shader = _paint_shader
	paint.set_shader_parameter("paint", Color(spec.paints.pick_random()))
	paint.set_shader_parameter("hue", spec.hue)
	for mi: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		var base := mi.get_active_material(0) as BaseMaterial3D
		if base and base.albedo_texture:
			paint.set_shader_parameter("tex", base.albedo_texture)
			mi.material_override = paint
	var holder := Node3D.new()
	holder.name = "VipCar"
	holder.add_child(car)
	_traffic.add_child(holder)
	var z := _front + SIDEWALK + ROAD * 0.25
	holder.position = Vector3(door_x + 70.0, 0, z)
	var tw := holder.create_tween()
	tw.tween_property(holder, "position:x", door_x, 4.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.6)
	tw.tween_callback(unload.bind(Vector3(door_x, 0, z - 1.4)))
	tw.tween_interval(1.4)
	tw.tween_property(holder, "position:x", door_x - 80.0, 4.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_curb_busy = false
		holder.queue_free())
	return true


## A tour bus drives in along the lane next to the casino (traffic keeps right, so it
## comes from +x), stops with its door at `door_x`, lets `n` passengers off on the
## sidewalk side, calling `unload(where)` for each, and drives away.
func tour_bus(door_x: float, n: int, unload: Callable) -> void:
	var bus := Node3D.new()
	bus.name = "TourBus"
	_traffic.add_child(bus)
	_curb_busy = true
	var z := _front + SIDEWALK + ROAD * 0.25
	var half := 13.7 * BUS_SCALE * 0.5
	var model: Node3D = (load(BUS_MODEL) as PackedScene).instantiate()
	model.scale = Vector3.ONE * BUS_SCALE
	model.rotation.y = -PI * 0.5  # its front (+z) leads the way, towards -x
	bus.add_child(model)
	var body := _mat(BUS_COLOR)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m != null and m.resource_name == "body light blue":
				mi.set_surface_override_material(i, body)
	for s: int in [-1, 1]:
		var sign := Label3D.new()
		sign.text = "CASINO TOURS"
		sign.font_size = 96
		sign.outline_size = 18
		sign.pixel_size = 0.006
		sign.modulate = Color(1.0, 0.85, 0.4)
		sign.outline_modulate = Color(0.2, 0.03, 0.25)
		sign.position = Vector3(0.0, 1.2, s * 1.52)  # between the wheels, under the windows
		sign.rotation.y = 0.0 if s > 0 else PI
		bus.add_child(sign)
	var stop := door_x + half - 1.6
	bus.position = Vector3(stop + 70.0, 0, z)
	var tw := bus.create_tween()
	tw.tween_property(bus, "position:x", stop, 5.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.8)
	for i in n:
		tw.tween_callback(unload.bind(Vector3(door_x, 0, z - 1.6)))
		tw.tween_interval(0.45)
	tw.tween_interval(1.2)
	tw.tween_property(bus, "position:x", stop - 80.0, 5.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_curb_busy = false
		bus.queue_free())
