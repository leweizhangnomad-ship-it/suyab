extends RefCounted
## Event edges survive a press and release between two simulation ticks.
const ATTACK := 1
const EVADE := 2
const LOCK := 4
const DEADZONE := .21
var pressed := 0
var look := Vector2.ZERO
var held := {}
var pad := -1
var uses_pad := false
var sensitivity := .0029


func reset() -> void:
	pressed = 0
	held.clear()
	look = Vector2.ZERO


static func code(event: InputEventKey) -> Key:
	return event.physical_keycode if event.physical_keycode else event.keycode


func feed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		look += event.screen_relative*sensitivity
	elif event is InputEventMouseButton and event.pressed:
		uses_pad = false
		match event.button_index:
			MOUSE_BUTTON_LEFT: pressed |= ATTACK
			MOUSE_BUTTON_RIGHT: pressed |= EVADE
			MOUSE_BUTTON_MIDDLE: pressed |= LOCK
	elif event is InputEventKey and not event.echo:
		var key := code(event)
		if not event.pressed:
			held.erase(key)
			return
		uses_pad = false
		if held.has(key):
			return
		held[key] = true
		match key:
			KEY_SPACE, KEY_K: pressed |= EVADE
			KEY_J: pressed |= ATTACK
			KEY_Q, KEY_TAB: pressed |= LOCK
	elif event is InputEventJoypadButton and event.pressed:
		pad = event.device
		uses_pad = true
		match event.button_index:
			JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_X: pressed |= ATTACK
			JOY_BUTTON_A, JOY_BUTTON_B: pressed |= EVADE
			JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_Y: pressed |= LOCK
	elif event is InputEventJoypadMotion and event.axis<=JOY_AXIS_RIGHT_Y and absf(event.axis_value)>.25:
		pad = event.device
		uses_pad = true


static func stick(v: Vector2) -> Vector2:
	if v.length()<=DEADZONE:
		return Vector2.ZERO
	return v.normalized()*minf(1.,(v.length()-DEADZONE)/(1.-DEADZONE))


func collect() -> Array:
	var motion := Vector2(
		int(held.has(KEY_D) or held.has(KEY_RIGHT))-int(held.has(KEY_A) or held.has(KEY_LEFT)),
		int(held.has(KEY_W) or held.has(KEY_UP))-int(held.has(KEY_S) or held.has(KEY_DOWN)))
	if pad>=0:
		if Input.get_connected_joypads().has(pad):
			var walking := stick(Vector2(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X),-Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y)))
			if motion.is_zero_approx():
				motion = walking
			look += stick(Vector2(Input.get_joy_axis(pad,JOY_AXIS_RIGHT_X),Input.get_joy_axis(pad,JOY_AXIS_RIGHT_Y))) * Vector2(.058,.034)
		else:
			pad = -1
			uses_pad = false
	var values := [motion.limit_length(),pressed,look]
	pressed = 0
	look = Vector2.ZERO
	return values
