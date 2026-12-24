class_name Menu
extends CanvasLayer
## One screen for the title, pause and game over. Tap, click or press a key to go on.

signal confirmed

## Ignores input right after opening, so a thumb still fighting does not skip it.
const GUARD_TIME := 0.5
const INSTALL_HELP := "IN SAFARI, TAP SHARE,\nTHEN ADD TO HOME SCREEN.\nOPEN UNDOT FROM THERE."

var _guard := 0.0

@onready var _title: Label = %Title
@onready var _body: Label = %Body
@onready var _prompt: Label = %Prompt
@onready var _options: MenuOptions = %Options


func _ready() -> void:
	_options.install_help_requested.connect(_show_install_help)


func open(title: String, body: String, prompt: String) -> void:
	_title.text = title
	_body.text = body
	_prompt.text = prompt
	_guard = GUARD_TIME
	show()


func _process(delta: float) -> void:
	_guard -= delta
	_prompt.visible = _guard <= 0.0 and Time.get_ticks_msec() % 1000 < 650


func _input(event: InputEvent) -> void:
	if not visible or _guard > 0.0:
		return
	if _options.handle(event):
		get_viewport().set_input_as_handled()
		return
	var touched: bool = event is InputEventScreenTouch and event.pressed
	var clicked: bool = event is InputEventMouseButton and event.pressed \
			and event.device != InputEvent.DEVICE_ID_EMULATION
	if touched or clicked or event.is_action_pressed("confirm") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		hide()
		confirmed.emit()


func _show_install_help() -> void:
	_body.text = INSTALL_HELP
