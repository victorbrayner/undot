class_name Bullet
extends Area2D
## Flies in a straight line until it touches a wall or an enemy.

@export var speed := 220.0

var direction := Vector2.RIGHT


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta


func _draw() -> void:
	draw_rect(Rect2(-1, -1, 2, 2), Color("d8cd9c"))


func _on_body_entered(_body: Node2D) -> void:
	queue_free()
