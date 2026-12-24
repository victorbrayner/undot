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


func _physics_process(delta: float) -> void:
	# Checked every tick, not only on entering: a player standing on a medkit takes it
	# as soon as it is of use.
	for body in get_overlapping_bodies():
		if body is Player and _give_to(body):
			body.picked_up.emit()
			queue_free()
			return
	_time_left -= delta
	_icon.position.y = roundf(sin(_time_left * 4.0))
	if _time_left < BLINK_TIME:
		_icon.visible = fmod(_time_left, 0.3) < 0.18
	if _time_left <= 0.0:
		queue_free()


func _draw() -> void:
	# A soft shadow keeps it readable on any background.
	draw_rect(Rect2(-7, 5, 14, 2), Color(0, 0, 0, 0.25))


## Returns whether it was used up. A medkit stays on the ground while the player is unhurt.
func _give_to(player: Player) -> bool:
	if weapon:
		player.gun.equip(weapon)
	elif player.health < player.max_health:
		player.heal(HEAL)
	else:
		return false
	return true
