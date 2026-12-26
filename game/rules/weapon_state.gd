class_name WeaponState
extends RefCounted
## Ammo, fire rate, bursts, reload timing and recoil progress for one gun.

## A pause this long starts the recoil pattern over.
const SPRAY_RESET_SECONDS := 0.35
const PATTERN_LOOP := 4

var stats: WeaponStats
var magazine: int
var reserve: int

var _cooldown := 0.0
var _reload_left := 0.0
var _burst_left := 0
var _spray := 0
var _since_shot := INF


func _init(weapon_stats: WeaponStats) -> void:
	stats = weapon_stats
	magazine = stats.magazine_size
	reserve = stats.max_reserve


func is_reloading() -> bool:
	return _reload_left > 0.0


func seconds_since_shot() -> float:
	return _since_shot


func tick(delta: float) -> void:
	# Going one tick below zero carries the remainder, so fire rate doesn't round to whole frames.
	_cooldown = maxf(_cooldown - delta, -delta)
	_since_shot += delta
	if _since_shot >= SPRAY_RESET_SECONDS:
		_spray = 0
	if not is_reloading():
		return
	_reload_left = maxf(_reload_left - delta, 0.0)
	if not is_reloading():
		var wanted := stats.magazine_size - magazine
		var moved := wanted if stats.infinite_reserve else mini(wanted, reserve)
		magazine += moved
		if not stats.infinite_reserve:
			reserve -= moved


## Call every tick. Returns true when a shot leaves the gun. A started burst finishes on its own.
func pull_trigger(held: bool) -> bool:
	if is_reloading() or _cooldown > 0.0 or not (held or _burst_left > 0):
		return false
	if magazine == 0:
		start_reload()
		return false
	if _burst_left == 0:
		_burst_left = stats.burst_count
	_burst_left -= 1
	magazine -= 1
	_since_shot = 0.0
	var burst_over := stats.burst_count > 1 and _burst_left == 0
	_cooldown = minf(_cooldown, 0.0) + (stats.burst_delay if burst_over else stats.fire_interval)
	return true


## Camera kick for the shot just fired, in degrees. Call once per shot.
func next_kick() -> Vector2:
	var pattern := stats.recoil_pattern
	var index := _spray
	if index >= pattern.size():
		var loop := mini(PATTERN_LOOP, pattern.size())
		index = pattern.size() - loop + (index - pattern.size()) % loop
	_spray += 1
	return pattern[index] * stats.recoil_scale


func start_reload() -> void:
	var has_reserve := stats.infinite_reserve or reserve > 0
	if is_reloading() or not has_reserve or magazine >= stats.magazine_size:
		return
	_burst_left = 0
	_reload_left = stats.reload_seconds


## Putting the gun away cancels a burst or reload.
func holster() -> void:
	_burst_left = 0
	_reload_left = 0.0


func refill() -> void:
	reserve = stats.max_reserve
	magazine = stats.magazine_size
