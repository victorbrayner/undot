@tool
class_name PixelDisc
extends Node2D
## Pixel-art circle: shadow, outline, two tones and a few specks of dirt.
## Discs that look the same share one texture, so crowds stay cheap to draw.

const OUTLINE := Color("141617")
const DROP_SHADOW := Color(0, 0, 0, 0.25)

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

## Random dirt baked into the surface. Turn off to draw something else on top.
@export var speckled := true:
	set(value):
		speckled = value
		queue_redraw()

static var _textures := {}


func _draw() -> void:
	var texture := _texture()
	draw_texture(texture, -Vector2(texture.get_size() / 2).floor())


func _texture() -> ImageTexture:
	var key := [radius, color, shade, speckled]
	if not _textures.has(key):
		_textures[key] = ImageTexture.create_from_image(_bake())
	return _textures[key]


func _bake() -> Image:
	var center := Vector2i.ONE * (radius + 3)
	var image := Image.create_empty(center.x * 2 + 1, center.y * 2 + 1, false, Image.FORMAT_RGBA8)
	fill_disc(image, center + Vector2i(1, 2), radius + 1, DROP_SHADOW)
	fill_disc(image, center, radius + 1, OUTLINE)
	fill_disc(image, center, radius, shade)
	fill_disc(image, center - Vector2i.ONE, radius - 1, color)
	if not speckled:
		return image
	var random := RandomNumberGenerator.new()
	random.seed = radius
	for i in radius * radius / 3:
		var speck := Vector2.from_angle(random.randf() * TAU) * random.randf() * (radius - 1)
		image.set_pixelv(center + Vector2i(speck), shade)
	return image


## Fills a circle made of horizontal 1px rows, replacing whatever was there.
static func fill_disc(image: Image, center: Vector2i, r: int, fill: Color) -> void:
	for y in range(-r, r + 1):
		var half := int(sqrt((r + 0.4) * (r + 0.4) - y * y))
		image.fill_rect(Rect2i(center.x - half, center.y + y, half * 2 + 1, 1), fill)
