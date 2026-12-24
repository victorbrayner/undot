extends Control
## The score multiplier and how close the next one is.

const COLORS: Array[Color] = [
	Color("8f8b7d"), Color("d8cd9c"), Color("c9a35c"), Color("bd8246"), Color("b5573f"),
]
const BAR := Vector2(24, 2)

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
	var at := Vector2(size.x - BAR.x - 1.0, 11.0)
	draw_rect(Rect2(at - Vector2.ONE, BAR + Vector2.ONE * 2.0), PixelDisc.OUTLINE)
	draw_rect(Rect2(at, Vector2(roundf(BAR.x * _progress), BAR.y)), COLORS[_multiplier - 1])
