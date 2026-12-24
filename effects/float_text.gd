class_name FloatText
extends Label
## A word that rises and fades where something happened.

const DURATION := 0.9
const RISE := 14.0
const WIDTH := 80.0

var at := Vector2.ZERO

var _age := 0.0


func _ready() -> void:
	theme = preload("res://ui/theme.tres")
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	size.x = WIDTH
	z_index = 5
	_place()


func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION:
		queue_free()
	_place()


func _place() -> void:
	var progress := _age / DURATION
	position = (at + Vector2(-WIDTH / 2.0, -18.0 - RISE * progress)).round()
	modulate.a = minf(2.0 - 2.0 * progress, 1.0)
