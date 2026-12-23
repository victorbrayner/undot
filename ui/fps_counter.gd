extends Label
## Frames actually drawn in the last second.


func _process(_delta: float) -> void:
	text = "%d FPS" % Engine.get_frames_per_second()
