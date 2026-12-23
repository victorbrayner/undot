extends Node
## Autoload. Full screen on every platform, as far as each one allows.

enum Support {
	TOGGLE,  ## Can be switched from inside the game.
	INSTALL_ONLY,  ## iPhone: Safari has no full screen for pages, only for installed ones.
	ALWAYS_ON,  ## Already installed, so there is nothing to switch.
}

const INSTALLED_JS := """navigator.standalone === true
	|| matchMedia('(display-mode: standalone)').matches
	|| matchMedia('(display-mode: fullscreen)').matches"""
const ALLOWED_JS := "!!(document.fullscreenEnabled || document.webkitFullscreenEnabled)"

var support := Support.TOGGLE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		if JavaScriptBridge.eval(INSTALLED_JS):
			support = Support.ALWAYS_ON
		elif not JavaScriptBridge.eval(ALLOWED_JS):
			support = Support.INSTALL_ONLY


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("fullscreen"):
		get_viewport().set_input_as_handled()
		toggle()


func is_on() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


func toggle() -> void:
	if support == Support.TOGGLE:
		DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_WINDOWED if is_on() else DisplayServer.WINDOW_MODE_FULLSCREEN)
