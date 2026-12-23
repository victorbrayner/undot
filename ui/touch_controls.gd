extends CanvasLayer
## Twin virtual joysticks. They feed the move_* and aim_* input actions,
## so the player never needs to know they exist.

## The joysticks also react to the mouse, so they are hidden without a touchscreen
## to keep them from competing with click-to-fire. Enable to preview them on desktop.
@export var show_without_touchscreen := false

var _fingers := {}


func _ready() -> void:
	visible = show_without_touchscreen or DisplayServer.is_touchscreen_available()


## VirtualJoystick follows mouse motion even while a finger is holding it, so on
## touch laptops the cursor would hijack the stick. Drop real mouse events then.
func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch:
		if touch.pressed:
			_fingers[touch.index] = true
		else:
			_fingers.erase(touch.index)
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION \
			and not _fingers.is_empty():
		get_viewport().set_input_as_handled()
