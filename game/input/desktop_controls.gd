class_name DesktopControls
extends Node
## Keyboard and mouse, for playing in the editor on a Mac.

const RADIANS_PER_PIXEL := 0.0025

var intent: PlayerIntent

var _moving := false


func _process(_delta: float) -> void:
	# Idle keys must not overwrite a controller's movement.
	var move := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if move != Vector2.ZERO or _moving:
		intent.move = move
	_moving = move != Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reload"):
		intent.request_reload()
	elif event.is_action_pressed("swap"):
		intent.request_swap()
	elif event.is_action_pressed("ui_cancel"):
		_release_mouse()
	elif event is InputEventMouseMotion and _is_captured():
		intent.add_look(event.screen_relative * RADIANS_PER_PIXEL)
	elif event is InputEventMouseButton:
		_handle_button(event)


func _exit_tree() -> void:
	_release_mouse()


func _handle_button(event: InputEventMouseButton) -> void:
	if not _is_captured():
		if event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			intent.fire = event.pressed
		MOUSE_BUTTON_RIGHT:
			intent.aim = event.pressed


func _is_captured() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


func _release_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	intent.clear()
