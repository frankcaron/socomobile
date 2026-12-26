extends SceneTree
## Rule tests. Every method named test_* runs; any failed check makes the exit code 1.

var _failures := 0


func _initialize() -> void:
	var count := 0
	for method: Dictionary in get_method_list():
		if method.name.begins_with("test_"):
			count += 1
			call(method.name)
	print("%d tests, %d failed checks" % [count, _failures])
	quit(1 if _failures > 0 or count == 0 else 0)


func check(actual: Variant, expected: Variant, what: String) -> void:
	var same: bool = is_equal_approx(actual, expected) if actual is float else actual == expected
	if not same:
		_failures += 1
		printerr("FAIL %s: expected %s, got %s" % [what, expected, actual])


func test_health_dies_once_and_stays_dead() -> void:
	var health := Health.new(100.0)
	var deaths := [0]
	health.died.connect(func() -> void: deaths[0] += 1)
	health.take_damage(60.0)
	health.take_damage(60.0)
	health.take_damage(60.0)
	check(health.current, 0.0, "health floor")
	check(deaths[0], 1, "died signal count")
	health.heal_full()
	check(health.is_dead(), true, "healing does not revive")


func test_wallet_refuses_overspend() -> void:
	var wallet := Wallet.new()
	wallet.earn(100)
	check(wallet.spend(101), false, "overspend")
	check(wallet.balance, 100, "balance after refusal")
	check(wallet.spend(100), true, "exact spend")
	check(wallet.balance, 0, "balance after spend")


func test_shop_damage_price_grows_and_stacks() -> void:
	var wallet := Wallet.new()
	var shop := Shop.new(wallet)
	check(shop.buy(Shop.Item.DAMAGE), false, "buy while broke")
	check(shop.price(Shop.Item.DAMAGE), 300, "price after refused purchase")
	wallet.earn(1000)
	var price_seen_by_ui := [0]
	wallet.changed.connect(
		func(_balance: int) -> void: price_seen_by_ui[0] = shop.price(Shop.Item.DAMAGE)
	)
	check(shop.buy(Shop.Item.DAMAGE), true, "buy damage")
	check(wallet.balance, 700, "balance after purchase")
	check(price_seen_by_ui[0], 480, "price when the wallet signal fires")
	check(shop.damage_multiplier(), 1.2, "multiplier")


func test_waves_escalate() -> void:
	check(WaveRules.enemy_count(1), 4, "wave 1 count")
	check(WaveRules.enemy_count(5), 12, "wave 5 count")
	check(WaveRules.health_multiplier(1), 1.0, "wave 1 health")
	check(WaveRules.clear_bonus(3), 200, "wave 3 bonus")


func test_weapon_fire_rate_and_auto_reload() -> void:
	var stats := WeaponStats.new()
	stats.magazine_size = 2
	stats.max_reserve = 3
	stats.fire_interval = 0.1
	stats.reload_seconds = 1.0
	var weapon := WeaponState.new(stats)
	check(weapon.try_fire(), true, "first shot")
	check(weapon.try_fire(), false, "shot during cooldown")
	weapon.tick(0.1)
	check(weapon.try_fire(), true, "second shot")
	weapon.tick(0.1)
	check(weapon.try_fire(), false, "empty magazine")
	check(weapon.is_reloading(), true, "auto reload")
	weapon.tick(1.0)
	check([weapon.magazine, weapon.reserve], [2, 1], "after reload")


func test_weapon_partial_reload_from_low_reserve() -> void:
	var stats := WeaponStats.new()
	stats.magazine_size = 5
	stats.max_reserve = 2
	stats.fire_interval = 0.0
	var weapon := WeaponState.new(stats)
	for i: int in 4:
		weapon.try_fire()
	weapon.start_reload()
	weapon.tick(stats.reload_seconds)
	check([weapon.magazine, weapon.reserve], [3, 0], "partial reload")
	weapon.start_reload()
	check(weapon.is_reloading(), false, "no reload without reserve")
	weapon.refill()
	check([weapon.magazine, weapon.reserve], [3, 2], "refill")


func test_bank_round_trip() -> void:
	Bank.path = "user://test_bank.cfg"
	DirAccess.remove_absolute(Bank.path)
	check(Bank.load_balance(), 0, "no save yet")
	Bank.save_balance(450)
	check(Bank.load_balance(), 450, "saved balance")
	Bank.save_balance(0)
	check(Bank.load_balance(), 0, "balance after death")
	DirAccess.remove_absolute(Bank.path)


func test_intent_look_is_consumed_once() -> void:
	var intent := PlayerIntent.new()
	intent.add_look(Vector2(1, 2))
	intent.add_look(Vector2(1, 0))
	check(intent.consume_look(), Vector2(2, 2), "accumulated look")
	check(intent.consume_look(), Vector2.ZERO, "second read")
