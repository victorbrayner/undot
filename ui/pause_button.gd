extends Button
## Two bars in the corner, with a touch area much larger than the drawing.


func _draw() -> void:
	var origin := Vector2(size.x - 16.0, 10.0)
	for x: float in [0.0, 4.0]:
		draw_rect(Rect2(origin + Vector2(x, 0) + Vector2.ONE, Vector2(2, 7)), Color("141617cc"))
		draw_rect(Rect2(origin + Vector2(x, 0), Vector2(2, 7)), Color("c9c3b0"))
