class_name WeaponStats
extends Resource
## Everything that makes one gun different. Edit the .tres files in game/data/weapons/.

@export var id: StringName
@export var display_name := ""
@export var category := ""
@export var blurb := ""
@export var price := 0
## Multiplies the bounty for kills with this gun. Risky, short-range guns pay more.
@export var kill_reward := 1.0
@export var model: PackedScene

@export_group("Damage")
@export var damage := 30.0
@export var headshot_multiplier := 4.0
@export var pellets := 1
## Share of damage kept per 10 metres travelled.
@export_range(0.1, 1.0) var range_modifier := 0.95
@export var max_range := 80.0

@export_group("Firing")
@export var fire_interval := 0.1
## Shots per trigger pull. 1 is plain automatic fire.
@export var burst_count := 1
## Pause after a burst. Unused when burst_count is 1.
@export var burst_delay := 0.0
@export var magazine_size := 30
@export var max_reserve := 90
@export var infinite_reserve := false
@export var reload_seconds := 2.4

@export_group("Accuracy")
@export_range(0.0, 15.0) var hip_spread_degrees := 1.8
@export_range(0.0, 15.0) var aim_spread_degrees := 0.35
## Extra spread at full running speed.
@export_range(0.0, 15.0) var move_spread_degrees := 2.0
## Camera kick per shot in degrees (x right, y up). The same every spray, so it can be learned.
## Sprays longer than the pattern repeat its last four entries.
@export var recoil_pattern := PackedVector2Array([Vector2(0, 0.5)])
@export var recoil_scale := 1.0

@export_group("Handling")
@export var aim_fov := 48.0
@export_range(0.1, 1.0) var move_speed := 1.0


func shots_per_second() -> float:
	if burst_count <= 1:
		return 1.0 / fire_interval
	return burst_count / (fire_interval * (burst_count - 1) + burst_delay)
