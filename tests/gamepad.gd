extends SceneTree
## Plays with controller events: combat, then the armory by D-pad. Run with `-- --touch` so the
## touch overlay exists too.

var _failures := 0
var _game: Game


func _initialize() -> void:
	Bank.path = "user://test_bank_gamepad.cfg"
	var loadout := Loadout.new()
	loadout.add(&"mp5")
	Bank.save(0, loadout)
	change_scene_to_file("res://game/game.tscn")
	_run()


func _run() -> void:
	await _frames(30)
	_game = current_scene as Game
	_game.waves.set_physics_process(false)
	await _test_combat()
	await _test_armory()
	await _test_disconnect()
	print("gamepad: %d failed checks" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_combat() -> void:
	var player := _game.player
	var intent := player.intent
	var touch: TouchControls = get_first_node_in_group(TouchControls.GROUP)

	_axis(JOY_AXIS_LEFT_X, 0.08)
	await _frames(2)
	_check(intent.move == Vector2.ZERO and touch.visible, "stick drift is ignored")
	_axis(JOY_AXIS_LEFT_X, 0.0)

	var start := player.global_position
	_axis(JOY_AXIS_LEFT_Y, -1.0)
	await _frames(20)
	_check(player.global_position.z < start.z - 0.5, "left stick walks forward")
	_check(not touch.visible, "touch buttons hide")
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	await _frames(2)
	_check(intent.move == Vector2.ZERO, "releasing the stick stops")

	var yaw := player.rotation.y
	_axis(JOY_AXIS_RIGHT_X, 1.0)
	await _frames(30)
	var full_turn := yaw - player.rotation.y
	_check(absf(full_turn - GamepadControls.TURN_SPEED * 0.5) < 0.2, "full tilt turns at full speed")
	yaw = player.rotation.y
	_axis(JOY_AXIS_RIGHT_X, 0.5)
	await _frames(30)
	_check(yaw - player.rotation.y < full_turn * 0.35, "half tilt aims finely")
	_axis(JOY_AXIS_RIGHT_X, 0.0)

	var rounds := player.weapon.magazine
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _frames(20)
	_check(intent.aim and player.weapon.magazine < rounds, "triggers aim and fire")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_check(not intent.fire and not intent.aim, "releasing the triggers stops")

	await _tap(JOY_BUTTON_X)
	_check(player.weapon.is_reloading(), "X reloads")
	await _tap(JOY_BUTTON_Y)
	_check(player.weapon.stats.id == WeaponCatalog.SIDEARM, "Y swaps guns")


func _test_armory() -> void:
	var armory := _game.hud.armory
	var player := _game.player
	await _tap(JOY_BUTTON_START)
	_check(not armory.visible, "no armory before it is offered")

	_game.wallet.earn(5000)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	armory.open("TEST", true)
	await _frames(2)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	var focused := root.gui_get_focus_owner() as Button
	_check(focused != null, "opening the armory highlights a gun")

	# MP5 is left column, row two; the FAMAS is to its right.
	await _tap(JOY_BUTTON_DPAD_RIGHT)
	await _tap(JOY_BUTTON_A)
	_check(not _game.loadout.owns(&"famas"), "A on a gun does not buy it yet")
	await _tap(JOY_BUTTON_A)
	_check(_game.loadout.primary == &"famas", "A on the buy button buys the FAMAS")

	await _tap(JOY_BUTTON_DPAD_LEFT)
	await _tap(JOY_BUTTON_A)
	await _tap(JOY_BUTTON_A)
	_check(_game.loadout.level(&"famas", Upgrades.Track.BARREL) == 1, "then A twice fits a barrel")

	_check(await _reaches("Start next wave"), "D-pad reaches Start next wave")
	_check(await _reaches("Extract"), "D-pad reaches Extract")
	_check(await _reaches("Medkit"), "D-pad reaches the medkit")

	await _tap(JOY_BUTTON_B)
	_check(not armory.visible, "B closes the armory")
	var position := player.global_position
	_axis(JOY_AXIS_LEFT_X, 1.0)
	await _frames(15)
	_check(player.global_position.distance_to(position) > 0.3, "can walk with the armory closed")
	await _tap(JOY_BUTTON_START)
	_check(armory.visible, "menu button reopens the armory")
	_check(player.intent.move == Vector2.ZERO, "opening the armory stops the soldier")
	_axis(JOY_AXIS_LEFT_X, 0.0)

	_game.waves_cleared = 1
	_game.extract()
	await _frames(2)
	focused = root.gui_get_focus_owner() as Button
	_check(focused != null and focused.text == "New run", "end screen highlights New run")
	await _tap(JOY_BUTTON_START)
	_check(not armory.visible, "no armory after the run")


func _test_disconnect() -> void:
	var touch: TouchControls = get_first_node_in_group(TouchControls.GROUP)
	_game.player.intent.fire = true
	var finger := InputEventScreenTouch.new()
	finger.position = Vector2(200, 500)
	finger.pressed = true
	root.push_input(finger)
	_check(touch.visible, "touching the screen brings the buttons back")
	await _tap(JOY_BUTTON_X)
	_check(not touch.visible, "using the controller hides them again")
	Input.joy_connection_changed.emit(0, false)
	_check(touch.visible, "touch buttons return on disconnect")
	_check(not _game.player.intent.fire, "disconnect lets go of the trigger")


## Presses down, then sweeps the bottom row both ways, looking for a button by its text.
func _reaches(text: String) -> bool:
	for direction: JoyButton in [
		JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_DOWN,
		JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_RIGHT,
		JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_LEFT,
	]:
		await _tap(direction)
		var focused := root.gui_get_focus_owner() as Button
		if focused and focused.text.begins_with(text):
			return true
	return false


func _tap(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		root.push_input(event)
		await _frames(2)


func _axis(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	root.push_input(event)


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _check(passed: bool, what: String) -> void:
	if not passed:
		_failures += 1
		printerr("FAIL ", what)
