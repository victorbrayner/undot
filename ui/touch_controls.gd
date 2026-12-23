extends CanvasLayer
## Twin virtual joysticks. They feed the move_* and aim_* input actions,
## so the player never needs to know they exist.

## The joysticks also react to the mouse, so they are hidden without a touchscreen
## to keep them from competing with click-to-fire. Enable to preview them on desktop.
@export var show_without_touchscreen := false


func _ready() -> void:
	visible = show_without_touchscreen or DisplayServer.is_touchscreen_available()
