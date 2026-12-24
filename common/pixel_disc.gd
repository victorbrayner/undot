@tool
class_name PixelDisc
extends Node2D
## Pixel-art ball that turns to face a direction: a pale spot in front, dark ones behind.
##
## Only the pattern turns. Rotating the sprite would blur the pixels and drag the light and
## shadow along. Every angle is drawn once and shared by all discs that look the same, so
## crowds stay cheap.

const OUTLINE := Color("141617")
const DROP_SHADOW := Color(0, 0, 0, 0.25)
## Distinct angles in a full turn.
const STEPS := 32
## Spots as (x, y, radius), facing right, on a disc of radius 1.
const FRONT_SPOT := Vector3(0.6, 0.0, 0.32)
const BACK_SPOTS: Array[Vector3] = [
	Vector3(-0.53, -0.27, 0.22), Vector3(-0.33, 0.48, 0.2), Vector3(0.03, -0.6, 0.15),
]
## Spots stay inside this fraction of the radius, clear of the outline.
const SPOT_REACH := 0.87

@export_range(1, 32) var radius: int = 5:
	set(value):
		radius = value
		queue_redraw()
@export var color := Color("7d9465"):
	set(value):
		color = value
		queue_redraw()
@export var shade := Color("57694a"):
	set(value):
		shade = value
		queue_redraw()
## Higher is snappier.
@export var turn_speed := 28.0

static var _textures := {}

var _angle := 0.0
var _target := 0.0
var _step := 0


## Turns towards a direction. Zero keeps the current one.
func face(direction: Vector2) -> void:
	if direction != Vector2.ZERO:
		_target = direction.angle()


## Same, but at once.
func snap_to(direction: Vector2) -> void:
	face(direction)
	_angle = _target
	_update_step()


## Draws every angle ahead of time, to avoid hiccups during play.
static func prepare(disc_radius: int, disc_color: Color, disc_shade: Color) -> void:
	for step in STEPS:
		_texture(disc_radius, disc_color, disc_shade, step)


func _process(delta: float) -> void:
	if _angle == _target:
		return
	# Frame rate independent easing along the shortest way around.
	_angle = lerp_angle(_angle, _target, 1.0 - exp(-turn_speed * delta))
	if absf(angle_difference(_angle, _target)) < 0.01:
		_angle = _target
	_update_step()


func _update_step() -> void:
	var step := posmod(roundi(_angle / TAU * STEPS), STEPS)
	if step != _step:
		_step = step
		queue_redraw()


func _draw() -> void:
	var texture := _texture(radius, color, shade, _step)
	draw_texture(texture, -Vector2(texture.get_size() / 2).floor())


static func _texture(r: int, fill: Color, dark: Color, step: int) -> ImageTexture:
	var key := [r, fill, dark, step]
	if not _textures.has(key):
		_textures[key] = ImageTexture.create_from_image(_bake(r, fill, dark, step * TAU / STEPS))
	return _textures[key]


static func _bake(r: int, fill: Color, dark: Color, angle: float) -> Image:
	var center := Vector2i.ONE * (r + 3)
	var image := Image.create_empty(center.x * 2 + 1, center.y * 2 + 1, false, Image.FORMAT_RGBA8)
	fill_disc(image, center + Vector2i(1, 2), r + 1, DROP_SHADOW)
	fill_disc(image, center, r + 1, OUTLINE)
	fill_disc(image, center, r, dark)
	fill_disc(image, center - Vector2i.ONE, r - 1, fill)
	_paint_spot(image, center, r, angle, FRONT_SPOT, fill.lightened(0.5))
	for spot in BACK_SPOTS:
		_paint_spot(image, center, r, angle, spot, dark.darkened(0.27))
	return image


static func _paint_spot(
		image: Image, center: Vector2i, r: int, angle: float, spot: Vector3, paint: Color) -> void:
	var middle := Vector2(spot.x, spot.y).rotated(angle) * r
	var size := maxf(spot.z * r, 0.75)
	var reach := ceili(size)
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var pixel := Vector2i(middle.round()) + Vector2i(x, y)
			if pixel.length() <= r * SPOT_REACH and middle.distance_to(pixel) <= size:
				image.set_pixelv(center + pixel, paint)


## Fills a circle made of horizontal 1px rows, replacing whatever was there.
static func fill_disc(image: Image, center: Vector2i, r: int, fill: Color) -> void:
	for y in range(-r, r + 1):
		var half := int(sqrt((r + 0.4) * (r + 0.4) - y * y))
		image.fill_rect(Rect2i(center.x - half, center.y + y, half * 2 + 1, 1), fill)
