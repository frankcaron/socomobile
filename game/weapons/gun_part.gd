@tool
class_name GunPart
extends MeshInstance3D
## One piece of a gun: a side-profile outline given thickness and bevelled edges.
## GunIcon draws the same outline, so a gun's icon always matches its model.

const ALWAYS := -1

## Side profile in metres. x points toward the muzzle, y up. The pistol grip is near the origin.
@export var outline := PackedVector2Array():
	set(value):
		outline = value
		_queue_rebuild()
@export var width := 0.04:
	set(value):
		width = value
		_queue_rebuild()
@export var bevel := 0.004:
	set(value):
		bevel = value
		_queue_rebuild()
@export var color := Color(0.13, 0.14, 0.15):
	set(value):
		color = value
		_queue_rebuild()

## An Upgrades.Track that controls this part, or ALWAYS.
@export var track := ALWAYS
## Shown from this level of the track.
@export var min_level := 1
## Reverses the rule: a stock part that the upgrade replaces.
@export var stock_only := false


func _ready() -> void:
	_rebuild()


## Keeps the generated mesh out of saved scenes.
func _validate_property(property: Dictionary) -> void:
	if property.name == "mesh":
		property.usage = PROPERTY_USAGE_NONE


func is_fitted(levels: Dictionary) -> bool:
	if track == ALWAYS:
		return true
	return (int(levels.get(track, 0)) >= min_level) != stock_only


func _queue_rebuild() -> void:
	if is_node_ready():
		_rebuild()


func _rebuild() -> void:
	if outline.size() < 3:
		mesh = null
		return
	var points := outline.duplicate()
	if _signed_area(points) < 0.0:
		points.reverse()
	var edge := minf(bevel, width * 0.45)
	var inner := _inset(points, edge)
	var half := width / 2.0

	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		var j := (i + 1) % points.size()
		var along := points[j] - points[i]
		var out := Vector2(along.y, -along.x).normalized()
		_quad(tool, points[i], points[j], half - edge, points[j], points[i], edge - half, out, 0.0)
		for side: float in [1.0, -1.0]:
			_quad(tool, points[i], points[j], side * (half - edge), inner[j], inner[i], side * half, out, side)
	var triangles := Geometry2D.triangulate_polygon(inner)
	for side: float in [1.0, -1.0]:
		for i in range(0, triangles.size(), 3):
			_triangle(
				tool,
				_to_3d(inner[triangles[i]], side * half),
				_to_3d(inner[triangles[i + 1]], side * half),
				_to_3d(inner[triangles[i + 2]], side * half),
				Vector3(side, 0, 0)
			)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.25
	material.roughness = 0.55
	tool.set_material(material)
	mesh = tool.commit()


## Profile x becomes forward (-z); thickness runs along x.
static func _to_3d(point: Vector2, across: float) -> Vector3:
	return Vector3(across, point.y, -point.x)


static func _quad(
	tool: SurfaceTool, a: Vector2, b: Vector2, across_ab: float, c: Vector2, d: Vector2,
	across_cd: float, out: Vector2, side: float
) -> void:
	var normal := (_to_3d(out, 0.0) + Vector3(side, 0, 0)).normalized()
	var a3 := _to_3d(a, across_ab)
	var c3 := _to_3d(c, across_cd)
	_triangle(tool, a3, _to_3d(b, across_ab), c3, normal)
	_triangle(tool, a3, c3, _to_3d(d, across_cd), normal)


## Godot's front faces wind clockwise, so flip any triangle that would face inward.
static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	var flip := (b - a).cross(c - a).dot(normal) > 0.0
	for vertex: Vector3 in ([a, c, b] if flip else [a, b, c]):
		tool.set_normal(normal)
		tool.add_vertex(vertex)


static func _signed_area(points: PackedVector2Array) -> float:
	var area := 0.0
	for i in points.size():
		area += points[i].cross(points[(i + 1) % points.size()])
	return area


## Moves every edge of a counter-clockwise outline inward, keeping the number of points.
static func _inset(points: PackedVector2Array, amount: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in points.size():
		var before := (points[i] - points[i - 1]).normalized()
		var after := (points[(i + 1) % points.size()] - points[i]).normalized()
		var normal_before := Vector2(-before.y, before.x)
		var normal_after := Vector2(-after.y, after.x)
		var miter := (normal_before + normal_after).normalized()
		result.append(points[i] + miter * amount / maxf(miter.dot(normal_after), 0.5))
	return result
