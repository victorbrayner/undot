extends CanvasLayer
## Twin virtual joysticks. They feed the move_* and aim_* input actions,
## so the player never needs to know they exist.
##
## Visible only while the player is using touch: they also react to the mouse,
## and would otherwise compete with click-to-fire on desktop.

const STICK_THRESHOLD := 0.3

const ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down",
	&"aim_left", &"aim_right", &"aim_up", &"aim_down",
]

## Turned off while a menu is open, so its buttons get the touches.
var enabled := true:
	set(value):
		if enabled and not value and visible:
			for action in ACTIONS:
				Input.action_release(action)
		enabled = value
		_update_visibility()

var _fingers := {}
var _in_use := false


func _ready() -> void:
	_in_use = DisplayServer.is_touchscreen_available()
	_update_visibility()


func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch:
		if touch.pressed:
			_fingers[touch.index] = true
			_in_use = true
			_update_visibility()
		else:
			_fingers.erase(touch.index)
	elif _fingers.is_empty():
		if _is_other_device(event):
			_in_use = false
			_update_visibility()
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		# VirtualJoystick follows mouse motion even while a finger is holding it, so on
		# touch laptops the cursor would hijack the stick. Drop real mouse events then.
		get_viewport().set_input_as_handled()


func _update_visibility() -> void:
	visible = enabled and _in_use


func _is_other_device(event: InputEvent) -> bool:
	var stick := event as InputEventJoypadMotion
	if stick:
		return absf(stick.axis_value) > STICK_THRESHOLD
	if event is InputEventMouseButton:
		return event.device != InputEvent.DEVICE_ID_EMULATION
	return event is InputEventKey or event is InputEventJoypadButton
