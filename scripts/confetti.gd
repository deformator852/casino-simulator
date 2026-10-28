class_name Confetti
extends MultiMeshInstance3D
## One-shot burst of colored paper bits. Runs on real time, so it also plays
## while the game is paused (between weeks or in the menu).

const COLORS := [Color(1.0, 0.8, 0.3), Color(0.95, 0.25, 0.3), Color(0.75, 0.35, 1.0),
	Color(0.3, 0.85, 1.0), Color(0.4, 1.0, 0.55), Color(1, 1, 1)]
const LIFETIME := 3.2
const GRAVITY := 5.0
const DRAG := 1.6

var _pos: PackedVector3Array = []
var _vel: PackedVector3Array = []
var _spin: PackedVector3Array = []
var _rot: PackedVector3Array = []
var _last_us := 0
var _age := 0.0


## Bursts `count` bits from `origin` over an area of `spread` meters.
static func burst(parent: Node, origin: Vector3, spread: Vector2, count := 160) -> Confetti:
	var c := Confetti.new()
	parent.add_child(c)
	c.global_position = origin
	c._start(spread, count)
	return c


func _start(spread: Vector2, count: int) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.14)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled = true
	mat.emission = Color(0.25, 0.22, 0.2)
	quad.material = mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = count
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in count:
		var p := Vector3(randf_range(-0.5, 0.5) * spread.x, randf_range(0, 0.6), randf_range(-0.5, 0.5) * spread.y)
		_pos.append(p)
		_vel.append(Vector3(p.x * 0.6 + randf_range(-1.5, 1.5), randf_range(4.0, 8.0), p.z * 0.6 + randf_range(-1.5, 1.5)))
		_spin.append(Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)))
		_rot.append(Vector3(randf() * TAU, randf() * TAU, randf() * TAU))
		multimesh.set_instance_color(i, COLORS[i % COLORS.size()])
	_last_us = Time.get_ticks_usec()
	_update(0.0)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var dt := minf((now - _last_us) / 1e6, 0.05)
	_last_us = now
	_age += dt
	if _age >= LIFETIME:
		queue_free()
		return
	_update(dt)


func _update(dt: float) -> void:
	# Bits shrink away during the last half second.
	var s := clampf((LIFETIME - _age) / 0.5, 0.0, 1.0)
	for i in _pos.size():
		var v := _vel[i]
		v.y -= GRAVITY * dt
		v -= v * minf(DRAG * dt, 1.0)
		# Flutter sideways while falling.
		v.x += sin(_age * 7.0 + i) * 2.0 * dt
		_vel[i] = v
		_pos[i] += v * dt
		if _pos[i].y < 0.02 - position.y:
			_pos[i].y = 0.02 - position.y
			_vel[i] = Vector3.ZERO
		_rot[i] += _spin[i] * dt * (1.0 if _vel[i] != Vector3.ZERO else 0.0)
		var basis := Basis.from_euler(_rot[i]).scaled(Vector3.ONE * s)
		multimesh.set_instance_transform(i, Transform3D(basis, _pos[i]))
