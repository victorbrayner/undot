extends TinyText
## Frames actually drawn in the last second.

const OFFSET := Vector2(10, 4)


func _ready() -> void:
	ScreenFit.changed.connect(_place)
	_place()


func _process(_delta: float) -> void:
	text = str(int(Engine.get_frames_per_second()))


func _place() -> void:
	position = ScreenFit.arena_origin + OFFSET
	if ScreenFit.has_cutout:
		position += Hud.CORNER_MARGIN
