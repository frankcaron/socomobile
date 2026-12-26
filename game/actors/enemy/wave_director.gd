class_name WaveDirector
extends Node
## Runs the loop: intermission, spawn a wave, wait until it is dead, repeat.

signal wave_started(wave: int)
signal wave_cleared(wave: int)
signal enemy_killed(enemy: Enemy)

@export var enemy_scene: PackedScene

var wave := 0
var alive := 0

var _player: Player
var _spawn_points: Array[Vector3] = []
var _parent: Node
var _to_spawn := 0
var _until_spawn := 0.0
var _intermission_left := WaveRules.FIRST_WAVE_DELAY
var _in_wave := false


func setup(player: Player, spawn_points: Array[Vector3], parent: Node) -> void:
	_player = player
	_spawn_points = spawn_points
	_parent = parent


func in_wave() -> bool:
	return _in_wave


func enemies_left() -> int:
	return alive + _to_spawn


func intermission_left() -> float:
	return _intermission_left


func skip_intermission() -> void:
	_intermission_left = 0.0


## Gives a player who brought cash time to spend it before wave 1.
func extend_first_intermission() -> void:
	_intermission_left = WaveRules.INTERMISSION_SECONDS


func _physics_process(delta: float) -> void:
	if _player == null or _player.health.is_dead():
		return
	if _in_wave:
		_run_wave(delta)
		return
	_intermission_left -= delta
	if _intermission_left <= 0.0:
		_start_wave()


func _start_wave() -> void:
	wave += 1
	_in_wave = true
	_to_spawn = WaveRules.enemy_count(wave)
	_until_spawn = 0.0
	wave_started.emit(wave)


func _run_wave(delta: float) -> void:
	_until_spawn -= delta
	if _to_spawn > 0 and alive < WaveRules.MAX_ALIVE and _until_spawn <= 0.0:
		_until_spawn = WaveRules.SPAWN_INTERVAL
		_spawn()
	if enemies_left() == 0:
		_in_wave = false
		_intermission_left = WaveRules.INTERMISSION_SECONDS
		wave_cleared.emit(wave)


func _spawn() -> void:
	var enemy: Enemy = enemy_scene.instantiate()
	enemy.target = _player
	enemy.health_multiplier = WaveRules.health_multiplier(wave)
	enemy.position = _pick_spawn_point()
	_parent.add_child(enemy)
	enemy.reset_physics_interpolation()
	enemy.health.died.connect(_on_enemy_died.bind(enemy))
	_to_spawn -= 1
	alive += 1


## Random choice among the farther half, so enemies never appear next to the player.
func _pick_spawn_point() -> Vector3:
	var origin := _player.global_position
	var points := _spawn_points.duplicate()
	points.sort_custom(
		func(a: Vector3, b: Vector3) -> bool:
			return a.distance_squared_to(origin) > b.distance_squared_to(origin)
	)
	return points[randi_range(0, ceili(points.size() / 2.0) - 1)]


func _on_enemy_died(enemy: Enemy) -> void:
	alive -= 1
	enemy_killed.emit(enemy)
