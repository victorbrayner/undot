class_name BoardScreen
extends VBoxContainer
## The online leaderboard: the best ten, and the player's own row even when it is further down.

signal closed

const ICONS := {
	"touch": preload("res://ui/inputs/touch.png"),
	"gamepad": preload("res://ui/inputs/gamepad.png"),
	"mouse": preload("res://ui/inputs/mouse.png"),
}
const TOP_SIZE := 10
const ROW_HEIGHT := 11
const FONT_SIZE := 9
const WIDTH := 240.0
## Narrower tables leave the time out.
const WIDTH_WITH_TIME := 220.0
const COLOR := Color("c9c3b0")
const DIM := Color("99968a")
const OWN := Color("86b4c2")

@onready var _title: Label = $Title
@onready var _table: Control = $Table
@onready var _back: Button = $Back


func _ready() -> void:
	_back.pressed.connect(close)
	_table.draw.connect(_draw_table)
	Online.changed.connect(_refresh)
	ScreenFit.changed.connect(_refresh)


func open() -> void:
	show()
	Online.open_board()
	_refresh()
	_back.grab_focus()


func close() -> void:
	hide()
	Online.close_board()
	closed.emit()


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()


func _refresh() -> void:
	if not visible:
		return
	_title.text = tr("BEST OF VERSION %s") % Online.season
	_table.custom_minimum_size = Vector2(
			minf(WIDTH, get_viewport_rect().size.x - 8.0), ROW_HEIGHT * (TOP_SIZE + 1))
	_table.queue_redraw()


func _draw_table() -> void:
	var top: Array = Online.board.get("top", [])
	if top.is_empty():
		_write(_message(), 0.0, 5, COLOR, HORIZONTAL_ALIGNMENT_CENTER, _table.size.x)
		return
	var me: Variant = Online.board.get("me")
	for i in top.size():
		_draw_row(top[i], i, me != null and top[i].rank == me.rank and top[i].name == me.name)
	if me != null and me.rank > top.size():
		_draw_row(me, TOP_SIZE, true)


func _message() -> String:
	if not Online.board.is_empty():
		return tr("NOBODY YET. BE THE FIRST!")
	return tr("NO CONNECTION") if Online.status == Online.Status.OFFLINE else tr("ASKING THE BOARD...")


func _draw_row(row: Dictionary, line: int, is_own: bool) -> void:
	var width := _table.size.x
	if is_own:
		_table.draw_rect(Rect2(0, line * ROW_HEIGHT, width, ROW_HEIGHT), Color(OWN, 0.16))
	elif line % 2 == 0:
		_table.draw_rect(Rect2(0, line * ROW_HEIGHT, width, ROW_HEIGHT), Color(1, 1, 1, 0.03))
	var color := OWN if is_own else COLOR
	_write(str(int(row.rank)), 0.0, line, DIM, HORIZONTAL_ALIGNMENT_RIGHT, 24.0)
	_write(row.name, 30.0, line, color)
	var right := width - 17.0
	if width >= WIDTH_WITH_TIME:
		_write(Hud.format_time(row.seconds), right - 36.0, line, DIM, HORIZONTAL_ALIGNMENT_RIGHT, 36.0)
		right -= 42.0
	_write(str(int(row.score)), right - 60.0, line, color, HORIZONTAL_ALIGNMENT_RIGHT, 60.0)
	if ICONS.has(row.input):
		_table.draw_texture(ICONS[row.input], Vector2(width - 14.0, line * ROW_HEIGHT + 1))


func _write(text: String, x: float, line: int, color: Color,
		alignment := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var font := get_theme_default_font()
	var baseline := line * ROW_HEIGHT + 1 + font.get_ascent(FONT_SIZE)
	_table.draw_string(font, Vector2(x, baseline).round(), text, alignment, width, FONT_SIZE, color)
