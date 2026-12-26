class_name GunIcon
extends Control
## Draws a gun's side profile, with its fitted upgrades, scaled to fill the control.

const LIGHT := Color(0.95, 0.94, 0.9)
const SHADE := Color(0.5, 0.52, 0.52)
const PADDING := 6.0

var _outlines: Array[PackedVector2Array] = []
var _colors: Array[Color] = []
var _bounds := Rect2()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_gun(stats: WeaponStats, levels: Dictionary) -> void:
	var model: GunModel = stats.model.instantiate()
	model.fit(levels)
	_outlines.clear()
	_colors.clear()
	for part in model.parts():
		if part.is_fitted(levels):
			_outlines.append(part.outline)
			_colors.append(_icon_color(part.color))
	_bounds = model.profile()
	model.free()
	queue_redraw()


func _draw() -> void:
	if _outlines.is_empty():
		return
	var room := size - Vector2.ONE * PADDING * 2.0
	var fit_scale := minf(room.x / _bounds.size.x, room.y / _bounds.size.y)
	# Screen y points down.
	var center := _bounds.get_center()
	var to_screen := Transform2D(Vector2(fit_scale, 0), Vector2(0, -fit_scale), size / 2.0)
	to_screen = to_screen.translated_local(-center)
	for i in _outlines.size():
		draw_colored_polygon(to_screen * _outlines[i], _colors[i])


## Saturated paint (wood, green, gold) keeps its hue; plain metal becomes light grey.
static func _icon_color(color: Color) -> Color:
	var base := SHADE.lerp(LIGHT, clampf(color.v * 3.0, 0.0, 1.0))
	if color.s < 0.3:
		return base
	return Color.from_hsv(color.h, color.s * 0.75, maxf(color.v, 0.72))
