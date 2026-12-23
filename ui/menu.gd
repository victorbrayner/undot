class_name Menu
extends CanvasLayer
## One screen for the title, pause and game over. Tap, click or press a key to go on.

signal confirmed

## Ignores input right after opening, so a thumb still fighting does not skip it.
const GUARD_TIME := 0.5

var _guard := 0.0

@onready var _title: Label = %Title
@onready var _body: Label = %Body
@onready var _prompt: Label = %Prompt
@onready var _rate_selector: Control = %RateSelector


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
	if event.is_action_pressed("switch_rate"):
		_switch_rate()
		return
	var touched: bool = event is InputEventScreenTouch and event.pressed
	var clicked: bool = event is InputEventMouseButton and event.pressed \
			and event.device != InputEvent.DEVICE_ID_EMULATION
	if (touched or clicked) and _rate_selector.get_global_rect().has_point(event.position):
		_switch_rate()
	elif touched or clicked or event.is_action_pressed("confirm") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		hide()
		confirmed.emit()


func _switch_rate() -> void:
	get_viewport().set_input_as_handled()
	Settings.switch_tick_rate()
