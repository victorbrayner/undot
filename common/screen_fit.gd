extends Node
## Autoload. Sizes the arena to the screen and picks the integer zoom that shows it.
##
## An arena keeps its size for the whole run. If the screen changes midway, e.g. when
## a phone is rotated, the zoom adapts and the next run gets an arena of the new shape.

signal changed

## The smallest arena, in game pixels: long side by short side.
const MIN_ARENA := Vector2i(320, 180)
## Keeps odd window sizes from producing a huge, empty arena.
const MAX_ARENA := Vector2i(480, 270)
## The Dynamic Island ends a bit before the safe area does. In CSS pixels.
const INSET_SLACK := 11.0
const POLL_SECONDS := 0.5
## Safe area insets (left, top, right, bottom), pixel ratio and orientation.
const INSETS_JS := """(() => {
	const style = getComputedStyle(document.documentElement);
	const inset = side => parseFloat(style.getPropertyValue('--inset-' + side)) || 0;
	const angle = window.orientation ?? screen.orientation?.angle ?? 0;
	return [inset('left'), inset('top'), inset('right'), inset('bottom'),
		devicePixelRatio, angle].join(',');
})()"""

var arena_size := Vector2(MIN_ARENA)
## Where the arena's top left corner lands on the viewport.
var arena_origin := Vector2.ZERO
## Whether the screen has a cutout, and so rounded corners to stay clear of.
var has_cutout := false

## Screen pixels to keep clear on each side.
var _left := 0
var _top := 0
var _right := 0
var _insets := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Deferred: the window is still halfway through resizing when it emits this, and
	# would overwrite the new scale with the old one, e.g. after rotating a phone.
	get_window().size_changed.connect(_fit, CONNECT_DEFERRED)
	if OS.has_feature("web"):
		_read_insets()
		# Turning a phone upside down moves the cutout without resizing anything.
		var timer := Timer.new()
		timer.wait_time = POLL_SECONDS
		timer.timeout.connect(_poll_insets)
		add_child(timer)
		timer.start()
	_fit()


## Gives the arena the shape of the current screen.
func resize_arena() -> void:
	arena_size = best_arena_size()
	_fit()


func best_arena_size() -> Vector2:
	var free := _free_space()
	var portrait := free.y > free.x
	var smallest := _turned(MIN_ARENA, portrait)
	var zoom := _zoom_for(smallest)
	return Vector2((free / zoom).clamp(smallest, _turned(MAX_ARENA, portrait)))


func _fit() -> void:
	var window := get_window()
	var zoom := _zoom_for(Vector2i(arena_size))
	var view := (window.size / zoom).max(Vector2i(arena_size))
	if window.content_scale_size != view:
		window.content_scale_size = view
	var clear := Vector2(_left - _right, _top) / zoom
	arena_origin = ((Vector2(view) - arena_size + clear) / 2.0).floor()
	changed.emit()


func _zoom_for(size: Vector2i) -> int:
	var free := _free_space()
	return maxi(1, mini(free.x / size.x, free.y / size.y))


func _free_space() -> Vector2i:
	return get_window().size - Vector2i(_left + _right, _top)


func _turned(size: Vector2i, portrait: bool) -> Vector2i:
	return Vector2i(size.y, size.x) if portrait else size


func _poll_insets() -> void:
	if _read_insets():
		_fit()


## Returns whether anything changed.
func _read_insets() -> bool:
	var insets := str(JavaScriptBridge.eval(INSETS_JS))
	if insets == _insets:
		return false
	_insets = insets
	var values := insets.split_floats(",")
	var pixel := func(css: float) -> int: return ceili(maxf(css - INSET_SLACK, 0.0) * values[4])
	_left = pixel.call(values[0])
	_top = pixel.call(values[1])
	_right = pixel.call(values[2])
	has_cutout = _left + _top + _right > 0
	# iPhones report the same inset on both sides, but the cutout is on only one:
	# the left when turned counterclockwise (90), the right otherwise (-90 or 270).
	if _left > 0 and _right > 0:
		if int(values[5]) == 90:
			_right = 0
		else:
			_left = 0
	return true
