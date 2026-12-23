@tool
class_name PixelDisc
extends Node2D
## Pixel-art circle built from horizontal 1px rows, so it stays crisp at 320x180.

const OUTLINE := Color("141617")
const DROP_SHADOW := Color(0, 0, 0, 0.25)

@export_range(1, 32) var radius: int = 5:
	set(value):
		radius = value
		queue_redraw()
@export var color := Color("7d9465"):
	set(value):
		color = value
		queue_redraw()
@export var shade := Color("57694a"):
	set(value):
		shade = value
		queue_redraw()


func _draw() -> void:
	_disc(Vector2i(1, 2), radius + 1, DROP_SHADOW)
	_disc(Vector2i.ZERO, radius + 1, OUTLINE)
	_disc(Vector2i.ZERO, radius, shade)
	_disc(Vector2i(-1, -1), radius - 1, color)


func _disc(center: Vector2i, r: int, fill: Color) -> void:
	for y in range(-r, r + 1):
		var half := int(sqrt((r + 0.4) * (r + 0.4) - y * y))
		draw_rect(Rect2(center.x - half, center.y + y, half * 2 + 1, 1), fill)
