class_name Menu
extends CanvasLayer
## One screen for the title, pause and game over: a main button, then the options.
##
## Made of real buttons, so touch, mouse, keyboard and gamepad all work the same way.

signal confirmed

## Ignores input right after opening, so a thumb still fighting does not press anything.
const GUARD_TIME := 0.5
const TITLE_SIZE := 27
## For titles that do not fit a phone held upright.
const SMALL_TITLE_SIZE := 18
const LANGUAGE_NAMES := {"en": "ENGLISH", "pt_BR": "PORTUGUÊS"}

var _guard := 0.0
var _body_text := Callable()
var _showing_help := false

@onready var _title: Label = %Title
@onready var _body: Label = %Body
@onready var _version: Label = %Version
@onready var _main_button: Button = %MainButton
@onready var _language: OptionRow = %Language
@onready var _rate: OptionRow = %Rate
@onready var _fullscreen: OptionRow = %Fullscreen


func _ready() -> void:
	# The test site adds the commit, see .github/workflows/web.yml.
	_version.text = "V" + str(ProjectSettings.get_setting("application/config/version")).to_upper()
	_main_button.pressed.connect(_confirm)
	_language.pressed.connect(Settings.switch_language)
	_rate.pressed.connect(_switch_rate)
	_fullscreen.pressed.connect(_use_fullscreen)
	_fullscreen.visible = Fullscreen.support != Fullscreen.Support.ALWAYS_ON
	ScreenFit.changed.connect(_refresh)


## `body` returns the text in the current language, and runs again when that changes.
func open(title: String, body: Callable, action: String) -> void:
	_title.text = title
	_body_text = body
	_main_button.text = action
	_showing_help = false
	_guard = GUARD_TIME
	show()
	_refresh()
	_main_button.grab_focus()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func _process(delta: float) -> void:
	_guard -= delta
	if visible and Fullscreen.support == Fullscreen.Support.TOGGLE:
		_fullscreen.show_value("ON" if Fullscreen.is_on() else "OFF")


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _guard > 0.0:
		if event.is_pressed():
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_confirm()


func _confirm() -> void:
	hide()
	confirmed.emit()


func _refresh() -> void:
	if not _body_text.is_valid():
		return
	_body.text = _install_help() if _showing_help else _body_text.call()
	_body.visible = not _body.text.is_empty()
	_language.show_value(LANGUAGE_NAMES[Settings.language])
	_rate.show_value("%d HZ" % Settings.tick_rate)
	if Fullscreen.support == Fullscreen.Support.INSTALL_ONLY:
		_fullscreen.show_value("HOW?")
	var width := _title.get_theme_font("font").get_string_size(
			tr(_title.text), HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE).x
	var fits := width < get_viewport().get_visible_rect().size.x - 8.0
	_title.add_theme_font_size_override("font_size", TITLE_SIZE if fits else SMALL_TITLE_SIZE)


func _switch_rate() -> void:
	Settings.switch_tick_rate()
	_refresh()


func _use_fullscreen() -> void:
	if Fullscreen.support == Fullscreen.Support.INSTALL_ONLY:
		_showing_help = not _showing_help
		_refresh()
	else:
		Fullscreen.toggle()


func _install_help() -> String:
	return "\n".join([
		tr("IN SAFARI, TAP SHARE,"), tr("THEN ADD TO HOME SCREEN."), tr("OPEN UNDOT FROM THERE."),
	])
