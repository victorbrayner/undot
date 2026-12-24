class_name TinyText
extends Control
## Text in 3x5 pixel letters, too small to get in the way. Only has the letters it needs.

## Three bits per row, five rows, top to bottom.
const GLYPHS: Dictionary[String, int] = {
	"0": 0b111101101101111, "1": 0b010110010010111, "2": 0b111001111100111, "3": 0b111001111001111,
	"4": 0b101101111001001, "5": 0b111100111001111, "6": 0b111100111101111, "7": 0b111001001010010,
	"8": 0b111101111101111, "9": 0b111101111001111, "A": 0b010101111101101, "B": 0b110101110101110,
	"C": 0b011100100100011, "D": 0b110101101101110, "E": 0b111100110100111, "F": 0b111100110100100,
	"V": 0b101101101101010, ".": 0b000000000000010, "-": 0b000000111000000, " ": 0,
}
const ADVANCE := 4
const COLOR := Color("c9c3b080")

var text := "":
	set(value):
		if text != value:
			text = value
			custom_minimum_size = Vector2(text.length() * ADVANCE - 1, 5)
			queue_redraw()


func _draw() -> void:
	for i in text.length():
		var bits: int = GLYPHS.get(text[i], 0)
		for pixel in 15:
			if bits >> (14 - pixel) & 1:
				draw_rect(Rect2(i * ADVANCE + pixel % 3, pixel / 3, 1, 1), COLOR)
