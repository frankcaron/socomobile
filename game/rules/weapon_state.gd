class_name WeaponState
extends RefCounted
## Ammo, fire rate and reload timing for one weapon.

signal ammo_changed(magazine: int, reserve: int)

var stats: WeaponStats
var magazine: int
var reserve: int

var _cooldown := 0.0
var _reload_left := 0.0


func _init(weapon_stats: WeaponStats) -> void:
	stats = weapon_stats
	magazine = stats.magazine_size
	reserve = stats.max_reserve


func is_reloading() -> bool:
	return _reload_left > 0.0


func tick(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if not is_reloading():
		return
	_reload_left = maxf(_reload_left - delta, 0.0)
	if not is_reloading():
		var moved := mini(stats.magazine_size - magazine, reserve)
		magazine += moved
		reserve -= moved
		ammo_changed.emit(magazine, reserve)


## Consumes a round and returns true if the weapon fires now. An empty magazine starts a reload.
func try_fire() -> bool:
	if is_reloading() or _cooldown > 0.0:
		return false
	if magazine == 0:
		start_reload()
		return false
	magazine -= 1
	_cooldown = stats.fire_interval
	ammo_changed.emit(magazine, reserve)
	return true


func start_reload() -> void:
	if is_reloading() or reserve == 0 or magazine == stats.magazine_size:
		return
	_reload_left = stats.reload_seconds


func refill() -> void:
	reserve = stats.max_reserve
	ammo_changed.emit(magazine, reserve)
