class_name Player
extends CharacterBody3D
## Third-person soldier. The body turns with the camera, so strafing keeps the gun on target.

signal hit_confirmed(headshot: bool)

const WORLD_MASK := 1
const ENEMY_MASK := 4
const MAX_HEALTH := 100.0
const RUN_SPEED := 5.0
const AIM_SPEED := 2.6
const ACCELERATION := 40.0
const PITCH_LIMIT := deg_to_rad(55.0)
const HIP_FOV := 70.0
const AIM_FOV := 48.0
const HIP_CAMERA_DISTANCE := 3.2
const AIM_CAMERA_DISTANCE := 1.7
const CAMERA_BLEND_SPEED := 12.0

@export var weapon_stats: WeaponStats

var intent := PlayerIntent.new()
var health := Health.new(MAX_HEALTH)
var weapon: WeaponState
var damage_multiplier := 1.0

@onready var _pivot: Node3D = $Pivot
@onready var _arm: SpringArm3D = $Pivot/Arm
@onready var _camera: Camera3D = $Pivot/Arm/Camera
@onready var _muzzle: Node3D = $Pivot/Gun/Muzzle


func _ready() -> void:
	weapon = WeaponState.new(weapon_stats)
	_arm.add_excluded_object(get_rid())


func _physics_process(delta: float) -> void:
	if health.is_dead():
		return
	_look()
	_move(delta)
	_blend_camera(delta)
	weapon.tick(delta)
	if intent.consume_reload():
		weapon.start_reload()
	if intent.fire and weapon.try_fire():
		_shoot()


## Point enemies shoot at.
func chest_position() -> Vector3:
	return global_position + Vector3.UP * 1.2


func pivot_position() -> Vector3:
	return _pivot.global_position


func pitch() -> float:
	return _pivot.rotation.x


func _look() -> void:
	var look := intent.consume_look()
	rotate_y(-look.x)
	_pivot.rotation.x = clampf(_pivot.rotation.x - look.y, -PITCH_LIMIT, PITCH_LIMIT)


func _move(delta: float) -> void:
	var speed := AIM_SPEED if intent.aim else RUN_SPEED
	var wanted := global_basis * Vector3(intent.move.x, 0.0, intent.move.y) * speed
	var flat := Vector3(velocity.x, 0.0, velocity.z).move_toward(wanted, ACCELERATION * delta)
	velocity = Vector3(flat.x, velocity.y, flat.z)
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


func _blend_camera(delta: float) -> void:
	var weight := 1.0 - exp(-CAMERA_BLEND_SPEED * delta)
	_camera.fov = lerpf(_camera.fov, AIM_FOV if intent.aim else HIP_FOV, weight)
	_arm.spring_length = lerpf(
		_arm.spring_length, AIM_CAMERA_DISTANCE if intent.aim else HIP_CAMERA_DISTANCE, weight
	)


## The crosshair picks the target, then the muzzle must have a clear line to it.
## Without the second ray the player could shoot from behind cover the camera sees over.
func _shoot() -> void:
	var stats := weapon.stats
	var spread := deg_to_rad(stats.aim_spread_degrees if intent.aim else stats.hip_spread_degrees)
	var direction := -_camera.global_basis.z
	direction = direction.rotated(_camera.global_basis.y, randf_range(-spread, spread))
	direction = direction.rotated(_camera.global_basis.x, randf_range(-spread, spread))

	# Start level with the player, so scenery between camera and player is ignored.
	var start := _camera.global_position + direction * _arm.get_hit_length()
	var end := start + direction * stats.max_range
	var sight := _raycast(start, end)
	var target: Vector3 = sight.position if sight else end

	var origin := _muzzle.global_position
	var past_target := target + origin.direction_to(target) * 0.2
	var hit := _raycast(origin, past_target)
	Tracer.spawn(get_parent(), origin, hit.position if hit else target, Color(1.0, 0.9, 0.5))
	if hit and hit.collider is Enemy:
		var enemy: Enemy = hit.collider
		var headshot := enemy.is_head(hit.position)
		var damage := stats.damage * damage_multiplier
		enemy.health.take_damage(damage * (stats.headshot_multiplier if headshot else 1.0))
		hit_confirmed.emit(headshot)


func _raycast(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK | ENEMY_MASK, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query)
