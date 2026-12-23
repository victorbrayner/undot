class_name Gun
extends Node2D
## Turns an aim direction into projectiles, following the current weapon's data.

## Emitted for each new projectile. Whoever listens decides where it lives in the tree.
signal fired(projectile: Projectile)
signal shot(weapon: WeaponType)
signal weapon_changed(weapon: WeaponType)
signal ammo_changed(ammo: int)

const PROJECTILE_SCENE := preload("res://weapons/projectile.tscn")
## Absorbs float error, which would otherwise delay a shot by one tick.
const TOLERANCE := 0.001

## Used whenever there is no ammo for anything else.
@export var default_weapon: WeaponType
@export var muzzle_distance := 7.0

var weapon: WeaponType
var ammo := 0

var _cooldown := 0.0


func _ready() -> void:
	equip(default_weapon)


func equip(new_weapon: WeaponType) -> void:
	# Picking up the weapon already in hand tops it up.
	ammo = new_weapon.ammo + (ammo if new_weapon == weapon else 0)
	weapon = new_weapon
	_cooldown = 0.0
	weapon_changed.emit(weapon)
	ammo_changed.emit(ammo)


## Call every physics tick. A zero direction means the trigger is released.
func update(direction: Vector2, delta: float) -> void:
	_cooldown -= delta
	if direction == Vector2.ZERO:
		_cooldown = maxf(_cooldown, 0.0)
		return
	# Weapons faster than the tick rate may owe more than one shot.
	while _cooldown < TOLERANCE:
		_cooldown += weapon.interval
		_shoot(direction)


func _shoot(direction: Vector2) -> void:
	for i in weapon.pellets:
		var offset := deg_to_rad(randf_range(-0.5, 0.5) * weapon.spread)
		var heading := direction.rotated(offset)
		var projectile: Projectile = PROJECTILE_SCENE.instantiate()
		projectile.setup(weapon, heading)
		projectile.position = global_position + heading * muzzle_distance
		fired.emit(projectile)
	shot.emit(weapon)
	if weapon.ammo > 0:
		ammo -= 1
		ammo_changed.emit(ammo)
		if ammo <= 0:
			equip(default_weapon)
