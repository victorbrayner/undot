class_name EnemyType
extends Resource
## Data for one kind of zombie. A new kind is a new .tres file, not new code.

@export_group("Look")
@export_range(1, 32) var radius: int = 5
@export var color := Color("7d9465")
@export var shade := Color("57694a")

@export_group("Stats")
@export var health := 3.0
@export var speed := 30.0
@export var damage := 10.0
@export var score := 10
## Heavier zombies shove lighter ones aside and resist knockback.
@export var mass := 1.0
## How generous it is when killed: multiplies the chance of leaving something.
@export var loot := 1.0

@export_group("Spawning")
## Seconds into the run before this kind can appear.
@export var unlock_time := 0.0
## Relative chance of being picked among the unlocked kinds.
@export var weight := 1.0
## Most of this kind at once. Zero means no limit.
@export var max_alive := 0

@export_group("Spit")
## Seconds between spits. Zero means it does not spit.
@export var spit_every := 0.0
## Shots at once, spread evenly all around.
@export var spit_count := 1
@export var spit_speed := 70.0
@export var spit_damage := 10.0
## Stays about this far from the player. Zero means it comes all the way.
@export var keep_distance := 0.0

@export_group("Charge")
## Seconds between charges. Zero means it does not charge.
@export var charge_every := 0.0
## How close the player must be.
@export var charge_range := 95.0
## Seconds standing still beforehand, showing where it will go.
@export var charge_windup := 0.65
@export var charge_speed := 190.0
@export var charge_time := 0.5
