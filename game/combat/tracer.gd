class_name Tracer
extends MeshInstance3D
## A short-lived streak showing where a shot went.

const LIFETIME := 0.07


static func spawn(parent: Node, from: Vector3, to: Vector3, color: Color) -> void:
	var length := from.distance_to(to)
	if length < 0.1:
		return
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	var box := BoxMesh.new()
	box.size = Vector3(0.03, 0.03, length)
	box.material = material
	var tracer := Tracer.new()
	tracer.mesh = box
	tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tracer.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(tracer)
	tracer.global_position = (from + to) / 2.0
	var direction := (to - from) / length
	tracer.basis = Basis.looking_at(direction, Vector3.RIGHT if absf(direction.y) > 0.99 else Vector3.UP)


func _ready() -> void:
	get_tree().create_timer(LIFETIME, false).timeout.connect(queue_free)
