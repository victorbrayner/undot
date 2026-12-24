extends Node2D
## Frames actually drawn in the last second, in digits too small to get in the way.

## Three bits per row, five rows, top to bottom.
const DIGITS: Array[int] = [
	0b111101101101111, 0b010110010010111, 0b111001111100111, 0b111001111001111, 0b101101111001001,
	0b111100111001111, 0b111100111101111, 0b111001001010010, 0b111101111101111, 0b111101111001111,
]
const COLOR := Color("c9c3b080")
const OFFSET := Vector2(10, 4)

var _shown := -1


func _ready() -> void:
	ScreenFit.changed.connect(_place)
	_place()


func _process(_delta: float) -> void:
	var rate := int(Engine.get_frames_per_second())
	if rate != _shown:
		_shown = rate
		queue_redraw()


func _draw() -> void:
	var digits := str(maxi(_shown, 0))
	for i in digits.length():
		var bits := DIGITS[int(digits[i])]
		for pixel in 15:
			if bits >> (14 - pixel) & 1:
				draw_rect(Rect2(i * 4 + pixel % 3, pixel / 3, 1, 1), COLOR)


func _place() -> void:
	position = ScreenFit.arena_origin + OFFSET
	if ScreenFit.has_cutout:
		position += Hud.CORNER_MARGIN
