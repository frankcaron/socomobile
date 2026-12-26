extends SceneTree
## Sends finger events to the running game. Run with `-- --touch`.
## Uses push_input because headless mode does not dispatch Input.parse_input_event.

var _frame := 0
var _failures := 0
var _yaw_before := 0.0


func _initialize() -> void:
	Bank.path = "user://test_bank_touch.cfg"
	var loadout := Loadout.new()
	loadout.add(&"mp5")
	Bank.save(0, loadout)
	change_scene_to_file("res://game/game.tscn")


func _process(_delta: float) -> bool:
	var game := current_scene as Game
	if game == null:
		return false
	_frame += 1
	var player := game.player
	var corner := root.get_visible_rect().size
	var fire_button := corner + TouchControls.FIRE_OFFSET
	match _frame:
		30:
			_touch(0, Vector2(200, 500), true)
			_drag(0, Vector2(200, 400), Vector2(0, -100))
			_check(player.intent.move.is_equal_approx(Vector2.UP), "stick pushes forward")
			_check(not player.intent.fire, "stick does not fire")
			_yaw_before = player.rotation.y
			_touch(1, fire_button, true)
			_drag(1, fire_button + Vector2(60, 0), Vector2(60, 0))
			_check(player.intent.fire, "fire button fires while moving")
		50:
			_check(player.rotation.y < _yaw_before, "dragging fire turns the camera")
			_check(player.weapon.magazine < player.weapon.stats.magazine_size, "rounds were fired")
			_touch(1, fire_button, false)
			_touch(0, Vector2(200, 400), false)
			_check(player.intent.move == Vector2.ZERO and not player.intent.fire, "release stops")
			_touch(2, corner + TouchControls.AIM_OFFSET, true)
			_check(player.intent.aim, "aim toggles on")
			_touch(3, corner + TouchControls.RELOAD_OFFSET, true)
		55:
			_check(player.weapon.is_reloading(), "reload button reloads")
			_touch(4, corner + TouchControls.SWAP_OFFSET, true)
		60:
			_check(player.weapon.stats.id == WeaponCatalog.SIDEARM, "swap button draws the sidearm")
			print("touch: %d failed checks" % _failures)
			quit(1 if _failures > 0 else 0)
	return false


func _check(passed: bool, what: String) -> void:
	if not passed:
		_failures += 1
		printerr("FAIL ", what)


func _touch(finger: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = pressed
	root.push_input(event, true)


func _drag(finger: int, at: Vector2, relative: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = at
	event.relative = relative
	root.push_input(event, true)
