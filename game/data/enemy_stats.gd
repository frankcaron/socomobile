class_name EnemyStats
extends Resource

@export var max_health := 100.0
@export var move_speed := 3.0
@export var attack_range := 16.0
@export var damage := 8.0
@export var fire_interval := 1.1
## Pause after first seeing the player, so breaking cover is never instantly punished.
@export var reaction_seconds := 0.6
@export_range(0.0, 1.0) var hit_chance := 0.45
## Multiplies hit chance while the player is moving.
@export_range(0.0, 1.0) var moving_target_factor := 0.6
@export var bounty := 50
