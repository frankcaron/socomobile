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


func test_shop_sells_guns_once() -> void:
	var wallet := Wallet.new()
	var loadout := Loadout.new()
	var shop := Shop.new(wallet, loadout)
	var famas := WeaponCatalog.find(&"famas")
	check(shop.buy_gun(famas), false, "buy while broke")
	check(loadout.owns(&"famas"), false, "no gun after refusal")
	wallet.earn(famas.price * 2)
	check(shop.buy_gun(famas), true, "buy gun")
	check(loadout.primary, &"famas", "new gun is carried")
	check(shop.buy_gun(famas), false, "buy the same gun twice")
	check(wallet.balance, famas.price, "charged once")


func test_upgrades_need_the_gun_and_stop_at_max() -> void:
	var wallet := Wallet.new()
	var loadout := Loadout.new()
	var shop := Shop.new(wallet, loadout)
	var ak := WeaponCatalog.find(&"ak47")
	var barrel := Upgrades.Track.BARREL
	wallet.earn(100000)
	check(shop.buy_upgrade(ak, barrel), false, "upgrade a gun you don't own")
	shop.buy_gun(ak)
	var first := shop.upgrade_price(ak, barrel)
	check(shop.buy_upgrade(ak, barrel), true, "first level")
	check(shop.upgrade_price(ak, barrel) > first, true, "next level costs more")
	shop.buy_upgrade(ak, barrel)
	shop.buy_upgrade(ak, barrel)
	var before := wallet.balance
	check(shop.upgrade_price(ak, barrel), Shop.MAXED, "price at max")
	check(shop.buy_upgrade(ak, barrel), false, "past max")
	check(wallet.balance, before, "not charged past max")


func test_upgrades_change_a_copy() -> void:
	var base := WeaponCatalog.find(&"famas")
	var levels := {
		Upgrades.Track.BARREL: 2, Upgrades.Track.MAGAZINE: 1,
		Upgrades.Track.GRIP: 1, Upgrades.Track.OPTIC: 1,
	}
	var fitted := Upgrades.apply(base, levels)
	check(fitted.damage, base.damage * 1.3, "damage")
	check(fitted.magazine_size, 35, "magazine")
	check(fitted.recoil_scale, 0.65, "recoil")
	check(fitted.aim_spread_degrees, base.aim_spread_degrees * 0.5, "aim spread")
	check(base.magazine_size, 25, "catalog entry unchanged")


func test_loadout_save_ignores_unknown_and_illegal_data() -> void:
	var loadout := Loadout.from_data({
		"primary": "raygun",
		"guns": { "raygun": {}, "mp5": { Upgrades.Track.BARREL: 99, 42: 1 } },
	})
	check(loadout.owns(&"raygun"), false, "unknown gun")
	check(loadout.primary, Loadout.NO_PRIMARY, "unknown primary")
	check(loadout.level(&"mp5", Upgrades.Track.BARREL), 3, "level clamped")
	check(loadout.owns(WeaponCatalog.SIDEARM), true, "sidearm always owned")


func test_every_gun_is_complete_and_unique() -> void:
	var seen_ids := {}
	var seen_shapes := {}
	for stats in WeaponCatalog.ALL:
		check(seen_ids.has(stats.id), false, "%s id is unique" % stats.id)
		seen_ids[stats.id] = true
		var model: GunModel = stats.model.instantiate()
		var stock_shape := _shape(model, {})
		check(seen_shapes.has(stock_shape), false, "%s shape is unique" % stats.id)
		seen_shapes[stock_shape] = true
		for part in model.parts():
			var triangles := Geometry2D.triangulate_polygon(part.outline)
			check(triangles.is_empty(), false, "%s/%s outline is valid" % [stats.id, part.name])
		for track: Upgrades.Track in Upgrades.NAMES:
			for level in range(1, Upgrades.MAX_LEVEL[track] + 1):
				check(
					_shape(model, { track: level }) != _shape(model, { track: level - 1 }), true,
					"%s shows %s level %d" % [stats.id, Upgrades.NAMES[track], level]
				)
		model.free()


func _shape(model: GunModel, levels: Dictionary) -> Array:
	var outlines := []
	for part in model.parts():
		if part.is_fitted(levels):
			outlines.append(part.outline)
	return outlines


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
	check(weapon.pull_trigger(true), true, "first shot")
	check(weapon.pull_trigger(true), false, "shot during cooldown")
	weapon.tick(0.1)
	check(weapon.pull_trigger(true), true, "second shot")
	weapon.tick(0.1)
	check(weapon.pull_trigger(true), false, "empty magazine")
	check(weapon.is_reloading(), true, "auto reload")
	weapon.tick(1.0)
	check([weapon.magazine, weapon.reserve], [2, 1], "after reload")


func test_fire_rate_survives_frame_rounding() -> void:
	for stats in WeaponCatalog.ALL:
		var endless: WeaponStats = stats.duplicate()
		endless.magazine_size = 1000
		var weapon := WeaponState.new(endless)
		var shots := 0
		for i in 60 * 30:
			weapon.tick(1.0 / 60.0)
			shots += 1 if weapon.pull_trigger(true) else 0
		var expected := stats.shots_per_second() * 30.0
		check(absf(shots - expected) <= maxf(3.0, expected * 0.02), true, "%s fired %d of %.0f" % [stats.id, shots, expected])


func test_burst_finishes_after_release() -> void:
	var weapon := WeaponState.new(WeaponCatalog.find(&"famas"))
	var shots := 1 if weapon.pull_trigger(true) else 0
	for i in 60:
		weapon.tick(1.0 / 60.0)
		shots += 1 if weapon.pull_trigger(false) else 0
	check(shots, 3, "one pull fires three")


func test_recoil_pattern_repeats_and_resets() -> void:
	var stats := WeaponStats.new()
	stats.recoil_pattern = PackedVector2Array([Vector2(0, 9), Vector2(1, 1), Vector2(2, 1), Vector2(3, 1), Vector2(4, 1)])
	stats.recoil_scale = 1.0
	var weapon := WeaponState.new(stats)
	var sideways := []
	for i in 7:
		sideways.append(weapon.next_kick().x)
	check(sideways, [0.0, 1.0, 2.0, 3.0, 4.0, 1.0, 2.0], "pattern then loop")
	weapon.pull_trigger(true)
	weapon.tick(WeaponState.SPRAY_RESET_SECONDS)
	check(weapon.next_kick(), Vector2(0, 9), "pattern restarts after a pause")


func test_reserve_ammo() -> void:
	var stats := WeaponStats.new()
	stats.magazine_size = 5
	stats.max_reserve = 2
	var weapon := WeaponState.new(stats)
	weapon.magazine = 1
	weapon.start_reload()
	weapon.tick(stats.reload_seconds)
	check([weapon.magazine, weapon.reserve], [3, 0], "partial reload")
	weapon.start_reload()
	check(weapon.is_reloading(), false, "no reload without reserve")
	weapon.refill()
	check([weapon.magazine, weapon.reserve], [5, 2], "refill")

	var usp := WeaponState.new(WeaponCatalog.find(WeaponCatalog.SIDEARM))
	usp.magazine = 0
	usp.start_reload()
	usp.tick(usp.stats.reload_seconds)
	check(usp.magazine, usp.stats.magazine_size, "sidearm always reloads")


func test_bank_round_trip() -> void:
	Bank.path = "user://test_bank.cfg"
	DirAccess.remove_absolute(Bank.path)
	check(Bank.load_balance(), 0, "no save yet")
	var loadout := Loadout.new()
	loadout.add(&"famas")
	loadout.upgrade(&"famas", Upgrades.Track.BARREL)
	Bank.save(450, loadout)
	check(Bank.load_balance(), 450, "saved balance")
	check(Bank.load_loadout().to_data(), loadout.to_data(), "saved loadout")
	Bank.clear()
	check(Bank.load_balance(), 0, "balance after death")
	check(Bank.load_loadout().owns(&"famas"), false, "guns after death")
	DirAccess.remove_absolute(Bank.path)


func test_intent_look_is_consumed_once() -> void:
	var intent := PlayerIntent.new()
	intent.add_look(Vector2(1, 2))
	intent.add_look(Vector2(1, 0))
	check(intent.consume_look(), Vector2(2, 2), "accumulated look")
	check(intent.consume_look(), Vector2.ZERO, "second read")
