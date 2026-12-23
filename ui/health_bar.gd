extends Control
## Health as a plain bar. A paler strip lingers to show what the last hit took.

const DRAIN_PER_SECOND := 0.5

var ratio := 1.0

var _trail := 1.0


func set_health(health: float, max_health: float) -> void:
	ratio = health / max_health
	_trail = maxf(_trail, ratio)
	queue_redraw()


func _process(delta: float) -> void:
	if _trail > ratio:
		_trail = maxf(_trail - DRAIN_PER_SECOND * delta, ratio)
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("141617"))
	var inner := Rect2(Vector2.ZERO, size).grow(-1.0)
	_draw_part(inner, _trail, Color("b9a58c"))
	_draw_part(inner, ratio, Color("94483d"))


func _draw_part(area: Rect2, part: float, color: Color) -> void:
	area.size.x = ceilf(area.size.x * part)
	draw_rect(area, color)
