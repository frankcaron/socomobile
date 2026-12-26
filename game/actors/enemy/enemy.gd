class_name Enemy
extends CharacterBody3D
## Advances until it can see the player in range, then holds and fires.

const WORLD_MASK := 1
const EYE_HEIGHT := 1.5
const HEAD_HEIGHT := 1.45
const REPATH_SECONDS := 0.4
const TURN_SPEED := 8.0

@export var stats: EnemyStats

var target: Player
var health_multiplier := 1.0
var health: Health

var _until_shot := 0.0
var _until_repath := 0.0
var _was_engaged := false

@onready var _agent: NavigationAgent3D = $Agent
@onready var _muzzle: Node3D = $Gun/Muzzle


func _ready() -> void:
	health = Health.new(stats.max_health * health_multiplier)
	health.died.connect(queue_free)
	# Stagger pathfinding so a full wave never repaths on the same frame.
	_until_repath = randf_range(0.0, REPATH_SECONDS)


func _physics_process(delta: float) -> void:
	if health.is_dead():
		return
	var engaged := not target.health.is_dead() and _can_engage()
	if engaged and not _was_engaged:
		_until_shot = stats.reaction_seconds
	_was_engaged = engaged

	var direction := Vector3.ZERO
	if engaged:
		_face(target.global_position, delta)
		_until_shot -= delta
		if _until_shot <= 0.0:
			_until_shot = stats.fire_interval
			_shoot()
	elif not target.health.is_dead():
		direction = _path_direction(delta)
		_face(global_position + direction, delta)

	velocity.x = direction.x * stats.move_speed
	velocity.z = direction.z * stats.move_speed
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


func is_head(point: Vector3) -> bool:
	return point.y - global_position.y >= HEAD_HEIGHT


func _can_engage() -> bool:
	var eye := global_position + Vector3.UP * EYE_HEIGHT
	var chest := target.chest_position()
	if eye.distance_to(chest) > stats.attack_range:
		return false
	var query := PhysicsRayQueryParameters3D.create(eye, chest, WORLD_MASK)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _path_direction(delta: float) -> Vector3:
	_until_repath -= delta
	if _until_repath <= 0.0:
		_until_repath = REPATH_SECONDS
		_agent.target_position = target.global_position
	if _agent.is_navigation_finished():
		return Vector3.ZERO
	var step := _agent.get_next_path_position() - global_position
	step.y = 0.0
	return step.normalized()


func _face(point: Vector3, delta: float) -> void:
	var flat := Vector3(point.x - global_position.x, 0.0, point.z - global_position.z)
	if flat.length_squared() < 0.01:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-flat.x, -flat.z), minf(TURN_SPEED * delta, 1.0))


func _shoot() -> void:
	var moving := target.velocity.length() > 1.0
	var chance := stats.hit_chance * (stats.moving_target_factor if moving else 1.0)
	var aim_point := target.chest_position()
	if randf() < chance:
		target.health.take_damage(stats.damage)
	else:
		# Near misses pass beside the player so they read as misses.
		aim_point += global_basis.x * (0.8 if randf() < 0.5 else -0.8)
	Tracer.spawn(get_parent(), _muzzle.global_position, aim_point, Color(1.0, 0.4, 0.3))
