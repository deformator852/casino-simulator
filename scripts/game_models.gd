class_name GameModels
## Table games built from primitive shapes. Every shape samples a single point
## of the Casino Free palette texture, the same way the pack's own models are
## colored, so they share its material and look.
##
## Named nodes are animated by Placeable: "Wheel" spins, "Ball" orbits, "Dice_*" roll.

const PALETTE := Catalog.ASSET_DIR + "Table_06_Textures_4.png"

# Palette points (UV) picked to match the pack's colors.
const WHITE := Vector2(0.89, 0.56)
const GREY := Vector2(0.89, 0.75)
const BLACK := Vector2(0.89, 0.99)
const SLATE := Vector2(0.94, 0.85)
const WOOD := Vector2(0.84, 0.92)
const RED := Vector2(0.02, 0.95)
const GOLD := Vector2(0.66, 0.72)
const GOLD_DARK := Vector2(0.68, 0.88)
const FELT := Vector2(0.46, 0.88)
const BLUE := Vector2(0.3, 0.97)
const PURPLE := Vector2(0.16, 0.86)
const ORANGE := Vector2(0.73, 0.82)

static var _mat: StandardMaterial3D


static func build(model: String) -> Node3D:
	var root := Node3D.new()
	root.name = model
	match model:
		"roulette":
			_roulette(root)
		"dice_table":
			_dice_table(root)
		"money_wheel":
			_money_wheel(root)
		"lantern_post":
			_lantern_post(root)
		"bar":
			_bar(root)
		"restroom":
			_restroom(root)
		_:
			push_error("Unknown game model: " + model)
	return root


# --- models ------------------------------------------------------------------

static func _roulette(root: Node3D) -> void:
	_table_base(root, Vector2(2.8, 1.4))
	_stadium(root, Vector2(2.8, 1.4), 0.08, 0.76, WOOD)
	_stadium(root, Vector2(2.68, 1.28), 0.02, 0.84, FELT)

	# Wheel on the left end of the table.
	var bowl := Vector3(-0.7, 0.85, 0)
	_add(root, _cyl(0.56, 0.6, 0.12), WOOD, bowl + Vector3(0, 0.06, 0))
	_add(root, _torus(0.5, 0.58), GOLD, bowl + Vector3(0, 0.12, 0))
	var wheel := Node3D.new()
	wheel.name = "Wheel"
	wheel.position = bowl + Vector3(0, 0.12, 0)
	root.add_child(wheel)
	_add(wheel, _cyl(0.47, 0.47, 0.03), BLACK)
	for i in 37:
		var a := TAU * i / 37.0
		var col := FELT if i == 0 else (RED if i % 2 == 1 else BLACK)
		_add(wheel, _box(Vector3(0.07, 0.03, 0.1)), col, Vector3(sin(a), 0.02, cos(a)) * Vector3(0.39, 1, 0.39), Vector3(0, a, 0))
	_add(wheel, _cyl(0.06, 0.25, 0.1), GOLD, Vector3(0, 0.06, 0))
	_add(wheel, _cyl(0.025, 0.025, 0.16), GOLD_DARK, Vector3(0, 0.15, 0))
	for i in 4:
		_add(wheel, _box(Vector3(0.3, 0.025, 0.025)), GOLD_DARK, Vector3(0, 0.2, 0), Vector3(0, PI * 0.25 * i, 0))
	var ball_pivot := Node3D.new()
	ball_pivot.name = "Ball"
	ball_pivot.position = wheel.position
	root.add_child(ball_pivot)
	_add(ball_pivot, _sphere(0.035), WHITE, Vector3(0, 0.07, 0.44))

	# Betting layout: 3 rows x 12 numbers plus zero.
	var cell := Vector2(0.09, 0.12)
	var origin := Vector3(0.0, 0.855, -0.2)
	_add(root, _box(Vector3(cell.x * 13 + 0.04, 0.004, cell.y * 3 + 0.04)), WHITE, origin + Vector3(cell.x * 6.5, 0, cell.y))
	_add(root, _box(Vector3(cell.x - 0.012, 0.01, cell.y * 3 - 0.012)), FELT, origin + Vector3(cell.x * 0.5, 0.004, cell.y))
	for c in 12:
		for r in 3:
			var n := c * 3 + r + 1
			var p := origin + Vector3(cell.x * (c + 1.5), 0.004, cell.y * r)
			_add(root, _box(Vector3(cell.x - 0.012, 0.01, cell.y - 0.012)), RED if n % 2 == 1 else BLACK, p)
	for i in 3:
		_add(root, _box(Vector3(cell.x * 4 - 0.012, 0.01, 0.1)), FELT, origin + Vector3(cell.x * (4 * i + 3), 0.004, cell.y * 2 + 0.13))
		_add(root, _box(Vector3(cell.x * 4 - 0.03, 0.012, 0.012)), WHITE, origin + Vector3(cell.x * (4 * i + 3), 0.006, cell.y * 2 + 0.13))

	_chips(root, [Vector3(0.35, 0.86, 0.35), Vector3(0.9, 0.86, 0.3), Vector3(0.55, 0.86, -0.45), Vector3(-0.1, 0.86, 0.45)])


static func _dice_table(root: Node3D) -> void:
	var size := Vector2(2.8, 1.4)
	_table_base(root, size)
	_add(root, _box(Vector3(size.x, 0.08, size.y)), WOOD, Vector3(0, 0.8, -0.2))
	_add(root, _box(Vector3(size.x - 0.2, 0.02, size.y - 0.2)), BLUE, Vector3(0, 0.85, -0.2))
	# Padded rail with a gold trim; rounded corner posts.
	for s: int in [-1, 1]:
		_add(root, _box(Vector3(size.x - 0.1, 0.16, 0.1)), WOOD, Vector3(0, 0.92, -0.2 + s * (size.y * 0.5 - 0.05)))
		_add(root, _box(Vector3(size.x - 0.1, 0.03, 0.06)), GOLD, Vector3(0, 1.01, -0.2 + s * (size.y * 0.5 - 0.05)))
		_add(root, _box(Vector3(0.1, 0.16, size.y - 0.1)), WOOD, Vector3(s * (size.x * 0.5 - 0.05), 0.92, -0.2))
		_add(root, _box(Vector3(0.06, 0.03, size.y - 0.1)), GOLD, Vector3(s * (size.x * 0.5 - 0.05), 1.01, -0.2))
		for t: int in [-1, 1]:
			_add(root, _cyl(0.07, 0.07, 0.18), GOLD_DARK, Vector3(s * (size.x * 0.5 - 0.05), 0.93, -0.2 + t * (size.y * 0.5 - 0.05)))
	# Felt markings: pass line, field and a couple of boxes.
	_add(root, _box(Vector3(2.3, 0.006, 0.03)), WHITE, Vector3(0, 0.862, 0.25))
	_add(root, _box(Vector3(2.3, 0.006, 0.03)), WHITE, Vector3(0, 0.862, 0.05))
	_add(root, _box(Vector3(1.2, 0.006, 0.22)), GOLD, Vector3(0, 0.862, -0.22))
	for i in 6:
		_add(root, _box(Vector3(0.16, 0.006, 0.16)), WHITE, Vector3(-0.45 + i * 0.18, 0.864, -0.55))
		_add(root, _box(Vector3(0.13, 0.008, 0.13)), BLUE, Vector3(-0.45 + i * 0.18, 0.865, -0.55))
	for i in 2:
		var dice := Node3D.new()
		dice.name = "Dice_%d" % (i + 1)
		dice.position = Vector3(-0.15 + i * 0.22, 0.9, -0.1)
		dice.rotation.y = 0.3 + i * 0.5
		root.add_child(dice)
		_add(dice, _box(Vector3.ONE * 0.09), RED)
		for p in [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(0, 0)]:
			_add(dice, _cyl(0.011, 0.011, 0.004), WHITE, Vector3(p.x * 0.025, 0.045, p.y * 0.025))
	_chips(root, [Vector3(0.9, 0.86, 0.15), Vector3(-0.9, 0.86, 0.18), Vector3(0.5, 0.86, -0.75), Vector3(-0.6, 0.86, -0.7)])


static func _money_wheel(root: Node3D) -> void:
	var c := Vector3(0, 1.55, -0.55)
	# Stand: base, column and a back plate.
	_add(root, _cyl(0.5, 0.55, 0.1), WOOD, Vector3(0, 0.05, -0.55))
	_add(root, _cyl(0.42, 0.42, 0.04), GOLD, Vector3(0, 0.12, -0.55))
	_add(root, _cyl(0.1, 0.14, 0.8), WHITE, Vector3(0, 0.5, -0.6))
	_add(root, _cyl(0.86, 0.86, 0.08), WHITE, c + Vector3(0, 0, -0.08), Vector3(PI * 0.5, 0, 0))
	_add(root, _torus(0.8, 0.9), GOLD, c + Vector3(0, 0, -0.02), Vector3(PI * 0.5, 0, 0))

	var wheel := Node3D.new()
	wheel.name = "Wheel"
	wheel.position = c
	root.add_child(wheel)
	var cols := [RED, BLUE, GOLD, FELT, PURPLE, ORANGE]
	var seg_cols: Array[Vector2] = []
	for i in 24:
		seg_cols.append(cols[i % cols.size()] if i % 8 != 0 else BLACK)
	var face := MeshInstance3D.new()
	face.mesh = _wedges(0.2, 0.78, seg_cols)
	wheel.add_child(face)
	for i in seg_cols.size():
		var a := TAU * i / seg_cols.size()
		_add(wheel, _cyl(0.018, 0.018, 0.08), GOLD_DARK, Vector3(-sin(a), cos(a), 0) * Vector3(0.78, 0.78, 0) + Vector3(0, 0, 0.03), Vector3(PI * 0.5, 0, 0))
	_add(wheel, _cyl(0.22, 0.22, 0.06), BLACK, Vector3(0, 0, 0.01), Vector3(PI * 0.5, 0, 0))
	_add(wheel, _cyl(0.14, 0.18, 0.08), GOLD, Vector3(0, 0, 0.04), Vector3(PI * 0.5, 0, 0))

	# Pointer on top.
	var pointer := _add(root, _prism(Vector3(0.14, 0.2, 0.06)), RED, c + Vector3(0, 0.92, 0.06), Vector3(0, 0, PI))
	pointer.name = "Pointer"
	_add(root, _sphere(0.06), GOLD, c + Vector3(0, 1.03, 0.06))


## Wooden post with an arm to hang a paper lantern from.
static func _lantern_post(root: Node3D) -> void:
	_add(root, _cyl(0.2, 0.24, 0.08), WOOD, Vector3(0, 0.04, 0))
	_add(root, _cyl(0.04, 0.05, 1.9), WOOD, Vector3(-0.15, 0.95, 0))
	_add(root, _box(Vector3(0.5, 0.05, 0.05)), WOOD, Vector3(0.07, 1.85, 0))
	_add(root, _cyl(0.008, 0.008, 0.06), BLACK, Vector3(0.22, 1.82, 0))


## Bar, 3 x 2 cells, open to +Z: a counter with a gold top and a shelf of bottles
## behind it (the bartender stands between them).
static func _bar(root: Node3D) -> void:
	_add(root, _box(Vector3(2.9, 1.0, 0.55)), WOOD, Vector3(0, 0.5, -0.12))
	_add(root, _box(Vector3(2.96, 0.06, 0.65)), GOLD_DARK, Vector3(0, 1.03, -0.12))
	_add(root, _box(Vector3(2.9, 0.06, 0.04)), GOLD, Vector3(0, 0.15, 0.17))
	for x in [-1.0, 0.0, 1.0]:
		_add(root, _box(Vector3(0.7, 0.6, 0.02)), RED, Vector3(x, 0.55, 0.16))
	# Shelf against the back with rows of bottles.
	_add(root, _box(Vector3(2.9, 2.1, 0.22)), WOOD, Vector3(0, 1.05, -0.88))
	var bottle_cols: Array[Vector2] = [FELT, BLUE, ORANGE, PURPLE, RED, GOLD]
	for row in 2:
		var y := 1.12 + row * 0.55
		_add(root, _box(Vector3(2.8, 0.04, 0.26)), GOLD_DARK, Vector3(0, y - 0.02, -0.78))
		for i in 11:
			var p := Vector3(-1.25 + i * 0.25, y, -0.78)
			var col: Vector2 = bottle_cols[(i + row * 3) % bottle_cols.size()]
			_add(root, _cyl(0.045, 0.05, 0.24, 10), col, p + Vector3(0, 0.12, 0))
			_add(root, _cyl(0.015, 0.02, 0.08, 8), col, p + Vector3(0, 0.28, 0))
	# Glasses on the counter.
	for x in [-0.9, -0.15, 0.7]:
		_add(root, _cyl(0.04, 0.03, 0.12, 10), WHITE, Vector3(x, 1.12, 0.0))


## Restroom doors, 2 x 1 cells, set into the wall behind (-Z): two wooden doors in a
## gold frame over a dark recess, and a neon "WC" on a panel above them.
static func _restroom(root: Node3D) -> void:
	var back := -0.5
	_add(root, _box(Vector3(2.0, 2.3, 0.04)), BLACK, Vector3(0, 1.15, back + 0.02))
	for x in [-0.97, 0.0, 0.97]:
		_add(root, _box(Vector3(0.1, 2.3, 0.14)), GOLD_DARK, Vector3(x, 1.15, back + 0.07))
	_add(root, _box(Vector3(2.04, 0.1, 0.16)), GOLD, Vector3(0, 2.33, back + 0.08))
	for s: int in [-1, 1]:
		var door := Vector3(s * 0.49, 1.08, back + 0.06)
		_add(root, _box(Vector3(0.84, 2.14, 0.05)), WOOD, door)
		_add(root, _box(Vector3(0.64, 1.7, 0.01)), BLACK, door + Vector3(0, 0.04, 0.03))
		_add(root, _sphere(0.035), GOLD, door + Vector3(-s * 0.3, -0.05, 0.05))
		# Gold figure: a head and a body (a dress on the right door).
		_add(root, _sphere(0.06), GOLD, door + Vector3(0, 0.5, 0.05))
		_add(root, _box(Vector3(0.1, 0.2, 0.01)) if s < 0 else _prism(Vector3(0.16, 0.22, 0.01)), GOLD, door + Vector3(0, 0.31, 0.05))
	# Sign panel over the doors.
	_add(root, _box(Vector3(1.1, 0.42, 0.06)), BLACK, Vector3(0, 2.62, back + 0.04))
	_add(root, _box(Vector3(1.16, 0.04, 0.08)), GOLD, Vector3(0, 2.85, back + 0.05))
	_add(root, _box(Vector3(1.16, 0.04, 0.08)), GOLD, Vector3(0, 2.39, back + 0.05))
	var sign := Label3D.new()
	sign.text = "WC"
	sign.font_size = 96
	sign.outline_size = 18
	sign.pixel_size = 0.0035
	sign.modulate = Color(2.4, 0.7, 2.0)
	sign.outline_modulate = Color(0.6, 0.1, 0.8)
	sign.position = Vector3(0, 2.62, back + 0.09)
	root.add_child(sign)


## Two white pedestals like the pack's card table.
static func _table_base(root: Node3D, size: Vector2) -> void:
	for s: int in [-1, 1]:
		var x := s * size.x * 0.28
		_add(root, _cyl(0.32, 0.36, 0.06), GREY, Vector3(x, 0.03, -0.2))
		_add(root, _cyl(0.2, 0.26, 0.7), WHITE, Vector3(x, 0.41, -0.2))


## Rounded slab along X: a box with half-cylinder ends.
static func _stadium(root: Node3D, size: Vector2, h: float, y: float, col: Vector2) -> void:
	var r := size.y * 0.5
	_add(root, _box(Vector3(size.x - size.y, h, size.y)), col, Vector3(0, y + h * 0.5, -0.2))
	for s: int in [-1, 1]:
		_add(root, _cyl(r, r, h, 32), col, Vector3(s * (size.x * 0.5 - r), y + h * 0.5, -0.2))


static func _chips(root: Node3D, spots: Array) -> void:
	var cols := [RED, BLUE, GOLD, BLACK, WHITE]
	for i in spots.size():
		var p: Vector3 = spots[i]
		for k in 2 + i % 3:
			_add(root, _cyl(0.035, 0.035, 0.014), cols[(i + k) % cols.size()], p + Vector3(0, 0.007 + k * 0.016, 0))


# --- shape helpers -------------------------------------------------------------

static func _add(parent: Node3D, prim: PrimitiveMesh, col: Vector2, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var arrays := prim.get_mesh_arrays()
	var count: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var uv := PackedVector2Array()
	uv.resize(count)
	uv.fill(col)
	arrays[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _material())
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


## Flat ring facing +Z split into equal sectors, one palette color each.
static func _wedges(inner: float, outer: float, cols: Array[Vector2]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	var n := cols.size()
	for i in n:
		var a0 := TAU * (i - 0.5) / n
		var a1 := TAU * (i + 0.5) / n
		var d0 := Vector3(-sin(a0), cos(a0), 0)
		var d1 := Vector3(-sin(a1), cos(a1), 0)
		st.set_uv(cols[i])
		for v in [d0 * inner, d1 * outer, d0 * outer, d0 * inner, d1 * inner, d1 * outer]:
			st.add_vertex(v)
	var mesh := st.commit()
	mesh.surface_set_material(0, _material())
	return mesh


static func _material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.albedo_texture = load(PALETTE)
		_mat.roughness = 0.75
	return _mat


static func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func _cyl(top: float, bottom: float, h: float, segments := 24) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = segments
	m.rings = 1
	return m


static func _torus(inner: float, outer: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 32
	m.ring_segments = 8
	return m


static func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 12
	m.rings = 6
	return m


static func _prism(size: Vector3) -> PrismMesh:
	var m := PrismMesh.new()
	m.size = size
	return m
