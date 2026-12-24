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
const ROW_WIDTH := 164.0
## Options side by side need a screen this wide, in game pixels.
const WIDE := 300.0
const NARROW_ROW_WIDTH := 146.0
const LANGUAGE_NAMES := {"en": "ENGLISH", "pt_BR": "PORTUGUÊS"}

var _guard := 0.0
var _body_text := Callable()
var _showing_help := false
var _is_short := false
var _can_go_back := false

@onready var _title: Label = %Title
@onready var _body: Label = %Body
@onready var _version: TinyText = %Version
@onready var _main_button: Button = %MainButton
@onready var _options: GridContainer = %Options
@onready var _name: OptionRow = %Name
@onready var _name_entry: NameEntry = %NameEntry
@onready var _board: OptionRow = %Board
@onready var _board_screen: BoardScreen = %BoardScreen
@onready var _language: OptionRow = %Language
@onready var _rate: OptionRow = %Rate
@onready var _fullscreen: OptionRow = %Fullscreen


func _ready() -> void:
	# The test site adds the commit, see .github/workflows/web.yml.
	_version.text = "V" + str(ProjectSettings.get_setting("application/config/version")).to_upper()
	_main_button.pressed.connect(_confirm)
	_name.pressed.connect(_ask_name)
	_name_entry.chosen.connect(Online.choose_name)
	_name_entry.closed.connect(_on_name_entry_closed)
	_board.pressed.connect(_show_board)
	_board_screen.closed.connect(_on_board_closed)
	Online.changed.connect(_refresh)
	_language.pressed.connect(Settings.switch_language)
	_rate.pressed.connect(_switch_rate)
	_fullscreen.pressed.connect(_use_fullscreen)
	ScreenFit.changed.connect(_refresh)


## `body` returns the text in the current language, and runs again when that or the leaderboard
## changes. `is_short` leaves the preferences out, to make room for a longer body.
## `can_go_back` lets the back button do the same as the main one.
func open(title: String, body: Callable, action: String, is_short := false,
		can_go_back := false) -> void:
	_is_short = is_short
	_can_go_back = can_go_back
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
	if not visible or _name_entry.visible or _board_screen.visible:
		return
	if _guard > 0.0:
		if event.is_pressed():
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause") or _can_go_back and event.is_action_pressed("ui_cancel"):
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
	_name.show_value(Online.player_name if not Online.player_name.is_empty() else tr("CHOOSE"))
	_language.show_value(LANGUAGE_NAMES[Settings.language])
	_rate.show_value("%d HZ" % Settings.tick_rate)
	if Fullscreen.support == Fullscreen.Support.INSTALL_ONLY:
		_fullscreen.show_value("HOW?")
	_arrange_options()
	var width := _title.get_theme_font("font").get_string_size(
			tr(_title.text), HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE).x
	var fits := width < get_viewport().get_visible_rect().size.x - 8.0
	_title.add_theme_font_size_override("font_size", TITLE_SIZE if fits else SMALL_TITLE_SIZE)


func _arrange_options() -> void:
	_name.visible = Online.is_enabled()
	_board.visible = Online.is_enabled()
	_language.visible = not _is_short
	_rate.visible = not _is_short
	_fullscreen.visible = not _is_short and Fullscreen.support != Fullscreen.Support.ALWAYS_ON
	var rows := _options.get_children().filter(func(row: Control) -> bool: return row.visible)
	var is_wide := (rows.size() > 3 or _is_short) and get_viewport().get_visible_rect().size.x >= WIDE
	_options.columns = 2 if is_wide else 1
	for row: Control in rows:
		row.custom_minimum_size.x = NARROW_ROW_WIDTH if is_wide else ROW_WIDTH
	# With two columns, Godot would go down to the second one.
	_main_button.focus_neighbor_bottom = _main_button.get_path_to(rows[0]) if not rows.is_empty() else ^""


func _ask_name() -> void:
	%Column.hide()
	_name_entry.open(Online.player_name)


func _on_name_entry_closed() -> void:
	%Column.show()
	_refresh()
	# After naming oneself, the next press plays instead of asking again.
	_main_button.grab_focus()


func _show_board() -> void:
	%Column.hide()
	_board_screen.open()


func _on_board_closed() -> void:
	%Column.show()
	_board.grab_focus()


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
