class_name FloatText
extends Label
## A word that rises and fades where something happened.

const RISE := 14.0
const WIDTH := 190.0
const GROUP := &"float_texts"

var at := Vector2.ZERO
var duration := 0.9
var font_size := 9
## A banner stays readable: words in its way leave, and new ones show up above it.
var is_banner := false

var _age := 0.0


func _ready() -> void:
	theme = preload("res://ui/theme.tres")
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_font_size_override("font_size", font_size)
	size.x = WIDTH
	z_index = 5
	_make_room()
	add_to_group(GROUP)
	_place()


func _process(delta: float) -> void:
	_age += delta
	if _age >= duration:
		queue_free()
	_place()


func _place() -> void:
	var progress := _age / duration
	position = (at + Vector2(-WIDTH / 2.0, -18.0 - RISE * progress)).round()
	modulate.a = minf(2.0 - 2.0 * progress, 1.0)


## The area the words cover from start to end, rise included.
func covered() -> Rect2:
	var words := get_minimum_size()
	return Rect2(at.x - words.x / 2.0, at.y - 18.0 - RISE, words.x, words.y + RISE)


func _make_room() -> void:
	for other: FloatText in get_tree().get_nodes_in_group(GROUP):
		if other.is_banner == is_banner or not other.covered().intersects(covered()):
			continue
		if is_banner:
			other.queue_free()
		else:
			at.y -= covered().end.y - other.covered().position.y
