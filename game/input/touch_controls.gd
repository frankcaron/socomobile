class_name TouchControls
extends Control
## Floating stick on the left; drag to look on the right; fire, aim, reload and swap buttons.
## The fire button also steers the camera, so one thumb can track and shoot.

const GROUP := &"touch_controls"
const RADIANS_PER_POINT := 0.005
const STICK_RADIUS := 90.0
const FIRE_RADIUS := 68.0
const SMALL_RADIUS := 44.0
## Button centres, measured from the bottom-right corner.
const FIRE_OFFSET := Vector2(-150, -170)
const AIM_OFFSET := Vector2(-300, -110)
const RELOAD_OFFSET := Vector2(-110, -330)
const SWAP_OFFSET := Vector2(-240, -290)

const NO_FINGER := -1

var intent: PlayerIntent

var _stick_finger := NO_FINGER
var _look_finger := NO_FINGER
var _fire_finger := NO_FINGER
var _stick_origin := Vector2.ZERO
var _stick_position := Vector2.ZERO


func _ready() -> void:
	add_to_group(GROUP)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	# Game can clear the intent at any time, so redraw instead of tracking every change.
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		# Hidden while a controller is in use; the first touch brings the buttons back.
		show()
		if event.pressed:
			_press(event.index, event.position)
		else:
			_release(event.index)
	elif event is InputEventScreenDrag:
		_drag(event)


func _press(finger: int, at: Vector2) -> void:
	if at.distance_to(size + FIRE_OFFSET) <= FIRE_RADIUS and _fire_finger == NO_FINGER:
		_fire_finger = finger
		intent.fire = true
	elif at.distance_to(size + AIM_OFFSET) <= SMALL_RADIUS:
		intent.aim = not intent.aim
	elif at.distance_to(size + RELOAD_OFFSET) <= SMALL_RADIUS:
		intent.request_reload()
	elif at.distance_to(size + SWAP_OFFSET) <= SMALL_RADIUS:
		intent.request_swap()
	elif at.x < size.x * 0.45 and _stick_finger == NO_FINGER:
		_stick_finger = finger
		_stick_origin = at
		_stick_position = at
	elif _look_finger == NO_FINGER:
		_look_finger = finger


func _release(finger: int) -> void:
	if finger == _fire_finger:
		_fire_finger = NO_FINGER
		intent.fire = false
	elif finger == _stick_finger:
		_stick_finger = NO_FINGER
		intent.move = Vector2.ZERO
	elif finger == _look_finger:
		_look_finger = NO_FINGER


func _drag(event: InputEventScreenDrag) -> void:
	if event.index == _stick_finger:
		_stick_position = event.position
		intent.move = ((event.position - _stick_origin) / STICK_RADIUS).limit_length()
	elif event.index == _look_finger or event.index == _fire_finger:
		intent.add_look(event.relative * RADIANS_PER_POINT)


func _draw() -> void:
	_draw_button(FIRE_OFFSET, FIRE_RADIUS, "FIRE", intent.fire)
	_draw_button(AIM_OFFSET, SMALL_RADIUS, "AIM", intent.aim)
	_draw_button(RELOAD_OFFSET, SMALL_RADIUS, "RLD", false)
	_draw_button(SWAP_OFFSET, SMALL_RADIUS, "SWAP", false)
	if _stick_finger != NO_FINGER:
		draw_circle(_stick_origin, STICK_RADIUS, Color(1, 1, 1, 0.12))
		var knob := (_stick_position - _stick_origin).limit_length(STICK_RADIUS)
		draw_circle(_stick_origin + knob, 34.0, Color(1, 1, 1, 0.4))


func _draw_button(offset: Vector2, radius: float, label: String, active: bool) -> void:
	var center := size + offset
	draw_circle(center, radius, Color(0.85, 0.64, 0.25, 0.55) if active else Color(0, 0, 0, 0.35))
	draw_arc(center, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.5), 2.0, true)
	var font := get_theme_default_font()
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	draw_string(font, center + Vector2(-width / 2.0, 7.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
