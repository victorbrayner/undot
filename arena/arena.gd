class_name Arena
extends Node2D
## Rectangular arena: a background color drawn at random each run, plus four walls.

const SIZE := Vector2(320, 180)
const BORDER := 4.0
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

var background: Color


func _ready() -> void:
	background = BACKGROUNDS.pick_random()
	_build_walls()
	_build_frame()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), background)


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
	var inner := Rect2(Vector2.ZERO, SIZE).grow(-BORDER)
	var outer := inner.grow(thickness)
	return [
		Rect2(outer.position, Vector2(outer.size.x, thickness)),
		Rect2(Vector2(outer.position.x, inner.end.y), Vector2(outer.size.x, thickness)),
		Rect2(outer.position, Vector2(thickness, outer.size.y)),
		Rect2(Vector2(inner.end.x, outer.position.y), Vector2(thickness, outer.size.y)),
	]
