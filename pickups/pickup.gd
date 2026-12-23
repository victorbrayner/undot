class_name Pickup
extends Area2D
## Something lying on the ground: a weapon, or a medkit when `weapon` is empty.

const LIFETIME := 14.0
const BLINK_TIME := 3.0
const HEAL := 35.0
const MEDKIT_ICON := preload("res://pickups/medkit.png")

var weapon: WeaponType

var _time_left := LIFETIME

@onready var _icon: Sprite2D = $Icon


func _ready() -> void:
	_icon.texture = weapon.icon if weapon else MEDKIT_ICON
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_time_left -= delta
	_icon.position.y = roundf(sin(_time_left * 4.0))
	if _time_left < BLINK_TIME:
		_icon.visible = fmod(_time_left, 0.3) < 0.18
	if _time_left <= 0.0:
		queue_free()


func _draw() -> void:
	# A soft shadow keeps it readable on any background.
	draw_rect(Rect2(-7, 5, 14, 2), Color(0, 0, 0, 0.25))


func _on_body_entered(body: Node2D) -> void:
	var player := body as Player
	if player == null or is_queued_for_deletion():
		return
	if weapon:
		player.gun.equip(weapon)
	else:
		player.heal(HEAL)
	player.picked_up.emit()
	queue_free()
