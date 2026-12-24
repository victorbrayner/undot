extends Label
## Blinks under the clock while a horde is about to come in.

const BLINK_SECONDS := 0.5

var _left := 0.0


func _ready() -> void:
	hide()


func warn(seconds: float) -> void:
	_left = seconds


func _process(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	visible = fmod(_left, BLINK_SECONDS) > BLINK_SECONDS * 0.3
