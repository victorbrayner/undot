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

@export_group("Spawning")
## Seconds into the run before this kind can appear.
@export var unlock_time := 0.0
## Relative chance of being picked among the unlocked kinds.
@export var weight := 1.0
