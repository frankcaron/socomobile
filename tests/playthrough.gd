extends SceneTree
## A bot plays the real game through PlayerIntent: clears waves, buys and upgrades a FAMAS,
## extracts, starts a second run with it, then dies.
## Options after `--`: --shots=DIR saves screenshots (needs a window).

const WAVES_TO_CLEAR := 2
const TIMEOUT_SECONDS := 240.0

var _game: Game
var _elapsed := 0.0
var _shots_dir := ""
var _shots_taken := {}
var _shopped := false
var _carried := 0
var _runs := 1
var _ending := false
var _failed_checks: PackedStringArray = []
var _extracted_at := 0.0
var _start := Vector3.ZERO
var _farthest := 0.0


func _initialize() -> void:
	seed(7)
	Bank.path = "user://test_bank_playthrough.cfg"
	Bank.clear()
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots_dir = argument.trim_prefix("--shots=")
	change_scene_to_file("res://game/game.tscn")


func _physics_process(delta: float) -> bool:
	_elapsed += delta
	if _game == null:
		_game = current_scene as Game
		# A finished game is the previous run, about to be replaced by the reload.
		if _game == null or not _game.is_node_ready() or _game.finished:
			_game = null
			return false
		_start = _game.player.global_position
		# The desktop reader would overwrite the bot's movement with an idle keyboard.
		var desktop := _game.get_node_or_null("DesktopControls")
		if desktop:
			desktop.queue_free()
	if _elapsed > TIMEOUT_SECONDS:
		return _finish("timed out in wave %d with %d enemies left" % [_game.waves.wave, _game.waves.enemies_left()])
	if _ending:
		return _check_ending()
	if _game.player.health.is_dead():
		return _finish("bot died in wave %d" % _game.waves.wave)

	_farthest = maxf(_farthest, _game.player.global_position.distance_to(_start))
	if _game.waves.in_wave():
		_shopped = false
		_fight()
	elif _game.waves_cleared > 0:
		_shop()
	elif _runs == 2:
		_check_second_run_then_die()
	return false


func _fight() -> void:
	var player := _game.player
	var intent := player.intent
	var enemy := _nearest_visible_enemy()
	intent.aim = enemy != null
	intent.fire = false
	if enemy == null:
		# Sweep the middle of the map until someone shows up.
		var patrol := Vector3(0, 0, 9) if fmod(_elapsed, 16.0) < 8.0 else Vector3(-4, 0, 14)
		var to_patrol := player.global_basis.inverse() * (patrol - player.global_position)
		intent.move = Vector2(to_patrol.x, to_patrol.z).limit_length()
		return
	intent.move = Vector2(signf(sin(_elapsed * 2.0)), 0.0)
	# Aim the camera, not the body: the camera sits over the shoulder.
	var camera := root.get_viewport().get_camera_3d()
	var wanted := camera.global_position.direction_to(enemy.global_position + Vector3.UP * 1.1)
	var forward := -camera.global_basis.z
	var yaw_error := wrapf(atan2(-wanted.x, -wanted.z) - atan2(-forward.x, -forward.z), -PI, PI)
	var pitch_error := asin(wanted.y) - asin(forward.y)
	intent.add_look(Vector2(-yaw_error, -pitch_error) * 0.3)
	intent.fire = absf(yaw_error) < 0.03 and absf(pitch_error) < 0.05
	if intent.fire:
		_shot("combat")


func _shop() -> void:
	_shot("shop")
	if _shopped or (_shots_dir and _game.waves.intermission_left() > WaveRules.INTERMISSION_SECONDS - 0.5):
		return
	_shopped = true
	var armory := _game.hud.armory
	var before := _game.wallet.balance
	armory.item_requested.emit(Shop.Item.MEDKIT)
	_expect(_game.wallet.balance == before - Shop.PRICES[Shop.Item.MEDKIT], "medkit charged")
	_expect(_game.player.health.current == Player.MAX_HEALTH, "medkit healed")
	if not _game.loadout.owns(&"famas"):
		_game.wallet.earn(2000)
		var famas := WeaponCatalog.find(&"famas")
		armory.select(famas)
		armory.gun_requested.emit(famas)
		armory.upgrade_requested.emit(famas, Upgrades.Track.BARREL)
		armory.upgrade_requested.emit(famas, Upgrades.Track.OPTIC)
		_expect(_game.player.weapon.stats.id == &"famas", "FAMAS in hand")
		_expect(_game.player.weapon.stats.damage > famas.damage, "barrel fitted")
	if _game.waves_cleared >= WAVES_TO_CLEAR:
		_carried = _game.wallet.balance
		_ending = true
		_extracted_at = _elapsed
		armory.extract_requested.emit()
	else:
		armory.next_wave_requested.emit()


## True ends the test. After extraction, starts the second run; after death, finishes.
func _check_ending() -> bool:
	_shot("run_over_%d" % _runs)
	if not _game.finished or not _game.hud.get_node("RunOver").visible:
		return _finish("run %d did not end" % _runs)
	if _runs == 2:
		_expect(Bank.load_balance() == 0, "death empties the bank")
		_expect(not Bank.load_loadout().owns(&"famas"), "death takes the guns")
		return _finish("")
	if _carried == 0 or Bank.load_balance() != _carried:
		return _finish("extracted with $%d but banked $%d" % [_carried, Bank.load_balance()])
	if _shots_dir and _elapsed < _extracted_at + 1.0:
		return false
	print("extracted: %d waves, %d kills, $%d banked" % [_game.waves_cleared, _game.kills, _carried])
	_runs = 2
	_ending = false
	_game.hud.restart_requested.emit()
	_game = null
	return false


func _check_second_run_then_die() -> void:
	_ending = true
	if _game.wallet.balance != _carried:
		_finish("second run started with $%d, not $%d" % [_game.wallet.balance, _carried])
		return
	_expect(_game.player.weapon.stats.id == &"famas", "FAMAS survives extraction")
	_expect(_game.loadout.level(&"famas", Upgrades.Track.BARREL) == 1, "upgrade survives extraction")
	_game.extract()
	if _game.finished:
		_finish("extracted without clearing a wave")
		return
	_game.player.health.take_damage(Player.MAX_HEALTH)


func _nearest_visible_enemy() -> Enemy:
	var best: Enemy = null
	var best_distance := INF
	var eye := _game.player.pivot_position()
	for node: Node in _game.get_children():
		var enemy := node as Enemy
		if enemy == null or enemy.health.is_dead():
			continue
		var chest := enemy.global_position + Vector3.UP * 1.1
		var query := PhysicsRayQueryParameters3D.create(eye, chest, Player.WORLD_MASK)
		var distance := eye.distance_to(chest)
		if distance < best_distance and _game.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			best = enemy
			best_distance = distance
	return best


func _shot(label: String) -> void:
	if _shots_dir.is_empty() or _shots_taken.has(label):
		return
	_shots_taken[label] = true
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots_dir.path_join(label + ".png"))


func _expect(passed: bool, what: String) -> void:
	if not passed:
		_failed_checks.append(what)


func _finish(error: String) -> bool:
	if error.is_empty() and not _failed_checks.is_empty():
		error = "expected: " + ", ".join(_failed_checks)
	if error.is_empty() and _farthest < 3.0:
		error = "player never moved"
	if error.is_empty():
		print("playthrough ok: %d waves, %d kills, %.0f game seconds" % [_game.waves_cleared, _game.kills, _elapsed])
	else:
		printerr("playthrough FAILED: ", error)
	quit(0 if error.is_empty() else 1)
	return true
