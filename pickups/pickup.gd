class_name Pickup
extends Area2D
## Something lying on the ground, taken by walking over it.

enum Kind { WEAPON, MEDKIT, BOMB, FREEZE, SHIELD, WIPEOUT }

const LIFETIME := 14.0
const BLINK_TIME := 3.0
const HEAL := 25.0
const SHIELD_TIME := 7.0
const ICONS := {
	Kind.MEDKIT: preload("res://pickups/icons/medkit.png"),
	Kind.BOMB: preload("res://pickups/icons/bomb.png"),
	Kind.FREEZE: preload("res://pickups/icons/freeze.png"),
	Kind.SHIELD: preload("res://pickups/icons/shield.png"),
	Kind.WIPEOUT: preload("res://pickups/icons/wipeout.png"),
}
## Shown when taken, for the kinds that do something out of the ordinary.
const NAMES := {
	Kind.BOMB: "BOMB!", Kind.FREEZE: "FREEZE!", Kind.SHIELD: "SHIELD!", Kind.WIPEOUT: "WIPEOUT!",
}

var kind := Kind.WEAPON
## Only for the weapon kind.
var weapon: WeaponType
## Came with time, not from a kill.
var timed := false

var _time_left := LIFETIME

@onready var _icon: Sprite2D = $Icon


func _ready() -> void:
	_icon.texture = weapon.icon if kind == Kind.WEAPON else ICONS[kind]


func _physics_process(delta: float) -> void:
	# Checked every tick, not only on entering: a player standing on a medkit takes it
	# as soon as it is of use.
	for body in get_overlapping_bodies():
		if body is Player and _give_to(body):
			body.picked_up.emit(self)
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
## Bombs, freezes and wipeouts act on the whole arena, so main.gd takes care of them.
func _give_to(player: Player) -> bool:
	match kind:
		Kind.WEAPON:
			player.gun.equip(weapon)
		Kind.MEDKIT:
			if player.health >= player.max_health:
				return false
			player.heal(HEAL)
		Kind.SHIELD:
			player.raise_shield(SHIELD_TIME)
	return true
