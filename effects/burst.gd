class_name Burst
extends Node2D
## A handful of pixels flying apart. Purely visual.

const DURATION := 0.35

var color := Color.WHITE
var amount := 8
var power := 60.0

var _age := 0.0
var _velocities: Array[Vector2] = []


func _ready() -> void:
	for i in amount:
		_velocities.append(Vector2.from_angle(randf() * TAU) * randf_range(0.3, 1.0) * power)


func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION:
		queue_free()
	queue_redraw()


func _draw() -> void:
	# Distance traveled under constant braking, so pixels start fast and settle.
	var travel := _age * (1.0 - _age / DURATION * 0.5)
	var side := 2.0 if _age < DURATION * 0.5 else 1.0
	for velocity in _velocities:
		draw_rect(Rect2((velocity * travel).round(), Vector2.ONE * side), color)
