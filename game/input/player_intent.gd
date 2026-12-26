class_name PlayerIntent
extends RefCounted
## What the player wants to do this frame. Touch, keyboard and test bots write it; Player reads it.

## x is right, y is back. Length is at most 1.
var move := Vector2.ZERO
var fire := false
var aim := false

var _look := Vector2.ZERO
var _reload := false
var _swap := false


## Radians. Positive x turns right, positive y looks down.
func add_look(delta: Vector2) -> void:
	_look += delta


func consume_look() -> Vector2:
	var result := _look
	_look = Vector2.ZERO
	return result


func request_reload() -> void:
	_reload = true


func consume_reload() -> bool:
	var result := _reload
	_reload = false
	return result


func request_swap() -> void:
	_swap = true


func consume_swap() -> bool:
	var result := _swap
	_swap = false
	return result


func clear() -> void:
	move = Vector2.ZERO
	fire = false
	aim = false
	_look = Vector2.ZERO
	_reload = false
	_swap = false
