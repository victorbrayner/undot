class_name MenuOptions
extends Control
## The bottom row of the menu: simulation rate and full screen, lit when active.

signal install_help_requested

const LIT := Color("86b4c2")
const DIM := Color("6b6a64")

var _pressed_fullscreen := false


func _ready() -> void:
	%Hint.visible = not DisplayServer.is_touchscreen_available()
	%Fullscreen.visible = Fullscreen.support != Fullscreen.Support.ALWAYS_ON
	if not %Fullscreen.visible:
		%Rates.position.x = (size.x - %Rates.size.x) / 2.0


func _process(_delta: float) -> void:
	_light(%Rate60, Settings.tick_rate == 60)
	_light(%Rate120, Settings.tick_rate == 120)
	_light(%Fullscreen, Fullscreen.is_on())


## Returns whether the event was meant for one of the options.
func handle(event: InputEvent) -> bool:
	if event.is_action_pressed("switch_rate"):
		Settings.switch_tick_rate()
		return true
	var touch := event as InputEventScreenTouch
	var click := event as InputEventMouseButton
	if touch == null and (click == null or click.device == InputEvent.DEVICE_ID_EMULATION):
		return false
	var pressed: bool = event.pressed
	if %Rates.get_global_rect().has_point(event.position):
		if pressed:
			Settings.switch_tick_rate()
		return true
	if %Fullscreen.visible and %Fullscreen.get_global_rect().has_point(event.position):
		# Browsers only allow full screen when a touch ends, not when it starts.
		if not pressed and _pressed_fullscreen:
			_use_fullscreen()
		_pressed_fullscreen = pressed
		return true
	return false


func _use_fullscreen() -> void:
	if Fullscreen.support == Fullscreen.Support.INSTALL_ONLY:
		install_help_requested.emit()
	else:
		Fullscreen.toggle()


func _light(label: Label, on: bool) -> void:
	label.add_theme_color_override("font_color", LIT if on else DIM)
