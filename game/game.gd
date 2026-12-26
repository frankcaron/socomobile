class_name Game
extends Node3D
## One run, ending in death or extraction. Connects the arena, player, waves, economy and HUD; the pieces don't know each other.

var wallet := Wallet.new()
var shop := Shop.new(wallet)
var kills := 0
var waves_cleared := 0
var finished := false

@onready var player: Player = $Player
@onready var waves: WaveDirector = $WaveDirector
@onready var hud: Hud = $Hud
@onready var _arena: Arena = $Arena


func _ready() -> void:
	player.global_transform = _arena.player_start()
	player.reset_physics_interpolation()
	waves.setup(player, _arena.enemy_spawn_points(), self)
	_add_controls()

	wallet.changed.connect(_on_cash_changed)
	player.health.changed.connect(hud.set_health)
	player.health.died.connect(_on_player_died)
	player.hit_confirmed.connect(hud.show_hit)
	waves.wave_started.connect(_on_wave_started)
	waves.wave_cleared.connect(_on_wave_cleared)
	waves.enemy_killed.connect(_on_enemy_killed)
	hud.setup_shop(shop)
	hud.purchase_requested.connect(_on_purchase_requested)
	hud.next_wave_requested.connect(waves.skip_intermission)
	hud.extract_requested.connect(extract)
	hud.restart_requested.connect(get_tree().reload_current_scene)

	var carried := Bank.load_balance()
	if carried > 0:
		wallet.earn(carried)
		waves.extend_first_intermission()
		hud.set_shop_open(true)


func _process(_delta: float) -> void:
	var weapon := player.weapon
	hud.set_ammo(weapon.magazine, weapon.reserve, weapon.is_reloading())
	if waves.in_wave():
		hud.set_status("WAVE %d   %d LEFT" % [waves.wave, waves.enemies_left()])
	else:
		hud.set_status("NEXT WAVE IN %d" % ceili(maxf(waves.intermission_left(), 0.0)))


## Leave alive with everything in the wallet. Only possible between waves, after clearing one.
func extract() -> void:
	if finished or waves.in_wave() or waves_cleared == 0:
		return
	Bank.save_balance(wallet.balance)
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


func _on_cash_changed(balance: int) -> void:
	hud.set_cash(balance)
	hud.refresh_shop()


func _on_wave_started(wave: int) -> void:
	hud.set_shop_open(false)
	hud.announce("WAVE %d" % wave)


func _on_wave_cleared(wave: int) -> void:
	waves_cleared = wave
	wallet.earn(WaveRules.clear_bonus(wave))
	hud.announce("WAVE %d CLEARED" % wave)
	hud.set_shop_open(true, wallet.balance)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.intent.clear()


func _on_enemy_killed(enemy: Enemy) -> void:
	kills += 1
	wallet.earn(enemy.stats.bounty)


func _on_purchase_requested(item: Shop.Item) -> void:
	if finished or not shop.buy(item):
		return
	if waves_cleared > 0:
		hud.set_shop_open(true, wallet.balance)
	match item:
		Shop.Item.AMMO:
			player.weapon.refill()
		Shop.Item.MEDKIT:
			player.health.heal_full()
		Shop.Item.DAMAGE:
			player.damage_multiplier = shop.damage_multiplier()


func _on_player_died() -> void:
	Bank.save_balance(0)
	_end_run()
	hud.show_run_over("MISSION FAILED", "Lost: $%d\nWaves cleared: %d\nKills: %d" % [wallet.balance, waves_cleared, kills])


func _end_run() -> void:
	finished = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.intent.clear()
	player.set_physics_process(false)
	waves.set_physics_process(false)
	set_process(false)
	hud.set_status("")
