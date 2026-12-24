extends Control
## The score multiplier and how close the next one is.

const COLORS: Array[Color] = [
	Color("8f8b7d"), Color("d8cd9c"), Color("c9a35c"), Color("bd8246"), Color("b5573f"),
]
const BAR := Rect2(4, 3, 24, 3)

var _multiplier := 1
var _progress := 0.0

@onready var _label: Label = $Label


func show_combo(multiplier: int, progress: float) -> void:
	_multiplier = multiplier
	_progress = clampf(progress, 0.0, 1.0)
	_label.text = "X%d" % multiplier
	_label.modulate = COLORS[multiplier - 1]
	visible = multiplier > 1 or progress > 0.0
	queue_redraw()


func _draw() -> void:
	draw_rect(BAR.grow(1.0), PixelDisc.OUTLINE)
	var filled := Vector2(roundf(BAR.size.x * _progress), BAR.size.y)
	draw_rect(Rect2(BAR.position, filled), COLORS[_multiplier - 1])
