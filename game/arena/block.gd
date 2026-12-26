@tool
class_name Block
extends StaticBody3D
## Greybox building piece. Set its size in the inspector; its origin is the centre of its base.

@export var size := Vector3.ONE:
	set(value):
		size = value
		_rebuild()
@export var color := Color(0.5, 0.5, 0.48):
	set(value):
		color = value
		_rebuild()

var _mesh := MeshInstance3D.new()
var _shape := CollisionShape3D.new()


func _init() -> void:
	collision_layer = 1
	collision_mask = 0
	add_child(_mesh, false, Node.INTERNAL_MODE_FRONT)
	add_child(_shape)
	_rebuild()


func _rebuild() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	_mesh.mesh = box
	_mesh.position.y = size.y / 2.0
	var shape := BoxShape3D.new()
	shape.size = size
	_shape.shape = shape
	_shape.position.y = size.y / 2.0
