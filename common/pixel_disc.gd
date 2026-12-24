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
## Spots as (x, y, radius), facing right, on a disc of radius 1. They stay clear of the
## outline: touching it would dent the circle.
const FRONT_SPOT := Vector3(0.5, 0.0, 0.32)
const BACK_SPOTS: Array[Vector3] = [
	Vector3(-0.5, -0.25, 0.2), Vector3(-0.3, 0.45, 0.18), Vector3(0.03, -0.55, 0.14),
]
## Smaller discs only have room for one dark spot.
const DETAILED_RADIUS := 5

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
static var _balls := {}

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
	var image := _ball(r, fill, dark).duplicate() as Image
	var center := Vector2(image.get_size() / 2)
	for spot in BACK_SPOTS.slice(0, 1 if r < DETAILED_RADIUS else BACK_SPOTS.size()):
		_paint_spot(image, center, r, angle, spot, dark.darkened(0.27))
	_paint_spot(image, center, r, angle, FRONT_SPOT, fill.lightened(0.5))
	return image


## What does not turn: shadow, outline and shading. Shared by every angle.
static func _ball(r: int, fill: Color, dark: Color) -> Image:
	var key := [r, fill, dark]
	if not _balls.has(key):
		var image := Image.create_empty(r * 2 + 9, r * 2 + 9, false, Image.FORMAT_RGBA8)
		var center := Vector2(image.get_size() / 2)
		var edge := r + 0.5
		var light := Vector2.ONE * -(0.09 * r + 0.3)
		paint_disc(image, center + Vector2(0, 2), edge + 0.8, DROP_SHADOW)
		paint_disc(image, center, edge + 1.0, OUTLINE)
		paint_disc(image, center, edge, dark)
		# Touches the edge on the lit side, leaving a crescent of shade on the other.
		paint_disc(image, center + light, edge - light.length(), fill)
		_balls[key] = image
	return _balls[key]


static func _paint_spot(
		image: Image, center: Vector2, r: int, angle: float, spot: Vector3, paint: Color) -> void:
	paint_disc(image, center + Vector2(spot.x, spot.y).rotated(angle) * r, maxf(spot.z * r, 0.8), paint)


## Fills a circle, blending the pixels its edge crosses by how much of them it covers.
## With hard edges, circles this small look like octagons.
static func paint_disc(image: Image, center: Vector2, r: float, paint: Color) -> void:
	var from := Vector2i((center - Vector2.ONE * r).floor())
	var to := Vector2i((center + Vector2.ONE * r).ceil())
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var cover := clampf(r - center.distance_to(Vector2(x, y)) + 0.5, 0.0, 1.0)
			if cover > 0.0:
				image.set_pixel(x, y, image.get_pixel(x, y).blend(Color(paint, paint.a * cover)))
