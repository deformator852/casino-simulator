class_name RivalCasino
extends Node3D
## The rival's casino across the road (see Rival), built the way the player's is: a
## carpet, dark walls that drop when the camera is outside them, neon signs, a row of
## slot machines and two tables with players and dealers, velvet ropes and the sign over
## the door with his name. Scenery only: guests who go to him vanish at his door.
## Bought out, the neon turns gold.

const WALL_HEIGHT := 3.0
const WALL_THICK := 0.3
const WALL := Color(0.2, 0.05, 0.13)
const WALL_BOUGHT := Color(0.13, 0.1, 0.05)
const FLOOR_TINT := Color(1.3, 0.72, 0.92)
const FLOOR_TINT_BOUGHT := Color(1.15, 0.95, 0.55)
const LIGHTS := [Color(1.0, 0.3, 0.7), Color(0.7, 0.3, 1.0), Color(1.0, 0.45, 0.8), Color(0.6, 0.35, 1.0)]
const LIGHTS_BOUGHT := [Color(1.0, 0.8, 0.4), Color(1.0, 0.7, 0.35), Color(1.0, 0.85, 0.55), Color(1.0, 0.75, 0.4)]
const DOOR := 3.0  # m, the gap in the front wall
const SLOTS := ["slot_progressive", "slot_aqua", "slot_deluxe"]
const TABLES := ["roulette", "card_table"]
const PLAYERS := ["36", "75"]
## Every this many slot machines one has a player.
const SLOT_PLAYER_EVERY := 3
const NEON := Color(1.0, 0.32, 0.72)
const NEON_BOUGHT := Color(1.0, 0.75, 0.3)

var _walls: Array[Dictionary] = []  # {node, normal, plane, extras}


## Builds it on `r` (cells; its front, with the door, is the side at r.position.y,
## towards the road) with `title` on the signs.
func build(r: Rect2i, title: String, bought: bool) -> void:
	var x0 := float(r.position.x)
	var x1 := float(r.end.x)
	var z0 := float(r.position.y)
	var z1 := float(r.end.y)
	var cx := (x0 + x1) * 0.5
	_floor(r, FLOOR_TINT_BOUGHT if bought else FLOOR_TINT)
	_build_walls(x0, x1, z0, z1, cx, WALL_BOUGHT if bought else WALL)
	var lights: Array = LIGHTS_BOUGHT if bought else LIGHTS
	var spots := [Vector2(0.2, 0.3), Vector2(0.8, 0.3), Vector2(0.2, 0.75), Vector2(0.8, 0.75)]
	for i in spots.size():
		var omni := OmniLight3D.new()
		omni.position = Vector3(x0 + (x1 - x0) * spots[i].x, 2.6, z0 + (z1 - z0) * spots[i].y)
		omni.light_color = lights[i]
		omni.light_energy = 1.6
		omni.omni_range = 8.0
		add_child(omni)
	_games(x0, x1, z0, z1, cx)
	_entrance(cx, z0, title, bought)


## Drops the walls between the camera and the floor, as in the player's casino.
func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var cp := cam.global_position
	var k := minf(1.0 - exp(-8.0 * delta / maxf(Engine.time_scale, 0.001)), 1.0)
	for w: Dictionary in _walls:
		var outside: bool = cp.dot(w.normal) > float(w.plane) + 0.5
		var node: Node3D = w.node
		node.scale.y = lerpf(node.scale.y, 0.08 if outside else 1.0, k)
		for e: Node3D in w.extras:
			e.visible = node.scale.y > 0.6


func _floor(r: Rect2i, tint: Color) -> void:
	var nx := ceili(r.size.x / 6.0)
	var nz := ceili(r.size.y / 6.0)
	var tile_size := Vector2(float(r.size.x) / nx, float(r.size.y) / nz)
	var tinted: Dictionary = {}  # material -> its tinted copy
	for i in nx:
		for j in nz:
			var tile := Props.spawn_asset(self, "Floor_01", Vector3(r.position.x + tile_size.x * (i + 0.5), 0,
				r.position.y + tile_size.y * (j + 0.5)))
			tile.scale = Vector3(tile_size.x / 6.0, 1, tile_size.y / 6.0)
			for mi: MeshInstance3D in tile.find_children("*", "MeshInstance3D", true, false):
				var m := mi.get_active_material(0)
				if m is StandardMaterial3D:
					if not tinted.has(m):
						var copy := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
						copy.albedo_color *= tint
						tinted[m] = copy
					mi.material_override = tinted[m]


## Four walls around the floor, outside it, the front one with the door in the middle.
func _build_walls(x0: float, x1: float, z0: float, z1: float, cx: float, color: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	var t := WALL_THICK
	var back := _wall(Vector3(cx, 0, z1 + t * 0.5), Vector3(x1 - x0 + t * 2.0, WALL_HEIGHT, t), Vector3.BACK, z1, mat)
	var left := _wall(Vector3(x0 - t * 0.5, 0, (z0 + z1) * 0.5), Vector3(t, WALL_HEIGHT, z1 - z0), Vector3.LEFT, -x0, mat)
	var right := _wall(Vector3(x1 + t * 0.5, 0, (z0 + z1) * 0.5), Vector3(t, WALL_HEIGHT, z1 - z0), Vector3.RIGHT, x1, mat)
	var door0 := cx - DOOR * 0.5
	var door1 := cx + DOOR * 0.5
	_wall(Vector3((x0 - t + door0) * 0.5, 0, z0 - t * 0.5), Vector3(door0 - x0 + t, WALL_HEIGHT, t), Vector3.FORWARD, -z0, mat)
	_wall(Vector3((door1 + x1 + t) * 0.5, 0, z0 - t * 0.5), Vector3(x1 + t - door1, WALL_HEIGHT, t), Vector3.FORWARD, -z0, mat)
	# Neon signs inside, as on the player's walls.
	for i in 2:
		var x := x0 + (x1 - x0) * (i + 0.5) / 2.0
		back.extras.append(Props.spawn_asset(self, "Neon_Sign_01", Vector3(x, 1.7, z1 - 0.05), PI))
	left.extras.append(Props.spawn_asset(self, "Neon_Sign_01", Vector3(x0 + 0.05, 1.7, (z0 + z1) * 0.5), PI * 0.5))
	right.extras.append(Props.spawn_asset(self, "Neon_Sign_01", Vector3(x1 - 0.05, 1.7, (z0 + z1) * 0.5), -PI * 0.5))


## A wall standing on `base`; `plane`: the floor's edge along `normal` (outward).
func _wall(base: Vector3, size: Vector3, normal: Vector3, plane: float, mat: Material) -> Dictionary:
	var pivot := Node3D.new()
	pivot.position = base
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.position.y = size.y * 0.5
	mi.material_override = mat
	pivot.add_child(mi)
	add_child(pivot)
	var w := {"node": pivot, "normal": normal, "plane": plane, "extras": []}
	_walls.append(w)
	return w


## Slot machines along the back wall facing the door, two tables in front with their
## dealers, and some players.
func _games(x0: float, x1: float, z0: float, z1: float, cx: float) -> void:
	var count := floori(x1 - x0 - 2.0)
	for i in count:
		var slot := _item(SLOTS[i % SLOTS.size()], Vector3(x0 + 1.5 + i, 0, z1 - 1.0), PI)
		if i % SLOT_PLAYER_EVERY == 1:
			_player(slot.position + Vector3(0, 0, -0.2), 0.0, i)
	for k in TABLES.size():
		var at := Vector3(cx + (-4.0 if k == 0 else 4.0), 0, z0 + 3.5)
		var table := _item(TABLES[k], at, PI)
		table.set_dealer(1)
		# Seats are at +z in the table's own space, here turned to face the door.
		_player(at + Vector3(0.95, 0, -1.05), 0.0, k)
		_player(at + Vector3(-0.95, 0, -1.05), 0.0, k + 1)


func _item(id: String, at: Vector3, yaw: float) -> Placeable:
	var p := Placeable.new()
	p.build(id)
	p.position = at
	p.rotation.y = yaw
	add_child(p)
	return p


func _player(at: Vector3, yaw: float, n: int) -> void:
	var guest := (load(Catalog.CHAR_DIR + PLAYERS[n % PLAYERS.size()] + ".glb") as PackedScene).instantiate() as Node3D
	guest.position = at
	guest.rotation.y = yaw
	add_child(guest)
	CharUtil.simple_shadow(guest)
	CharUtil.play(CharUtil.get_player(guest), "_Slot_Sitting", 0.0, true, true)


## Velvet ropes, the red carpet and the sign with his name over the door, facing the road.
func _entrance(cx: float, z0: float, title: String, bought: bool) -> void:
	for x: float in [cx - DOOR * 0.5 - 0.3, cx + DOOR * 0.5 + 0.3]:
		for dz: float in [0.6, 1.55]:
			Props.spawn_asset(self, "Fence_07", Vector3(x, 0, z0 - dz))
		Props.spawn_asset(self, "Fence_08", Vector3(x, 0, z0 - 1.08), PI * 0.5)
	Props.red_carpet(self, cx - DOOR * 0.5, cx + DOOR * 0.5, z0 - 2.2, z0 + 1.0)
	var sign := CasinoSign.new()
	sign.position = Vector3(cx, 0, z0 - 0.45)
	sign.rotation.y = PI
	add_child(sign)
	sign.set_title(title, NEON_BOUGHT if bought else NEON)
	sign.set_stars(Rating.MAX_STARS if bought else Rating.MAX_STARS - 1)

