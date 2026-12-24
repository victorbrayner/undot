class_name TurningMarks
extends Node2D
## Marks on the player's surface that turn towards the aim.
##
## The pixel grid stays put and only the pattern on it turns. Rotating the sprite would
## blur the pixel art and drag the light and shadow along with it.

const FRONT := Color("c4dfe6")
const BACK := Color("3f626d")
## Higher is snappier. Purely visual: bullets always leave at the exact aim.
const TURN_SPEED := 28.0
## Spots as (x, y, radius) while facing right.
const FRONT_SPOT := Vector3(3.6, 0.0, 1.9)
const BACK_SPOTS: Array[Vector3] = [
	Vector3(-3.2, -1.6, 1.3), Vector3(-2.0, 2.9, 1.2), Vector3(0.2, -3.6, 0.9),
]
## Marks stay inside this circle, clear of the outline.
const REACH := 5.2

var _angle := 0.0
var _target := 0.0


func face(direction: Vector2) -> void:
	if direction != Vector2.ZERO:
		_target = direction.angle()


func _process(delta: float) -> void:
	if is_equal_approx(_angle, _target):
		return
	# Frame rate independent easing along the shortest way around.
	_angle = lerp_angle(_angle, _target, 1.0 - exp(-TURN_SPEED * delta))
	if absf(angle_difference(_angle, _target)) < 0.01:
		_angle = _target
	queue_redraw()


func _draw() -> void:
	var edge := int(REACH)
	for y in range(-edge, edge + 1):
		for x in range(-edge, edge + 1):
			var pixel := Vector2(x, y)
			if pixel.length() > REACH:
				continue
			var spot := pixel.rotated(-_angle)
			if _inside(spot, FRONT_SPOT):
				draw_rect(Rect2(pixel, Vector2.ONE), FRONT)
			elif _on_back(spot):
				draw_rect(Rect2(pixel, Vector2.ONE), BACK)


func _on_back(point: Vector2) -> bool:
	for spot in BACK_SPOTS:
		if _inside(point, spot):
			return true
	return false


func _inside(point: Vector2, spot: Vector3) -> bool:
	return point.distance_to(Vector2(spot.x, spot.y)) <= spot.z
