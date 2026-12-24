extends Control
## Two bars in the arena corner, with a touch area much larger than the drawing.
##
## Reads touches directly instead of being a Button: Buttons only see the first finger,
## and here both thumbs are usually busy. It sits after the joysticks in the tree, so it
## gets each touch before they do.

signal pressed

const ICON_POSITION := Vector2(24, 31)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var touched: bool = event is InputEventScreenTouch and event.pressed
	var clicked: bool = event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION
	if (touched or clicked) and get_global_rect().has_point(event.position):
		get_viewport().set_input_as_handled()
		pressed.emit()


func _draw() -> void:
	for x: float in [0.0, 4.0]:
		var bar := Rect2(ICON_POSITION + Vector2(x, 0), Vector2(2, 7))
		draw_rect(Rect2(bar.position + Vector2.ONE, bar.size), Color("141617cc"))
		draw_rect(bar, Color("c9c3b0"))
