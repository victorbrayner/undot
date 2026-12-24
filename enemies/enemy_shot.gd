class_name EnemyShot
extends Area2D
## A slow glob that hurts the player. It is meant to be walked around, not outrun.

const GROUP := &"enemy_shots"
const LIFETIME := 6.0
const COLOR := Color("d0744a")

var velocity := Vector2.ZERO
var damage := 10.0

var _age := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += velocity * delta
	_age += delta
	if _age >= LIFETIME:
		queue_free()


func _draw() -> void:
	draw_rect(Rect2(-3, -2, 6, 4), PixelDisc.OUTLINE)
	draw_rect(Rect2(-2, -3, 4, 6), PixelDisc.OUTLINE)
	draw_rect(Rect2(-2, -2, 4, 4), COLOR)
	draw_rect(Rect2(-1, -2, 2, 2), Color("ecc58f"))


## Taken down by the player.
func pop() -> void:
	if is_queued_for_deletion():
		return
	var burst := Burst.new()
	burst.position = position
	burst.color = COLOR
	burst.amount = 5
	burst.power = 35.0
	add_sibling(burst)
	queue_free()


## Hits the player or a wall.
func _on_body_entered(body: Node2D) -> void:
	if is_queued_for_deletion():
		return
	if body is Player:
		body.take_damage(damage)
	queue_free()
