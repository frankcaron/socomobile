class_name Health
extends RefCounted
## Hit points for anything that can die.

signal changed(current: float, maximum: float)
signal died

var maximum: float
var current: float


func _init(max_health: float) -> void:
	maximum = max_health
	current = max_health


func is_dead() -> bool:
	return current <= 0.0


func take_damage(amount: float) -> void:
	if is_dead() or amount <= 0.0:
		return
	current = maxf(current - amount, 0.0)
	changed.emit(current, maximum)
	if is_dead():
		died.emit()


func heal_full() -> void:
	if is_dead():
		return
	current = maximum
	changed.emit(current, maximum)
