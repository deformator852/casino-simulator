class_name Props
## Builders for the scenery Main puts around the halls: CCTV cameras, the
## sportsbook's video wall, plots for sale, staff doors and the vault. Each takes
## the node to add to and plain values, and knows nothing of the game's state.

const CCTV_SCALE := 1.6  # cameras are drawn big enough to read from the game camera
const LOOT_SCALE := 2.2  # cash and gold too
## Where the vault's piles go, in room coordinates, filled front to back.
const VAULT_SPOTS: Array[Vector3] = [
	Vector3(1.4, 0, 5.2), Vector3(2.4, 0, 5.2), Vector3(3.4, 0, 5.2), Vector3(4.4, 0, 5.2),
	Vector3(1.4, 0, 4.3), Vector3(2.4, 0, 4.3), Vector3(3.4, 0, 4.3), Vector3(4.4, 0, 4.3),
	Vector3(1.4, 0, 3.4), Vector3(2.4, 0, 3.4), Vector3(3.4, 0, 3.4), Vector3(4.4, 0, 3.4),
]


static func flat_mat(c: Color, transparent := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func glow_mat(c: Color, energy: float) -> StandardMaterial3D:
	var m := flat_mat(c)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


## One of the casino pack's models.
static func spawn_asset(parent: Node, asset: String, pos: Vector3, yaw := 0.0) -> Node3D:
	var n := (load(Catalog.ASSET_DIR + asset + ".glb") as PackedScene).instantiate() as Node3D
	n.position = pos
	n.rotation.y = yaw
	parent.add_child(n)
	return n


## Adds boxes given as [size, position, material].
static func add_boxes(parent: Node3D, boxes: Array) -> void:
	for b: Array in boxes:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = b[0]
		mi.mesh = bm
		mi.position = b[1]
		mi.material_override = b[2]
		parent.add_child(mi)


## A security camera on a wall bracket, looking down into the hall (`yaw` turns it
## from straight ahead, +z). Tagged "cctv" so Main can show it only with a security room.
static func cctv_camera(parent: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var cam := Node3D.new()
	cam.set_meta("cctv", true)
	cam.position = pos
	cam.rotation.y = yaw
	cam.scale = Vector3.ONE * CCTV_SCALE
	parent.add_child(cam)
	var body := Node3D.new()
	body.rotation.x = -0.45  # tilted down
	cam.add_child(body)
	add_boxes(body, [
		[Vector3(0.06, 0.06, 0.16), Vector3(0, 0, 0.06), flat_mat(Color(0.12, 0.12, 0.14))],  # bracket
		[Vector3(0.16, 0.14, 0.32), Vector3(0, -0.06, 0.2), flat_mat(Color(0.85, 0.85, 0.88))],  # body
		[Vector3(0.1, 0.1, 0.04), Vector3(0, -0.06, 0.37), flat_mat(Color(0.03, 0.03, 0.05))],  # lens
	])
	var led := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.018
	sm.height = 0.036
	led.mesh = sm
	led.position = Vector3(0.05, 0.02, 0.36)
	led.material_override = glow_mat(Color(1.0, 0.1, 0.1), 3.0)
	body.add_child(led)
	return cam


## The big screen on the sportsbook's back wall (centered at `x`, on the wall line
## `z`): a pitch with the live score over it and the board of the day beside it.
## Returns {root, score, board}; the two labels are filled by Main.
static func video_wall(parent: Node3D, x: float, z: float, width: float) -> Dictionary:
	var root := Node3D.new()
	root.position = Vector3(x, 0, z + 0.06)
	parent.add_child(root)
	var gold := flat_mat(Color(0.85, 0.68, 0.3))
	var white := glow_mat(Color(0.9, 0.95, 0.9), 1.2)
	var pw := width * 0.55  # the pitch on the left
	var px := -width * 0.5 + 0.15 + pw * 0.5
	var boxes := [
		[Vector3(width, 2.3, 0.08), Vector3(0, 1.65, 0), flat_mat(Color(0.02, 0.02, 0.03))],
		[Vector3(width + 0.1, 0.06, 0.1), Vector3(0, 2.82, 0.01), gold],
		[Vector3(width + 0.1, 0.06, 0.1), Vector3(0, 0.48, 0.01), gold],
		[Vector3(pw, 1.35, 0.02), Vector3(px, 1.45, 0.05), glow_mat(Color(0.1, 0.45, 0.15), 0.9)],  # pitch
		[Vector3(0.03, 1.25, 0.01), Vector3(px, 1.45, 0.065), white],  # halfway line
	]
	for s: int in [-1, 1]:
		boxes.append([Vector3(pw - 0.1, 0.03, 0.01), Vector3(px, 1.45 + s * 0.62, 0.065), white])  # touchlines
		boxes.append([Vector3(0.03, 1.25, 0.01), Vector3(px + s * (pw * 0.5 - 0.05), 1.45, 0.065), white])  # goal lines
		boxes.append([Vector3(0.03, 0.6, 0.01), Vector3(px + s * (pw * 0.5 - 0.45), 1.45, 0.065), white])  # penalty boxes
		boxes.append([Vector3(0.4, 0.03, 0.01), Vector3(px + s * (pw * 0.5 - 0.25), 1.75, 0.065), white])
		boxes.append([Vector3(0.4, 0.03, 0.01), Vector3(px + s * (pw * 0.5 - 0.25), 1.15, 0.065), white])
	add_boxes(root, boxes)
	var side_x := (px + pw * 0.5 + width * 0.5) * 0.5  # the middle of the part right of the pitch
	var score := _label(root, "", 72, 0.0045, Color(1.6, 1.6, 1.6), Vector3(px, 2.45, 0.07))
	score.outline_size = 12
	var board := _label(root, "", 48, 0.0042, Color(2.0, 1.6, 0.6), Vector3(side_x, 1.55, 0.07))
	board.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label(root, "SPORTSBOOK", 64, 0.004, Color(0.5, 2.4, 0.9), Vector3(side_x, 2.6, 0.07))
	return {"root": root, "score": score, "board": board}


## A dark plot with a dashed gold border and a sign over it.
static func dashed_plot(parent: Node3D, r: Rect2i, text: String) -> Node3D:
	var plot := Node3D.new()
	parent.add_child(plot)
	var center := Vector3(r.position.x + r.size.x * 0.5, 0, r.position.y + r.size.y * 0.5)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(r.size)
	ground.mesh = pm
	ground.material_override = flat_mat(Color(0.12, 0.13, 0.1))
	ground.position = center + Vector3.UP * 0.005
	plot.add_child(ground)
	var dash_mat := flat_mat(Color(1.0, 0.85, 0.45))
	var dashes := []
	for side in 4:
		var horizontal := side < 2
		var length: int = r.size.x if horizontal else r.size.y
		for k in range(0, length, 2):
			var along := k + 0.5
			var size := Vector3(1.0, 0.02, 0.08) if horizontal else Vector3(0.08, 0.02, 1.0)
			var pos := Vector3(r.position.x + along, 0.01, r.position.y if side == 0 else r.end.y) if horizontal \
				else Vector3(r.position.x if side == 2 else r.end.x, 0.01, r.position.y + along)
			dashes.append([size, pos, dash_mat])
	add_boxes(plot, dashes)
	var label := _label(plot, text, 64, 0.01, Color(1.0, 0.85, 0.45), center + Vector3.UP * 1.0)
	label.outline_size = 14
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return plot


## The door from the hall (x >= `x`) into a staff room over rows z0..z1: a gold
## casino door (GameModels "staff_door") and a guard standing in front of it, only
## for show (Main makes his cell solid so guests walk around him).
static func staff_door(parent: Node3D, x: float, z0: int, z1: int) -> void:
	var mid := (z0 + z1) * 0.5
	var door := GameModels.build("staff_door")
	door.position = Vector3(x - 0.15, 0, mid)  # in the middle of the wall
	door.rotation.y = PI * 0.5  # its front towards the hall (+x)
	parent.add_child(door)
	var guard := (load(Catalog.CHAR_DIR + "18_Security.glb") as PackedScene).instantiate() as Node3D
	guard.position = Vector3(x + 0.45, 0, mid)
	guard.rotation.y = PI * 0.5
	parent.add_child(guard)
	CharUtil.play(CharUtil.get_player(guard), "_Security_Idle_1", 0.0, true, true)


## The vault in room `r`: a round vault door in the outer wall, two safes against
## the back wall and a table of cash. Returns the node for the piles (vault_loot()).
static func vault(parent: Node3D, r: Rect2i) -> Node3D:
	var vault_door := GameModels.build("vault_door")
	vault_door.position = Vector3(r.position.x + 0.05, 0, r.position.y + 3.6)
	vault_door.rotation.y = PI * 0.5  # facing into the room (+x)
	parent.add_child(vault_door)
	for x in [1.1, 2.2]:
		spawn_asset(parent, "SafeBox_01", Vector3(r.position.x + x, 0, r.position.y + 0.6))
	var table_at := Vector3(r.position.x + 3.6, 0, r.position.y + 1.2)
	spawn_asset(parent, "Table_01", table_at)
	var top := table_at + Vector3(0, 0.852, 0)
	for item: Array in [["Cash_10", Vector3(-0.22, 0, -0.15), 0.3], ["Cash_10", Vector3(0.2, 0, -0.18), -0.2],
			["Cash_11", Vector3(0.0, 0, 0.2), 0.0], ["Gold_Ingot_02", Vector3(0.25, 0, 0.22), 0.8]]:
		spawn_asset(parent, item[0], top + (item[1] as Vector3), item[2]).scale = Vector3.ONE * 1.6
	var loot := Node3D.new()
	loot.position = Vector3(r.position.x, 0, r.position.y)
	parent.add_child(loot)
	return loot


## Fills `loot` with `piles` piles: stacks of cash, every third a pyramid of gold bars.
static func vault_loot(loot: Node3D, piles: int) -> void:
	for c in loot.get_children():
		c.queue_free()
	for i in mini(piles, VAULT_SPOTS.size()):
		var yaw := 0.25 * (i % 4)
		if i % 3 == 2:
			for row in 3:
				for k in 3 - row:
					var off := Vector3((k - (2 - row) * 0.5) * 0.13, row * 0.03, 0) * LOOT_SCALE
					spawn_asset(loot, "Gold_Ingot_02", VAULT_SPOTS[i] + Basis(Vector3.UP, yaw) * off, yaw).scale = Vector3.ONE * LOOT_SCALE
		else:
			for k in 3:
				spawn_asset(loot, "Cash_10", VAULT_SPOTS[i] + Vector3(0, k * 0.13 * LOOT_SCALE, 0), yaw + k * 0.15).scale = Vector3.ONE * LOOT_SCALE


static func _label(parent: Node3D, text: String, font_size: int, pixel: float, color: Color, pos: Vector3) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = font_size
	l.outline_size = 8
	l.pixel_size = pixel
	l.modulate = color
	l.outline_modulate = Color(0, 0, 0)
	l.position = pos
	parent.add_child(l)
	return l


## The mark of an upgraded game (Upgrades): a glowing frame around its `size` cells
## on the floor and `level` stars floating `height` up, in the level's color.
static func upgrade_mark(level: int, size: Vector2i, height: float) -> Node3D:
	var mark := Node3D.new()
	var c: Color = Upgrades.COLORS[level]
	# Weak glow: a strong one washes all three colors out to the same pale yellow.
	var mat := glow_mat(c, 0.35 + 0.15 * level)
	var w := 0.05 + 0.02 * level
	var hx := size.x * 0.5 - 0.06
	var hz := size.y * 0.5 - 0.06
	add_boxes(mark, [
		[Vector3(hx * 2, 0.03, w), Vector3(0, 0.02, -hz), mat],
		[Vector3(hx * 2, 0.03, w), Vector3(0, 0.02, hz), mat],
		[Vector3(w, 0.03, hz * 2), Vector3(-hx, 0.02, 0), mat],
		[Vector3(w, 0.03, hz * 2), Vector3(hx, 0.02, 0), mat],
	])
	var stars := Sprite3D.new()
	stars.texture = stars_texture(level, c)
	stars.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	stars.shaded = false
	stars.pixel_size = 0.0045
	stars.position.y = height + 0.35
	stars.render_priority = 1
	mark.add_child(stars)
	return mark


## A red carpet from x0 to x1 and z0 to z1.
static func red_carpet(parent: Node3D, x0: float, x1: float, z0: float, z1: float) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(x1 - x0, 0.02, z1 - z0)
	var carpet := MeshInstance3D.new()
	carpet.mesh = mesh
	carpet.material_override = flat_mat(Color("a5122a"))
	carpet.position = Vector3((x0 + x1) * 0.5, 0.012, (z0 + z1) * 0.5)
	parent.add_child(carpet)
	return carpet


## `count` five-pointed stars in a row, with a dark edge so they read on any floor.
static func stars_texture(count: int, color: Color) -> Texture2D:
	var star := "M12 1.8l2.9 6.6 7.2.7-5.4 4.8 1.6 7.1L12 17.3 5.7 21l1.6-7.1L1.9 9.1l7.2-.7z"
	var body := ""
	for i in count:
		body += "<path transform='translate(%d 0)' d='%s'/>" % [i * 24, star]
	var svg := ("<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='24' viewBox='0 0 %d 24' fill='#%s' "
		+ "stroke='#1a1208' stroke-width='1.6' stroke-linejoin='round'>%s</svg>") \
		% [count * 24, count * 24, color.to_html(false), body]
	var img := Image.new()
	img.load_svg_from_string(svg, 3.0)
	return ImageTexture.create_from_image(img)
