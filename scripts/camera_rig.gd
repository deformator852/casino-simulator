class_name CameraRig
extends Node3D
## Tycoon-style orbit camera. Uses real time so it keeps working while the game is paused.
## WASD/arrows or screen edges pan, dragging the floor with any mouse button pans,
## Q/E rotate, wheel zooms.
## The focus point is kept inside the room so the view never drifts off it.

const PITCH := deg_to_rad(55.0)
const MIN_DIST := 6.0
const MAX_DIST := 30.0
const EDGE_PX := 10.0
const DRAG_THRESHOLD_PX := 5.0
const HIGH_DIST := 18.0

var camera: Camera3D
## The room floor (x, z) the camera must stay over.
var bounds := Rect2(0, 0, 24, 18)
var input_enabled := true
## Set while the player drags an object with the mouse: the floor must not pan then.
var drag_blocked := false
## Set while an object is being placed: the wheel rotates it instead of zooming.
var zoom_blocked := false

## Over the road the camera stays above the roofs across it: looking further than this
## z, it comes no closer than HIGH_DIST.
var high_from_z := INF

var _yaw := 0.0
var _yaw_goal := 0.0
var _dist := 20.0
var _dist_goal := 20.0
var _pos_goal := Vector3.ZERO
var _last_us := 0
var _drag_button := MOUSE_BUTTON_NONE
var _drag_px := 0.0
var _was_drag := false


func setup(center: Vector3, area: Rect2, distance := 20.0) -> void:
	bounds = area
	_dist = distance
	_dist_goal = distance
	_pos_goal = center
	_clamp_goal()
	position = _pos_goal


## Updates the area the camera may look at, e.g. after the casino grew.
func set_bounds(area: Rect2) -> void:
	bounds = area
	_clamp_goal()


## Glides over to look at `point`.
func focus_on(point: Vector3) -> void:
	_pos_goal = Vector3(point.x, _pos_goal.y, point.z)
	_clamp_goal()


## True if the last mouse button press turned into a camera drag
## (so its release should not count as a click).
func was_dragging() -> bool:
	return _was_drag


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 50.0
	add_child(camera)
	camera.current = true
	_last_us = Time.get_ticks_usec()
	_apply()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var dt := minf((now - _last_us) / 1_000_000.0, 0.1)
	_last_us = now

	if input_enabled:
		var input := _key_input() + _edge_input()
		var move := Basis(Vector3.UP, _yaw) * Vector3(input.x, 0, input.y).limit_length(1.0)
		_pos_goal += move * dt * (6.0 + _dist * 0.5)
		if Input.is_physical_key_pressed(KEY_Q):
			_yaw_goal -= 1.8 * dt
		if Input.is_physical_key_pressed(KEY_E):
			_yaw_goal += 1.8 * dt
	_clamp_goal()
	if _pos_goal.z > high_from_z:
		_dist_goal = maxf(_dist_goal, HIGH_DIST)

	var k := 1.0 - exp(-10.0 * dt)
	_yaw = lerpf(_yaw, _yaw_goal, k)
	_dist = lerpf(_dist, _dist_goal, k)
	position = position.lerp(_pos_goal, k)
	_apply()


func _key_input() -> Vector2:
	var input := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		input.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		input.y += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		input.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		input.x += 1
	return input


func _edge_input() -> Vector2:
	if (_drag_button != MOUSE_BUTTON_NONE and not drag_blocked) or not DisplayServer.window_is_focused():
		return Vector2.ZERO
	var vp := get_viewport()
	var size := vp.get_visible_rect().size
	var mp := vp.get_mouse_position()
	if mp.x < 0 or mp.y < 0 or mp.x > size.x or mp.y > size.y:
		return Vector2.ZERO
	var input := Vector2.ZERO
	if mp.x <= EDGE_PX:
		input.x -= 1
	elif mp.x >= size.x - EDGE_PX:
		input.x += 1
	if mp.y <= EDGE_PX:
		input.y -= 1
	elif mp.y >= size.y - EDGE_PX:
		input.y += 1
	return input


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if zoom_blocked and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			pass
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_dist_goal = maxf(MIN_DIST, _dist_goal * 0.88)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_dist_goal = minf(MAX_DIST, _dist_goal * 1.12)
		elif mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if mb.pressed:
				_drag_button = mb.button_index
				_drag_px = 0.0
				_was_drag = false
			elif mb.button_index == _drag_button:
				_drag_button = MOUSE_BUTTON_NONE
				_was_drag = _drag_px > DRAG_THRESHOLD_PX
	elif event is InputEventMouseMotion and _drag_button != MOUSE_BUTTON_NONE and not drag_blocked:
		var rel := (event as InputEventMouseMotion).relative
		_drag_px += rel.length()
		if _drag_px > DRAG_THRESHOLD_PX:
			# Grab-the-floor feel: the room follows the cursor.
			_pos_goal -= Basis(Vector3.UP, _yaw) * Vector3(rel.x, 0, rel.y) * _dist * 0.0018
			_clamp_goal()


## Keeps the focus point (the floor spot at the screen center) inside the room.
func _clamp_goal() -> void:
	_pos_goal.x = clampf(_pos_goal.x, bounds.position.x, bounds.end.x)
	_pos_goal.z = clampf(_pos_goal.z, bounds.position.y, bounds.end.y)


func _apply() -> void:
	camera.position = Basis(Vector3.UP, _yaw) * Vector3(0, sin(PITCH) * _dist, cos(PITCH) * _dist)
	camera.look_at(global_position, Vector3.UP)
