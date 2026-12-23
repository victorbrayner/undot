class_name Arena
extends Node2D
## Rectangular arena as large as the screen allows: a grimy floor in a color drawn at random each run, plus four walls.
## The floor is an image, so stains stay for the whole run at no extra cost.

const BORDER := 2.0
## Area the amounts of dirt below were tuned for.
const BASE_AREA := 320.0 * 180.0
const WALL_THICKNESS := 32.0
## Wide enough to cover everything outside the arena on any screen.
const FRAME_THICKNESS := 2000.0
const BORDER_COLOR := Color("1a2022")
const BACKGROUNDS: Array[Color] = [
	Color("2e3d44"),
	Color("353f34"),
	Color("313746"),
	Color("2d403b"),
]

const BLOOD := Color("4a2a28")
const SOOT := Color("17191a")

var background: Color
var size: Vector2

var _floor: Image
var _texture: ImageTexture
var _stained := false


func _ready() -> void:
	ScreenFit.resize_arena()
	size = ScreenFit.arena_size
	background = BACKGROUNDS.pick_random()
	_build_floor()
	_build_walls()
	_build_frame()


func _draw() -> void:
	draw_texture(_texture, Vector2.ZERO)


## Uploads all the stains of a frame at once.
func _process(_delta: float) -> void:
	if _stained:
		_stained = false
		_texture.update(_floor)


func splat(at: Vector2, radius: int) -> void:
	_stain(at, radius, BLOOD, 0.45, radius * 5)


func scorch(at: Vector2, radius: float) -> void:
	_stain(at, int(radius * 0.45), SOOT, 0.3, int(radius) * 3)


## An uneven blotch surrounded by loose droplets.
func _stain(at: Vector2, radius: int, color: Color, strength: float, droplets: int) -> void:
	for y in range(-radius, radius + 1):
		var half := int(sqrt(radius * radius - y * y)) - randi() % 2
		for x in range(-half, half + 1):
			_blend(Vector2i(at) + Vector2i(x, y), color, strength)
	for i in droplets:
		var reach := radius * randf_range(0.7, 2.0)
		_blend(Vector2i(at + Vector2.from_angle(randf() * TAU) * reach), color, strength)
	_stained = true


func _blend(pixel: Vector2i, color: Color, strength: float) -> void:
	if Rect2i(Vector2i.ZERO, Vector2i(size)).has_point(pixel):
		_floor.set_pixelv(pixel, _floor.get_pixelv(pixel).lerp(color, strength))


func _build_floor() -> void:
	_floor = Image.create_empty(int(size.x), int(size.y), false, Image.FORMAT_RGB8)
	_floor.fill(background)
	var dirt := size.x * size.y / BASE_AREA
	for i in int(30 * dirt):
		_stain(_random_point(), randi_range(2, 8), Color.BLACK, 0.08, 20)
	for i in int(2600 * dirt):
		if randf() < 0.55:
			_blend(Vector2i(_random_point()), Color.BLACK, 0.2)
		else:
			_blend(Vector2i(_random_point()), Color.WHITE, 0.05)
	for i in int(14 * dirt):
		_crack(Vector2i(_random_point()))
	_stained = false
	_texture = ImageTexture.create_from_image(_floor)


func _crack(at: Vector2i) -> void:
	for i in randi_range(8, 18):
		_blend(at, Color.BLACK, 0.25)
		at += Vector2i(1 if randf() < 0.8 else 0, randi_range(-1, 1))


func _random_point() -> Vector2:
	return Vector2(randf(), randf()) * size


## Walls extend outwards from the visible border, so fast bodies cannot tunnel through.
func _build_walls() -> void:
	var walls := StaticBody2D.new()
	walls.collision_layer = 1
	walls.collision_mask = 0
	for rect in _surrounding_rects(WALL_THICKNESS):
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		var collision := CollisionShape2D.new()
		collision.shape = shape
		collision.position = rect.get_center()
		walls.add_child(collision)
	add_child(walls)


## Drawn above the zombies, so they seem to walk in from under the border.
func _build_frame() -> void:
	var frame := Node2D.new()
	frame.z_index = 10
	frame.draw.connect(func() -> void:
		for rect in _surrounding_rects(FRAME_THICKNESS):
			frame.draw_rect(rect, BORDER_COLOR))
	add_child(frame)


## Four rectangles around the walkable area: top, bottom, left and right.
func _surrounding_rects(thickness: float) -> Array[Rect2]:
	var inner := Rect2(Vector2.ZERO, size).grow(-BORDER)
	var outer := inner.grow(thickness)
	return [
		Rect2(outer.position, Vector2(outer.size.x, thickness)),
		Rect2(Vector2(outer.position.x, inner.end.y), Vector2(outer.size.x, thickness)),
		Rect2(outer.position, Vector2(thickness, outer.size.y)),
		Rect2(Vector2(inner.end.x, outer.position.y), Vector2(thickness, outer.size.y)),
	]
