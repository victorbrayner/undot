class_name NameEntry
extends VBoxContainer
## Asks for a name with its own keys: the same on touch, gamepad and mouse, and no need for the
## phone's keyboard, which web games cannot rely on. A real keyboard works too.

signal closed
signal chosen(text: String)

const ROWS: Array[String] = ["1234567890", "QWERTYUIOP", "ASDFGHJKL-", "ZXCVBNM_"]
## Keys touch each other, so no tap falls between them. Their style draws the line that parts them.
const KEY_HEIGHT := 19
const MAX_KEY_WIDTH := 27

var _text := ""
var _keys: Array[Button] = []

@onready var _name: Label = $Name
@onready var _rows: VBoxContainer = $Rows
@onready var _ok: Button = $Actions/Ok


func _ready() -> void:
	for letters in ROWS:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 0)
		_rows.add_child(row)
		for letter in letters:
			var key := Button.new()
			key.text = letter
			key.theme_type_variation = &"Key"
			key.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			key.pressed.connect(_type.bind(letter))
			row.add_child(key)
			_keys.append(key)
	_link_keys()
	$Actions/Space.pressed.connect(_type.bind(" "))
	$Actions/Delete.pressed.connect(_delete)
	$Actions/Cancel.pressed.connect(_close)
	_ok.pressed.connect(_confirm)
	ScreenFit.changed.connect(_fit)


func open(text: String) -> void:
	_text = text
	show()
	_fit()
	_refresh()
	_keys[ROWS[0].length()].grab_focus()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key == null:
		var button := event as InputEventJoypadButton
		if button and button.pressed and _use_button(button.button_index):
			get_viewport().set_input_as_handled()
		return
	if not key.pressed:
		return
	var letter := char(key.unicode).to_upper() if key.unicode > 0 else ""
	if key.keycode == KEY_ESCAPE:
		_close()
	elif key.keycode == KEY_BACKSPACE:
		_delete()
	elif letter == " " or not letter.is_empty() and "".join(ROWS).contains(letter):
		_type(letter)
		# So Enter confirms after typing.
		if not _ok.disabled:
			_ok.grab_focus()
	else:
		return
	get_viewport().set_input_as_handled()


## Shortcuts, as in the keyboards of game consoles. The others move around and press keys.
func _use_button(button: JoyButton) -> bool:
	match button:
		JOY_BUTTON_B: _close()
		JOY_BUTTON_X: _delete()
		JOY_BUTTON_Y: _type(" ")
		JOY_BUTTON_START: _confirm()
		_: return false
	return true


func _type(letter: String) -> void:
	if _text.length() < Online.MAX_NAME:
		_text += letter
		_refresh()


func _delete() -> void:
	_text = _text.left(-1)
	_refresh()


func _confirm() -> void:
	if not Online.is_valid_name(_text):
		return
	hide()
	chosen.emit(_text)
	closed.emit()


func _close() -> void:
	hide()
	closed.emit()


func _refresh() -> void:
	_name.text = _text + ("_" if _text.length() < Online.MAX_NAME else "")
	_ok.disabled = not Online.is_valid_name(_text)
	_ok.focus_mode = Control.FOCUS_NONE if _ok.disabled else Control.FOCUS_ALL


## Says where each direction leads. Godot guesses wrong between keys that touch.
func _link_keys() -> void:
	var lines: Array[Array] = []
	for row in _rows.get_children():
		lines.append(row.get_children())
	lines.append($Actions.get_children())
	for y in lines.size():
		var line := lines[y]
		for x in line.size():
			var key: Button = line[x]
			key.focus_neighbor_left = key.get_path_to(line[x - 1])
			key.focus_neighbor_right = key.get_path_to(line[(x + 1) % line.size()])
			key.focus_neighbor_top = key.get_path_to(_across(x, line, lines[y - 1]))
			key.focus_neighbor_bottom = key.get_path_to(_across(x, line, lines[(y + 1) % lines.size()]))


## The key at the same place of another centered line, whatever its length.
func _across(x: int, from: Array, to: Array) -> Button:
	if from.size() > 4 and to.size() > 4:
		return to[clampi(x + (to.size() - from.size()) / 2, 0, to.size() - 1)]
	return to[x * to.size() / from.size()]


func _fit() -> void:
	var width := get_viewport_rect().size.x - 4.0
	var key_width := mini(MAX_KEY_WIDTH, int(width / ROWS[0].length()))
	for key in _keys:
		key.custom_minimum_size = Vector2(key_width, KEY_HEIGHT)
