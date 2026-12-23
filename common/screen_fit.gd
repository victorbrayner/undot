extends Node
## Autoload. Picks the largest integer zoom that fits the arena, then grows the
## viewport to cover the rest of the screen. Godot's own "expand" plus "integer"
## leaves black bars, and phones need that space for the thumbs.

const MIN_SIZE := Vector2i(320, 180)


func _ready() -> void:
	# Deferred: the window is still halfway through resizing when it emits this, and
	# would overwrite the new scale with the old one, e.g. after rotating a phone.
	get_window().size_changed.connect(_fit, CONNECT_DEFERRED)
	_fit()


func _fit() -> void:
	var window := get_window()
	var zoom := maxi(1, mini(window.size.x / MIN_SIZE.x, window.size.y / MIN_SIZE.y))
	var fitted := (window.size / zoom).max(MIN_SIZE)
	if window.content_scale_size != fitted:
		window.content_scale_size = fitted
