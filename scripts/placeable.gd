class_name Placeable
extends Node3D
## An item placed on the casino grid: a slot machine, table, decoration, ATM...

var main: Main
var id := ""
var def: Dictionary
var anchor := Vector2i.ZERO
var rot := 0
var cells: Array[Vector2i] = []
## Each seat: {pos, yaw, access, anim, occupant}
var seats: Array[Dictionary] = []
var removable := true
var removed := false
var profit := 0
## Current payout rate of a game. The player can rig it below the catalog value;
## below Main.LEGAL_RTP it is illegal (see the inspector).
var rtp := 0.0
var rounds := 0
## World-space box around all meshes, used for mouse picking.
var bounds := AABB()

var _reels: Array[StandardMaterial3D] = []
var _fish: Node3D
var _fish_y := 0.0
## Moving bits of table games, see "fx" in Catalog.
var _wheel: Node3D
var _ball: Node3D
var _dice: Array[Node3D] = []
var _t := 0.0
## Dealer at a table that needs one: 0 none (the table is closed), 1 novice, 2 pro.
var dealer := 0
var _dealer_node: Node3D
var _own_materials := {}  # MeshInstance3D -> its material, while carried (set_carry_tint())
## Upgrade level of a game (see Upgrades), shown by Props.upgrade_mark.
var level := 0
var _level_mark: Node3D
var _pool_label: Label3D  # a progressive machine's jackpot, see show_pool()
var _npcs: Array[Node3D] = []  # characters standing in the model (a guard at his post)

## Payout rate a cheater gets at card and table games.
const CHEAT_RTP := 1.3
## Payout rate a card counter gets at the card tables: he wins fair and square.
const COUNTER_RTP := 1.08
## Dealer models by level (see set_dealer()).
const DEALER_MODELS := ["", "20_Showgirl", "1_Cashier"]
## Slot pay table: [[chance, mult], ...] returning 99.5%; rescaled to the machine's RTP.
## Mostly small prizes: a VIP's max bet times x25 is rare enough not to sink a day.
const SLOT_PAYS := [[0.34, 2], [0.06, 4], [0.006, 10], [0.0006, 25]]
## Prizes from this multiplier up are "big": rigging cuts them harder than small ones.
const BIG_WIN := 5


static func rotated_size(d: Dictionary, r: int) -> Vector2i:
	var s: Vector2i = d.size
	return s if r % 2 == 0 else Vector2i(s.y, s.x)


## Returns {center: Vector3, cells: Array[Vector2i], access: Array[Vector2i]}
## for item `d` whose rotated footprint has its min corner at `a`.
static func footprint(d: Dictionary, a: Vector2i, r: int) -> Dictionary:
	var rs := rotated_size(d, r)
	var center := Vector3(a.x + rs.x * 0.5, 0, a.y + rs.y * 0.5)
	var b := Basis(Vector3.UP, r * PI * 0.5)
	var s: Vector2i = d.size
	var to_world := func(lc: Vector2i) -> Vector2i:
		var w: Vector3 = center + b * Vector3(lc.x + 0.5 - s.x * 0.5, 0, lc.y + 0.5 - s.y * 0.5)
		return Vector2i(floori(w.x), floori(w.z))
	var fp_cells: Array[Vector2i] = []
	for x in s.x:
		for y in s.y:
			fp_cells.append(to_world.call(Vector2i(x, y)))
	var access: Array[Vector2i] = []
	for seat in d.get("seats", []):
		access.append(to_world.call(seat.access))
	return {"center": center, "cells": fp_cells, "access": access}


func build(item_id: String, ghost := false) -> void:
	id = item_id
	def = Catalog.ITEMS[id]
	if def.has("game") and def.game.has("rtp"):
		rtp = def.game.rtp
	var moving: Array[Node] = []
	for part: Dictionary in def.parts:
		var node: Node3D
		if part.has("g"):
			node = GameModels.build(part.g)
		elif part.has("pp"):
			node = (load(Catalog.PP_DIR + part.pp + ".glb") as PackedScene).instantiate() as Node3D
		else:
			var path: String = (Catalog.CHAR_DIR + part.npc) if part.has("npc") else (Catalog.ASSET_DIR + part.m)
			node = (load(path + ".glb") as PackedScene).instantiate() as Node3D
		node.rotation.y = part.get("yaw", 0.0)
		if part.has("fit"):
			_fit(node, part.fit, part.get("pos", Vector3.ZERO))
		else:
			node.position = part.get("pos", Vector3.ZERO)
			node.scale = part.get("scale", Vector3.ONE)
		add_child(node)
		if part.has("anim"):
			CharUtil.play(CharUtil.get_player(node), part.anim, 0.0, true, true)
		if part.has("npc"):
			_npcs.append(node)
		if part.has("npc") or part.has("anim"):
			moving.append(node)
		if ghost:
			continue
		if part.get("reels", false):
			for mi: MeshInstance3D in node.find_children("Slot_0*", "MeshInstance3D", true, false):
				var mat := mi.get_active_material(0)
				if mat is StandardMaterial3D:
					var reel := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					reel.uv1_offset.y = randi_range(0, 11) / 12.0
					mi.set_surface_override_material(0, reel)
					_reels.append(reel)
		var fish := node.find_child("Slot_Machine_Aquarium_Fish_01", true, false)
		if fish:
			_fish = fish
			_fish_y = _fish.position.y
		if part.has("g"):
			_wheel = node.find_child("Wheel", false, false) as Node3D
			_ball = node.find_child("Ball", false, false) as Node3D
			for d in node.find_children("Dice_*", "Node3D", false, false):
				_dice.append(d as Node3D)
	if not ghost:
		# What moves stays apart; the rest needs drawing only once.
		for n: Node in [_wheel, _ball, _fish]:
			if n:
				moving.append(n)
		moving.append_array(_dice)
		ItemMeshes.merge(self, id, moving)
		for n: Node3D in [_wheel, _ball]:
			if n:
				ItemMeshes.merge(n, id + "|" + n.name, [])


## Scales a model to `height` and stands it on `pos`, centered. For downloaded
## models whose units and origin are arbitrary.
func _fit(node: Node3D, height: float, pos: Vector3) -> void:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var n: Node = mi
		while n != node:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		var b := t * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var k := height / maxf(box.size.y, 0.0001)
	node.scale = Vector3.ONE * k
	var c := box.get_center()
	node.position = pos - node.basis * Vector3(c.x, box.position.y, c.z)


## Hires (or with 0 dismisses) the table's dealer; a pro wears a suit.
## Items that need no dealer always keep 0.
func set_dealer(level: int) -> void:
	dealer = level if def.has("dealer") else 0
	if _dealer_node:
		_dealer_node.queue_free()
		_dealer_node = null
	if dealer == 0:
		return
	_dealer_node = (load(Catalog.CHAR_DIR + DEALER_MODELS[level] + ".glb") as PackedScene).instantiate() as Node3D
	CharUtil.simple_shadow(_dealer_node)
	_dealer_node.position = def.dealer.pos
	_dealer_node.rotation.y = def.dealer.get("yaw", 0.0)
	add_child(_dealer_node)
	CharUtil.play(CharUtil.get_player(_dealer_node), "_TalkGestureActive", 0.0, true, true)


## Sets the upgrade level and its mark (a frame on the floor, stars above).
func set_level(l: int) -> void:
	level = l if Upgrades.upgradable(def) else 0
	if _level_mark:
		_level_mark.free()
		_level_mark = null
	if level > 0:
		_level_mark = Props.upgrade_mark(level, def.size, _top())
		# The frame lies square to the footprint, which turns with the object.
		add_child(_level_mark)


## Height of the model's top above the floor, in the object's own space.
func _top() -> float:
	var top := 1.0
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if _level_mark and _level_mark.is_ancestor_of(mi):
			continue
		var t := Transform3D.IDENTITY
		var n: Node = mi
		while n != self:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		top = maxf(top, (t * mi.get_aabb()).end.y)
	return top


## The sum of a progressive jackpot over the machine.
func show_pool(text: String) -> void:
	if _pool_label == null:
		_pool_label = Label3D.new()
		_pool_label.font = UiSkin.show_font()
		_pool_label.font_size = 56
		_pool_label.outline_size = 12
		_pool_label.pixel_size = 0.006
		_pool_label.modulate = Color(1.0, 0.8, 0.35)
		_pool_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_pool_label.no_depth_test = true
		_pool_label.position = Vector3(0, 2.75, -0.7)
		add_child(_pool_label)
	_pool_label.text = text


## A stage: the performer and the lights are there only during a show.
func set_show(on: bool) -> void:
	for n in _npcs:
		n.visible = on
	var lights := find_child("ShowLights", true, false) as Node3D
	if lights:
		lights.visible = on


## A guard leaves his post (and comes back) to walk a guest out.
func set_npc_visible(on: bool) -> void:
	for n in _npcs:
		n.visible = on
	if on:
		remove_meta("guard_out")
	else:
		set_meta("guard_out", true)


## Rounds at this game take this much of their usual time (a pro dealer is quicker).
func round_time_factor() -> float:
	return Main.DEALER_PRO_TIME if dealer == 2 else 1.0


## How far the game is rigged below its catalog payout rate (0 if not).
func rigging() -> float:
	return maxf(0.0, float(def.game.rtp) - rtp) if def.has("game") and def.game.has("rtp") else 0.0


func set_placement(a: Vector2i, r: int) -> void:
	anchor = a
	rot = r
	var fp := footprint(def, a, r)
	position = fp.center
	rotation = Vector3(0, r * PI * 0.5, 0)
	cells = fp.cells
	seats.clear()
	var seat_defs: Array = def.get("seats", [])
	for i in seat_defs.size():
		var sd: Dictionary = seat_defs[i]
		seats.append({
			"pos": transform * (sd.pos as Vector3),
			"yaw": sd.yaw + r * PI * 0.5,
			"access": fp.access[i],
			"anim": sd.anim,
			"occupant": null,
		})


func update_bounds() -> void:
	var first := true
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var b := mi.global_transform * mi.get_aabb()
		bounds = b if first else bounds.merge(b)
		first = false


## A real object being carried: `mat` over everything until end_carry_tint(). Models
## with materials of their own (reels, screens) get them back then.
func set_carry_tint(mat: Material) -> void:
	if _own_materials.is_empty():
		for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
			_own_materials[mi] = mi.material_override
	for mi: MeshInstance3D in _own_materials:
		mi.material_override = mat


func end_carry_tint() -> void:
	for mi: MeshInstance3D in _own_materials:
		mi.material_override = _own_materials[mi]
	_own_materials.clear()


func set_tint(mat: Material) -> void:
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mi.material_override = mat


func occupied_seats() -> int:
	var n := 0
	for s in seats:
		if s.occupant != null:
			n += 1
	return n


## Plays one round with `bet` and returns the payout.
func play_round(bet: int, visitor: Node) -> int:
	var g: Dictionary = def.game
	var payout := 0
	# A cheater beats card and table games; slots can't be cheated.
	var rate := rtp
	if visitor is Visitor and (visitor as Visitor).kind == "cheater" and g.type != "slot":
		rate = CHEAT_RTP
	elif visitor is Visitor and (visitor as Visitor).kind == "counter" and g.type == "cards":
		rate = COUNTER_RTP
	match g.type:
		"slot":
			payout = bet * _roll_pays(SLOT_PAYS, rate)
			if g.get("progressive", false):
				payout += main.progressive_round(self, bet)
			_spin_reels()
		"cards":
			if randf() < rate * 0.5:
				payout = bet * 2
		"table":
			payout = bet * _roll_pays(g.pays, rate)
			_play_fx(g.get("fx", ""))
	rounds += 1
	profit += bet - payout
	main.on_round(self, bet, payout, visitor)
	return payout


func kick_all() -> void:
	for s in seats:
		var v: Node = s.occupant
		s.occupant = null
		if v != null and is_instance_valid(v):
			v.on_target_removed()


## Picks a multiplier from [[chance, mult], ...], rescaled to return `rate`.
## A machine rigged below its normal RTP loses its big prizes first: their
## chances drop by the rigging ratio once more, small prizes make up the rest.
func _roll_pays(pays: Array, rate: float) -> int:
	var ev := 0.0
	var big_ev := 0.0
	for p: Array in pays:
		ev += float(p[0]) * float(p[1])
		if int(p[1]) >= BIG_WIN:
			big_ev += float(p[0]) * float(p[1])
	var big_k := rate / ev * minf(1.0, rate / float(def.game.rtp))
	var small_k := (rate - big_ev * big_k) / (ev - big_ev)
	var r := randf()
	for p: Array in pays:
		r -= float(p[0]) * (big_k if int(p[1]) >= BIG_WIN else small_k)
		if r < 0.0:
			return int(p[1])
	return 0


func _play_fx(fx: String) -> void:
	match fx:
		"roulette":
			if _wheel and _ball:
				var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				tw.tween_property(_wheel, "rotation:y", _wheel.rotation.y + TAU * randf_range(2.0, 3.0), 2.0)
				tw.tween_property(_ball, "rotation:y", _ball.rotation.y - TAU * randf_range(4.0, 5.0), 2.0)
		"wheel_z":
			if _wheel:
				create_tween().tween_property(_wheel, "rotation:z", _wheel.rotation.z - TAU * randf_range(2.0, 3.0), 2.4) \
					.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		"dice":
			for d in _dice:
				var start := d.position
				var tw := create_tween()
				tw.set_parallel()
				tw.tween_property(d, "position:y", start.y + 0.35, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
				tw.tween_property(d, "rotation", Vector3(PI * 0.5 * randi_range(2, 5), randf() * TAU, PI * 0.5 * randi_range(2, 5)), 0.8)
				tw.chain().tween_property(d, "position:y", start.y, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _spin_reels() -> void:
	for i in _reels.size():
		var reel := _reels[i]
		var target := reel.uv1_offset.y + 2.0 + randi_range(0, 11) / 12.0
		var tw := create_tween()
		tw.tween_property(reel, "uv1_offset:y", target, 0.8 + 0.2 * i) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void: reel.uv1_offset.y = fposmod(reel.uv1_offset.y, 1.0))


func _process(delta: float) -> void:
	if _fish:
		_t += delta
		_fish.position.y = _fish_y + sin(_t * 1.7) * 0.025
