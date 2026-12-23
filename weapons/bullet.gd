class_name Bullet
extends Area2D
## Flies in a straight line until it touches a wall or an enemy.

@export var speed := 220.0
@export var damage := 1.0
@export var knockback := 25.0

var direction := Vector2.RIGHT


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta


func _draw() -> void:
	draw_rect(Rect2(-1, -1, 2, 2), Color("d8cd9c"))


func _on_body_entered(body: Node2D) -> void:
	if is_queued_for_deletion():
		return
	if body is Enemy:
		body.take_damage(damage, direction * knockback)
	queue_free()
