extends CanvasLayer
## Twin virtual joysticks. They feed the move_* and aim_* input actions,
## so the player never needs to know they exist.
##
## Visible only while the player is using touch: they also react to the mouse,
## and would otherwise compete with click-to-fire on desktop.

const STICK_THRESHOLD := 0.3

var _fingers := {}


func _ready() -> void:
	visible = DisplayServer.is_touchscreen_available()


func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch:
		if touch.pressed:
			_fingers[touch.index] = true
			visible = true
		else:
			_fingers.erase(touch.index)
	elif _fingers.is_empty():
		if _is_other_device(event):
			visible = false
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		# VirtualJoystick follows mouse motion even while a finger is holding it, so on
		# touch laptops the cursor would hijack the stick. Drop real mouse events then.
		get_viewport().set_input_as_handled()


func _is_other_device(event: InputEvent) -> bool:
	var stick := event as InputEventJoypadMotion
	if stick:
		return absf(stick.axis_value) > STICK_THRESHOLD
	if event is InputEventMouseButton:
		return event.device != InputEvent.DEVICE_ID_EMULATION
	return event is InputEventKey or event is InputEventJoypadButton
