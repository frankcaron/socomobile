class_name GamepadControls
extends Node
## Any standard controller, on Mac or iPhone. Works alongside touch or keyboard and mouse.
## Writes to the intent only when something changes, so an idle controller never blocks the others.

## A button or stick was used.
signal used
signal disconnected
## B while a menu is open.
signal back_pressed
## The menu button: ☰ on a Backbone.
signal menu_pressed

const STICK_DEADZONE := 0.14
## Radians per second at full tilt.
const TURN_SPEED := 3.6
const PITCH_SPEED := 2.2
## Above 1, small tilts turn more gently, for finer aim.
const LOOK_CURVE := 2.0
## Two thresholds stop a half-pulled trigger from flickering.
const TRIGGER_PRESS := 0.35
const TRIGGER_RELEASE := 0.2

var intent: PlayerIntent
## While a menu is open the controller drives the menu, not the soldier.
var menu_open := false:
	set(value):
		menu_open = value
		if menu_open:
			_stop_moving()

var _axes := {}
var _firing := false
var _aiming := false
var _moving := false


func _ready() -> void:
	Input.joy_connection_changed.connect(_on_connection_changed)


func _process(delta: float) -> void:
	if menu_open:
		return
	var move := _stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	if move != Vector2.ZERO:
		_moving = true
		intent.move = move
	else:
		_stop_moving()
	var look := _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	if look != Vector2.ZERO:
		look *= pow(look.length(), LOOK_CURVE - 1.0)
		intent.add_look(look * Vector2(TURN_SPEED, PITCH_SPEED) * delta)


## Reads events before the UI does, so a release is never missed.
func _input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion:
		_read_axis(event)
	elif event is InputEventJoypadButton and event.pressed:
		used.emit()
		_press(event.button_index)


func _read_axis(event: InputEventJoypadMotion) -> void:
	_axes[event.axis] = event.axis_value
	# Resting sticks report tiny values; those must not count as use.
	if absf(event.axis_value) > TRIGGER_PRESS:
		used.emit()
	match event.axis:
		JOY_AXIS_TRIGGER_RIGHT:
			var pulled := _is_pulled(event.axis_value, _firing)
			if pulled != _firing:
				_firing = pulled
				intent.fire = pulled and not menu_open
		JOY_AXIS_TRIGGER_LEFT:
			var pulled := _is_pulled(event.axis_value, _aiming)
			if pulled != _aiming:
				_aiming = pulled
				intent.aim = pulled and not menu_open


func _press(button: JoyButton) -> void:
	match button:
		JOY_BUTTON_START:
			menu_pressed.emit()
		JOY_BUTTON_B when menu_open:
			back_pressed.emit()
		JOY_BUTTON_X when not menu_open:
			intent.request_reload()
		JOY_BUTTON_Y when not menu_open:
			intent.request_swap()


func _is_pulled(value: float, was_pulled: bool) -> bool:
	return value > (TRIGGER_RELEASE if was_pulled else TRIGGER_PRESS)


## Round deadzone, rescaled so movement starts from zero at its edge.
func _stick(x_axis: JoyAxis, y_axis: JoyAxis) -> Vector2:
	var raw := Vector2(_axes.get(x_axis, 0.0), _axes.get(y_axis, 0.0))
	var tilt := raw.length()
	if tilt <= STICK_DEADZONE:
		return Vector2.ZERO
	return raw / tilt * minf(inverse_lerp(STICK_DEADZONE, 1.0, tilt), 1.0)


func _stop_moving() -> void:
	if _moving:
		_moving = false
		intent.move = Vector2.ZERO


func _on_connection_changed(_device: int, connected: bool) -> void:
	if connected:
		return
	_axes.clear()
	_firing = false
	_aiming = false
	_moving = false
	intent.clear()
	disconnected.emit()
