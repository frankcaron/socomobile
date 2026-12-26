class_name GunModel
extends Node3D
## A gun assembled from GunPart children.

var _levels := {}


func fit(levels: Dictionary) -> void:
	_levels = levels.duplicate()
	for part in parts():
		part.visible = part.is_fitted(_levels)


func parts() -> Array[GunPart]:
	var result: Array[GunPart] = []
	for child in get_children():
		if child is GunPart:
			result.append(child)
	return result


## Side-profile extent of the fitted parts, in metres.
func profile() -> Rect2:
	var bounds := Rect2()
	var started := false
	for part in parts():
		if not part.is_fitted(_levels):
			continue
		for point in part.outline:
			if started:
				bounds = bounds.expand(point)
			else:
				bounds = Rect2(point, Vector2.ZERO)
				started = true
	return bounds
