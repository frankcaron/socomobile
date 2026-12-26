class_name WeaponStats
extends Resource

@export var display_name := "Rifle"
@export var damage := 25.0
@export var headshot_multiplier := 2.0
@export var fire_interval := 0.11
@export var magazine_size := 30
@export var max_reserve := 150
@export var reload_seconds := 1.8
@export var max_range := 80.0
@export_range(0.0, 10.0) var hip_spread_degrees := 1.8
@export_range(0.0, 10.0) var aim_spread_degrees := 0.35
