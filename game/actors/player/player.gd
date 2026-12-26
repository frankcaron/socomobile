class_name Player
extends CharacterBody3D
## Third-person soldier. The body turns with the camera, so strafing keeps the gun on target.

signal hit_confirmed(headshot: bool)
## The gun in hand was swapped or upgraded.
signal weapon_changed

enum Hit { NONE, BODY, HEAD }

const WORLD_MASK := 1
const ENEMY_MASK := 4
const MAX_HEALTH := 100.0
const RUN_SPEED := 5.0
const AIM_SPEED := 2.6
const ACCELERATION := 40.0
const PITCH_LIMIT := deg_to_rad(55.0)
const HIP_FOV := 70.0
const HIP_CAMERA_DISTANCE := 3.2
const AIM_CAMERA_DISTANCE := 1.7
const CAMERA_BLEND_SPEED := 12.0
const EQUIP_SECONDS := 0.35
## Recoil drifts back to centre once the gun has been quiet this long.
const RECOIL_SETTLE_DELAY := 0.12
const RECOIL_SETTLE_SPEED := 9.0
## Carry pose between shots: the gun swings out and back so its whole profile faces the camera.
const CARRY_ROTATION := Vector3(deg_to_rad(-14.0), deg_to_rad(-68.0), 0.0)
const CARRY_POSITION := Vector3(0.42, -0.42, 0.3)
## Guns are drawn a little larger than life so they read on a phone.
const GUN_SCALE := 1.25
const CARRY_AFTER_SECONDS := 1.2
const POSE_BLEND_SPEED := 16.0

var intent := PlayerIntent.new()
var health := Health.new(MAX_HEALTH)
## The gun in hand.
var weapon: WeaponState

var _loadout: Loadout
## Gun id -> WeaponState, so ammo is remembered while a gun is put away.
var _weapons := {}
var _equip_left := 0.0
## Recoil not yet recovered, in radians (x right, y up).
var _kick := Vector2.ZERO
var _muzzle_length := 0.0
var _shown_primary := Loadout.NO_PRIMARY

@onready var _pivot: Node3D = $Pivot
@onready var _arm: SpringArm3D = $Pivot/Arm
@onready var _camera: Camera3D = $Pivot/Arm/Camera
@onready var _hand: Node3D = $Pivot/Hand
@onready var _back: Node3D = $Back
@onready var _hip: Node3D = $Hip
@onready var _hand_rest := _hand.position


func _ready() -> void:
	set_loadout(Loadout.new())
	_arm.add_excluded_object(get_rid())


func _physics_process(delta: float) -> void:
	if health.is_dead():
		return
	_look()
	_move(delta)
	_blend_camera(delta)
	if intent.consume_swap():
		swap()
	weapon.tick(delta)
	_equip_left -= delta
	if intent.consume_reload():
		weapon.start_reload()
	if _equip_left <= 0.0 and weapon.pull_trigger(intent.fire):
		_shoot()
		_apply_kick()
	_settle_recoil(delta)
	_pose_gun(delta)


## Follows this loadout from now on, holding the primary if there is one.
func set_loadout(loadout: Loadout) -> void:
	_loadout = loadout
	_loadout.changed.connect(_on_loadout_changed)
	_weapons.clear()
	_refresh_weapons()
	_hold(_loadout.primary if _loadout.primary else WeaponCatalog.SIDEARM)


func swap() -> void:
	if _loadout.primary:
		_hold(_loadout.primary if weapon.stats.id == WeaponCatalog.SIDEARM else WeaponCatalog.SIDEARM)


func refill_ammo() -> void:
	for state: WeaponState in _weapons.values():
		state.refill()


## Point enemies shoot at.
func chest_position() -> Vector3:
	return global_position + Vector3.UP * 1.2


func pivot_position() -> Vector3:
	return _pivot.global_position


func pitch() -> float:
	return _pivot.rotation.x


func _look() -> void:
	# Zoomed-in guns turn more slowly, so a thumb drag covers the same distance on screen.
	var look := intent.consume_look() * (_camera.fov / HIP_FOV)
	# Pulling against the recoil counts toward its recovery, so the view never over-corrects.
	if look.y > 0.0:
		_kick.y = maxf(_kick.y - look.y, 0.0)
	if signf(look.x) != signf(_kick.x):
		_kick.x = move_toward(_kick.x, 0.0, absf(look.x))
	rotate_y(-look.x)
	_pivot.rotation.x = clampf(_pivot.rotation.x - look.y, -PITCH_LIMIT, PITCH_LIMIT)


func _move(delta: float) -> void:
	var speed := (AIM_SPEED if intent.aim else RUN_SPEED) * weapon.stats.move_speed
	var wanted := global_basis * Vector3(intent.move.x, 0.0, intent.move.y) * speed
	var flat := Vector3(velocity.x, 0.0, velocity.z).move_toward(wanted, ACCELERATION * delta)
	velocity = Vector3(flat.x, velocity.y, flat.z)
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


func _blend_camera(delta: float) -> void:
	var weight := 1.0 - exp(-CAMERA_BLEND_SPEED * delta)
	_camera.fov = lerpf(_camera.fov, weapon.stats.aim_fov if intent.aim else HIP_FOV, weight)
	_arm.spring_length = lerpf(
		_arm.spring_length, AIM_CAMERA_DISTANCE if intent.aim else HIP_CAMERA_DISTANCE, weight
	)


## The crosshair picks the target, then the muzzle must have a clear line to it.
## Without the second ray the player could shoot from behind cover the camera sees over.
func _shoot() -> void:
	var stats := weapon.stats
	var degrees := stats.aim_spread_degrees if intent.aim else stats.hip_spread_degrees
	degrees += stats.move_spread_degrees * minf(velocity.length() / RUN_SPEED, 1.0)
	var hits := 0
	var headshot := false
	for i in stats.pellets:
		var enemy_hit := _fire_pellet(stats, deg_to_rad(degrees))
		hits += 1 if enemy_hit else 0
		headshot = headshot or enemy_hit == Hit.HEAD
	if hits > 0:
		hit_confirmed.emit(headshot)


func _fire_pellet(stats: WeaponStats, spread: float) -> Hit:
	var direction := -_camera.global_basis.z
	direction = direction.rotated(_camera.global_basis.y, randf_range(-spread, spread))
	direction = direction.rotated(_camera.global_basis.x, randf_range(-spread, spread))

	# Start level with the player, so scenery between camera and player is ignored.
	var start := _camera.global_position + direction * _arm.get_hit_length()
	var end := start + direction * stats.max_range
	var sight := _raycast(start, end)
	var target: Vector3 = sight.position if sight else end

	# The carry pose is only for show; shots always leave from the aimed position.
	var origin := _pivot.to_global(_hand_rest) - _pivot.global_basis.z * _muzzle_length
	var past_target := target + origin.direction_to(target) * 0.2
	var hit := _raycast(origin, past_target)
	Tracer.spawn(get_parent(), origin, hit.position if hit else target, Color(1.0, 0.9, 0.5))
	if not hit or not hit.collider is Enemy:
		return Hit.NONE
	var enemy: Enemy = hit.collider
	var headshot := enemy.is_head(hit.position)
	var damage := stats.damage * pow(stats.range_modifier, origin.distance_to(hit.position) / 10.0)
	enemy.health.take_damage(damage * (stats.headshot_multiplier if headshot else 1.0))
	return Hit.HEAD if headshot else Hit.BODY


func _apply_kick() -> void:
	var degrees := weapon.next_kick()
	var kick := Vector2(deg_to_rad(degrees.x), deg_to_rad(degrees.y))
	rotate_y(-kick.x)
	_pivot.rotation.x = minf(_pivot.rotation.x + kick.y, PITCH_LIMIT)
	_kick += kick
	_hand.rotation = Vector3.ZERO
	_hand.position = _hand_rest + Vector3(0, 0, 0.05)


func _settle_recoil(delta: float) -> void:
	if weapon.seconds_since_shot() < RECOIL_SETTLE_DELAY:
		return
	var step := _kick * (1.0 - exp(-RECOIL_SETTLE_SPEED * delta))
	rotate_y(step.x)
	_pivot.rotation.x -= step.y
	_kick -= step


func _pose_gun(delta: float) -> void:
	var ready := intent.aim or intent.fire or weapon.seconds_since_shot() < CARRY_AFTER_SECONDS
	var weight := 1.0 - exp(-POSE_BLEND_SPEED * delta)
	_hand.rotation = _hand.rotation.lerp(Vector3.ZERO if ready else CARRY_ROTATION, weight)
	_hand.position = _hand.position.lerp(_hand_rest if ready else CARRY_POSITION, weight)


func _on_loadout_changed() -> void:
	_refresh_weapons()
	var held := weapon.stats.id
	var new_primary := _loadout.primary != _shown_primary
	_hold(_loadout.primary if new_primary else held)


## Gives every owned gun its upgraded stats, keeping the ammo it already has.
func _refresh_weapons() -> void:
	for base in WeaponCatalog.ALL:
		if not _loadout.owns(base.id):
			continue
		var stats := Upgrades.apply(base, _loadout.levels(base.id))
		if _weapons.has(base.id):
			_weapons[base.id].stats = stats
		else:
			_weapons[base.id] = WeaponState.new(stats)


## Puts one gun in hand and shows the other: a primary on the back, the sidearm on the hip.
func _hold(id: StringName) -> void:
	if weapon and weapon.stats.id != id:
		weapon.holster()
		_equip_left = EQUIP_SECONDS
		_kick = Vector2.ZERO
	weapon = _weapons[id]
	_shown_primary = _loadout.primary
	var holding_sidearm := id == WeaponCatalog.SIDEARM
	var held := _show_gun(_hand, id)
	_muzzle_length = held.profile().end.x * GUN_SCALE
	_show_gun(_back, _loadout.primary if holding_sidearm else Loadout.NO_PRIMARY)
	_show_gun(_hip, Loadout.NO_PRIMARY if holding_sidearm else WeaponCatalog.SIDEARM)
	weapon_changed.emit()


func _show_gun(slot: Node3D, id: StringName) -> GunModel:
	for old in slot.get_children():
		old.queue_free()
	if not id:
		return null
	var model: GunModel = WeaponCatalog.find(id).model.instantiate()
	model.fit(_loadout.levels(id))
	model.scale = Vector3.ONE * GUN_SCALE
	slot.add_child(model)
	return model


func _raycast(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK | ENEMY_MASK, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query)
