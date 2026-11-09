class_name CasinoSign
extends Node3D
## The sign over the street door: a board on two posts, tilted to the street, with the
## name in neon, the rating in lamps (lit stars out of five) and a border of chasing bulbs.

const WIDTH := 4.3
const HEIGHT := 1.5
const FACE_SCALE := 0.68  # WIDTH and the rest are before it: a smaller sign hides less of the floor
const ROOF := 2.85  # height of the board's lower edge: guests walk under it
const POST_X := 1.32
const TILT := -0.6  # back, to face the camera over the street
const BULB_R := 0.055
const BULB_STEP := 0.26  # m between bulbs
const CHASE_GROUPS := 3
const CHASE_TIME := 0.16  # s a group stays lit
const ARCH_R := 0.85
const FRAME := Color("c9973a")
const BOARD := Color("2a0a18")
const RAY_A := Color("7a1228")
const RAY_B := Color("3d0a1c")
const NEON := Color(1.0, 0.32, 0.72)
const BULB_ON := Color(1.0, 0.86, 0.5)
const BULB_OFF := Color(0.34, 0.25, 0.14)
const STAR_ON := Color(1.2, 0.85, 0.3)
const STAR_OFF := Color(0.2, 0.15, 0.13)

var _bulbs: Array[StandardMaterial3D] = []  # one material per chase group
var _lit_group := -1
var _stars: Array[Sprite3D] = []
var _title: Label3D


func _init() -> void:
	for x: float in [-POST_X, POST_X]:
		_box(self, Vector3(0.14, ROOF + 0.1, 0.14), Vector3(x, (ROOF + 0.1) * 0.5, 0), FRAME)
		_box(self, Vector3(0.3, 0.08, 0.3), Vector3(x, 0.04, 0), BOARD)
	var face := Node3D.new()
	face.position = Vector3(0, ROOF, 0)
	face.rotation.x = TILT
	face.scale = Vector3.ONE * FACE_SCALE
	add_child(face)
	for i in CHASE_GROUPS:
		_bulbs.append(Props.glow_mat(BULB_OFF, 0.0))
	_board(face)
	_arch(face)
	_border(face)
	_name(face)
	_star_row(face)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.75, 0.55)
	glow.light_energy = 1.6
	glow.omni_range = 5.0
	glow.position = Vector3(0, ROOF - 0.6, 1.0)
	add_child(glow)


## Another name in another neon (the rival's sign, see RivalCasino); a long one is
## written smaller to fit the board.
func set_title(text: String, color: Color) -> void:
	_title.text = text
	_title.font_size = mini(170, roundi(170.0 * 7.0 / maxf(text.length(), 1.0)))
	_title.modulate = Color(color.r * 1.8, color.g * 1.8, color.b * 1.8)
	_title.outline_modulate = Color(color.r * 0.5, color.g * 0.1, color.b * 0.4)


## Lights `count` stars of the row.
func set_stars(count: int) -> void:
	for i in _stars.size():
		_stars[i].modulate = STAR_ON if i < count else STAR_OFF


## Runs on real time: the lights don't stop when the game is paused.
func _process(_delta: float) -> void:
	var group := int(Time.get_ticks_msec() / 1000.0 / CHASE_TIME) % CHASE_GROUPS
	if group == _lit_group:
		return
	_lit_group = group
	for i in _bulbs.size():
		var on := i == group
		_bulbs[i].albedo_color = BULB_ON if on else BULB_OFF
		_bulbs[i].emission = BULB_ON
		_bulbs[i].emission_energy_multiplier = 3.0 if on else 0.0


func _board(face: Node3D) -> void:
	_box(face, Vector3(WIDTH + 0.14, HEIGHT + 0.14, 0.1), Vector3(0, HEIGHT * 0.5, -0.05), FRAME)
	_box(face, Vector3(WIDTH, HEIGHT, 0.1), Vector3(0, HEIGHT * 0.5, 0.02), BOARD)


## A half disc over the board: sun rays and a crown of bulbs.
func _arch(face: Node3D) -> void:
	var center := Vector3(0, HEIGHT, -0.03)
	var disc := CylinderMesh.new()
	disc.top_radius = ARCH_R + 0.07
	disc.bottom_radius = ARCH_R + 0.07
	disc.height = 0.1
	disc.radial_segments = 40
	var back := MeshInstance3D.new()
	back.mesh = disc
	back.material_override = Props.flat_mat(FRAME)
	back.position = center + Vector3(0, 0, -0.02)
	back.rotation.x = PI * 0.5
	face.add_child(back)
	const RAYS := 13
	for i in RAYS:
		var a := PI * (i + 0.5) / RAYS
		var ray := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(0.36, ARCH_R, 0.02)
		ray.mesh = prism
		ray.material_override = Props.flat_mat(RAY_A if i % 2 == 0 else RAY_B)
		# The prism's point at the center, its base on the rim.
		ray.position = center + Vector3(cos(a), sin(a), 0) * ARCH_R * 0.5 + Vector3(0, 0, 0.05)
		ray.rotation.z = a + PI * 0.5
		face.add_child(ray)
	const ARCH_BULBS := 11
	for i in ARCH_BULBS:
		var a := PI * (i + 1.0) / (ARCH_BULBS + 1.0)
		_bulb(face, center + Vector3(cos(a), sin(a), 0) * (ARCH_R - 0.03) + Vector3(0, 0, 0.08), i)


func _border(face: Node3D) -> void:
	var n := 0
	var cols := roundi(WIDTH / BULB_STEP)
	var rows := roundi(HEIGHT / BULB_STEP)
	for i in cols + 1:
		var x := -WIDTH * 0.5 + 0.05 + (WIDTH - 0.1) * i / cols
		_bulb(face, Vector3(x, 0.05, 0.1), n)
		n += 1
	for i in range(1, rows):
		_bulb(face, Vector3(WIDTH * 0.5 - 0.05, 0.05 + (HEIGHT - 0.1) * i / rows, 0.1), n)
		n += 1
	for i in range(cols, -1, -1):
		var x := -WIDTH * 0.5 + 0.05 + (WIDTH - 0.1) * i / cols
		# The middle of the top edge is under the arch: no lamps across it.
		if absf(x) > ARCH_R:
			_bulb(face, Vector3(x, HEIGHT - 0.05, 0.1), n)
		n += 1
	for i in range(rows - 1, 0, -1):
		_bulb(face, Vector3(-WIDTH * 0.5 + 0.05, 0.05 + (HEIGHT - 0.1) * i / rows, 0.1), n)
		n += 1


func _name(face: Node3D) -> void:
	var l := Label3D.new()
	_title = l
	l.text = "CASINO"
	l.font = UiSkin.show_font()
	l.font_size = 170
	l.pixel_size = 0.0058
	l.outline_size = 26
	l.outline_modulate = Color(0.55, 0.04, 0.3)
	l.modulate = Color(NEON.r * 1.8, NEON.g * 1.8, NEON.b * 1.8)
	l.shaded = false
	l.position = Vector3(0, HEIGHT * 0.66, 0.1)
	face.add_child(l)


func _star_row(face: Node3D) -> void:
	var tex := Props.stars_texture(1, Color.WHITE)
	for i in Rating.MAX_STARS:
		var s := Sprite3D.new()
		s.texture = tex
		s.pixel_size = 0.0056
		s.shaded = false
		s.position = Vector3((i - (Rating.MAX_STARS - 1) * 0.5) * 0.46, 0.32, 0.1)
		face.add_child(s)
		_stars.append(s)


func _bulb(parent: Node3D, pos: Vector3, index: int) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = BULB_R
	mesh.height = BULB_R * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	var bulb := MeshInstance3D.new()
	bulb.mesh = mesh
	bulb.material_override = _bulbs[index % CHASE_GROUPS]
	bulb.position = pos
	parent.add_child(bulb)


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var box := MeshInstance3D.new()
	box.mesh = mesh
	box.material_override = Props.flat_mat(color)
	box.position = pos
	parent.add_child(box)
