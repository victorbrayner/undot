class_name PickupSpawner
extends Node
## Drops weapons and medkits around the arena.

signal spawned(pickup: Pickup)

const PICKUP_SCENE := preload("res://pickups/pickup.tscn")
const EDGE := 24.0
const MIN_PLAYER_DISTANCE := 45.0

@export var weapons: Array[WeaponType] = []
@export var target: Player
@export var first_weapon_at := 6.0
@export var weapon_every := 13.0
@export var medkit_every := 28.0

var _until_weapon := 0.0
var _until_medkit := 0.0
var _bag: Array[WeaponType] = []


func _ready() -> void:
	_until_weapon = first_weapon_at
	_until_medkit = medkit_every


func _physics_process(delta: float) -> void:
	_until_weapon -= delta
	if _until_weapon <= 0.0:
		_until_weapon += weapon_every
		drop(_next_weapon())
	_until_medkit -= delta
	if _until_medkit <= 0.0:
		_until_medkit += medkit_every
		drop(null)


## Drops a weapon, or a medkit when there is none.
func drop(weapon: WeaponType) -> void:
	var pickup: Pickup = PICKUP_SCENE.instantiate()
	pickup.weapon = weapon
	pickup.position = _drop_point()
	spawned.emit(pickup)


## Shuffled bag: every weapon shows up once before any repeats.
## The one in the player's hands is put off, since it would bring nothing new.
func _next_weapon() -> WeaponType:
	if _bag.is_empty():
		_bag = weapons.duplicate()
		_bag.shuffle()
	if _bag.back() == target.gun.weapon and _bag.size() > 1:
		_bag.push_front(_bag.pop_back())
	return _bag.pop_back()


func _drop_point() -> Vector2:
	var area := Rect2(Vector2.ZERO, ScreenFit.arena_size).grow(-EDGE)
	var point := Vector2.ZERO
	for attempt in 8:
		point = area.position + Vector2(randf(), randf()) * area.size
		if point.distance_to(target.position) > MIN_PLAYER_DISTANCE:
			break
	return point.round()
