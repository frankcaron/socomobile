class_name Arena
extends NavigationRegion3D
## A playable map: scenery, one player start and enemy spawn points.
## The navmesh is baked on load so moving a Block never needs a manual rebake.


func _ready() -> void:
	bake_navigation_mesh(false)


func player_start() -> Transform3D:
	return ($PlayerStart as Node3D).global_transform


func enemy_spawn_points() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for marker: Node3D in $EnemySpawns.get_children():
		points.append(marker.global_position)
	return points
