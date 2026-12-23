class_name Arena
extends Node2D
## Rectangular arena: a background color drawn at random each run, plus four walls.

const SIZE := Vector2(320, 180)
const BORDER := 4.0
const WALL_THICKNESS := 32.0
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


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), BORDER_COLOR)
	draw_rect(Rect2(Vector2.ZERO, SIZE).grow(-BORDER), background)


## Walls extend outwards from the visible border, so fast bodies cannot tunnel through.
func _build_walls() -> void:
	var inner := Rect2(Vector2.ZERO, SIZE).grow(-BORDER)
	var outer := inner.grow(WALL_THICKNESS)
	var walls := StaticBody2D.new()
	walls.collision_layer = 1
	walls.collision_mask = 0
	for rect: Rect2 in [
		Rect2(outer.position, Vector2(outer.size.x, WALL_THICKNESS)),
		Rect2(Vector2(outer.position.x, inner.end.y), Vector2(outer.size.x, WALL_THICKNESS)),
		Rect2(outer.position, Vector2(WALL_THICKNESS, outer.size.y)),
		Rect2(Vector2(inner.end.x, outer.position.y), Vector2(WALL_THICKNESS, outer.size.y)),
	]:
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		var collision := CollisionShape2D.new()
		collision.shape = shape
		collision.position = rect.get_center()
		walls.add_child(collision)
	add_child(walls)
