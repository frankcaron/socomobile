class_name Game
extends Node3D
## One run, ending in death or extraction. Connects the arena, player, waves, economy and HUD; the pieces don't know each other.

var wallet := Wallet.new()
var loadout := Bank.load_loadout()
var shop := Shop.new(wallet, loadout)
var kills := 0
var waves_cleared := 0
var finished := false

var _gamepad := GamepadControls.new()

@onready var player: Player = $Player
@onready var waves: WaveDirector = $WaveDirector
@onready var hud: Hud = $Hud
@onready var _arena: Arena = $Arena


func _ready() -> void:
	player.global_transform = _arena.player_start()
	player.reset_physics_interpolation()
	waves.setup(player, _arena.enemy_spawn_points(), self)
	player.set_loadout(loadout)
	_add_controls()
	_add_gamepad()

	wallet.changed.connect(_on_cash_changed)
	player.health.changed.connect(hud.set_health)
	player.health.died.connect(_on_player_died)
	player.hit_confirmed.connect(hud.show_hit)
	waves.wave_started.connect(_on_wave_started)
	waves.wave_cleared.connect(_on_wave_cleared)
	waves.enemy_killed.connect(_on_enemy_killed)
	player.weapon_changed.connect(_show_weapon)
	_show_weapon()

	var armory := hud.armory
	armory.setup(wallet, shop, loadout)
	armory.gun_requested.connect(shop.buy_gun)
	armory.equip_requested.connect(func(stats: WeaponStats) -> void: loadout.equip(stats.id))
	armory.upgrade_requested.connect(shop.buy_upgrade)
	armory.item_requested.connect(_on_item_requested)
	armory.next_wave_requested.connect(waves.skip_intermission)
	armory.extract_requested.connect(extract)
	hud.restart_requested.connect(get_tree().reload_current_scene)

	var carried := Bank.load_balance()
	if carried > 0:
		wallet.earn(carried)
		waves.extend_first_intermission()
		armory.open("GEAR UP", false)


func _process(_delta: float) -> void:
	hud.set_ammo(player.weapon)
	if waves.in_wave():
		hud.set_status("WAVE %d   %d LEFT" % [waves.wave, waves.enemies_left()])
	else:
		var hint := "   ☰ ARMORY" if hud.controller_in_use and hud.armory.has_opened and not hud.armory.visible else ""
		hud.set_status("NEXT WAVE IN %d%s" % [ceili(maxf(waves.intermission_left(), 0.0)), hint])


## Leave alive with all cash and guns. Only possible between waves, after clearing one.
func extract() -> void:
	if finished or waves.in_wave() or waves_cleared == 0:
		return
	Bank.save(wallet.balance, loadout)
	_end_run()
	hud.show_run_over("EXTRACTED", "Banked: $%d\nWaves cleared: %d\nKills: %d" % [wallet.balance, waves_cleared, kills])


## Run with `-- --touch` to try the touch layout on a Mac.
func _add_controls() -> void:
	if DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args():
		var touch := TouchControls.new()
		touch.intent = player.intent
		hud.add_child(touch)
		hud.move_child(touch, 0)
	else:
		var desktop := DesktopControls.new()
		desktop.name = "DesktopControls"
		desktop.intent = player.intent
		add_child(desktop)


## Always present, so a controller can be connected at any time.
func _add_gamepad() -> void:
	_gamepad.intent = player.intent
	_gamepad.used.connect(hud.use_controller)
	_gamepad.disconnected.connect(hud.stop_using_controller)
	_gamepad.back_pressed.connect(hud.armory.hide)
	_gamepad.menu_pressed.connect(_toggle_armory)
	hud.menu_toggled.connect(func(open: bool) -> void: _gamepad.menu_open = open)
	add_child(_gamepad)


## Between waves a controller player can close the armory to move around, then come back to it.
func _toggle_armory() -> void:
	if finished or waves.in_wave() or not hud.armory.has_opened:
		return
	hud.armory.visible = not hud.armory.visible


func _on_cash_changed(balance: int) -> void:
	hud.set_cash(balance)


func _show_weapon() -> void:
	hud.set_weapon(player.weapon, loadout.levels(player.weapon.stats.id))


func _on_wave_started(wave: int) -> void:
	hud.armory.hide()
	hud.announce("WAVE %d" % wave)


func _on_wave_cleared(wave: int) -> void:
	waves_cleared = wave
	wallet.earn(WaveRules.clear_bonus(wave))
	hud.armory.open("WAVE %d CLEARED" % wave, true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.intent.clear()


func _on_enemy_killed(enemy: Enemy) -> void:
	kills += 1
	wallet.earn(roundi(enemy.stats.bounty * player.weapon.stats.kill_reward))


func _on_item_requested(item: Shop.Item) -> void:
	if not shop.buy_item(item):
		return
	match item:
		Shop.Item.AMMO:
			player.refill_ammo()
		Shop.Item.MEDKIT:
			player.health.heal_full()


func _on_player_died() -> void:
	Bank.clear()
	_end_run()
	hud.show_run_over("MISSION FAILED", "Lost: $%d and your guns\nWaves cleared: %d\nKills: %d" % [wallet.balance, waves_cleared, kills])


func _end_run() -> void:
	finished = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.intent.clear()
	player.set_physics_process(false)
	waves.set_physics_process(false)
	set_process(false)
	hud.set_status("")
