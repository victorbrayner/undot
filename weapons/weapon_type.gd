class_name WeaponType
extends Resource
## Data for one weapon. The weapon itself never shows, only its fire does,
## so what sets weapons apart is how their projectiles look and behave.

@export var display_name := ""
@export var icon: Texture2D
## Shots before falling back to the pistol. Zero means unlimited.
@export var ammo := 0

@export_group("Firing")
@export var interval := 0.15
@export var pellets := 1
## Total width of the firing cone, in degrees.
@export_range(0, 180) var spread := 0.0

@export_group("Projectile")
@export var speed := 220.0
## Seconds before a projectile fades out.
@export var lifetime := 2.0
@export var damage := 1.0
@export var knockback := 25.0
## Zombies a projectile can go through before stopping.
@export var pierce := 0
@export var hit_radius := 1.5
@export var explosion_radius := 0.0
## Whether projectiles take enemy shots down, one each. Explosions always do.
@export var clears_shots := false

@export_group("Feel")
## A key of Sfx.SOUNDS.
@export var sound := &"pistol"
@export var shake := 0.0

@export_group("Look")
## Colors over the projectile's lifetime.
@export var colors: Array[Color] = [Color("d8cd9c")]
## Pixels of trail. Ignored by flames.
@export var length := 2.0
@export var thickness := 2.0
## Flames are discs that grow as they burn out.
@export var is_flame := false
