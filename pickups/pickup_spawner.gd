class_name PickupSpawner
extends Node
## Decides what killed zombies leave behind. Everything on the ground comes from kills,
## so fighting pays off more than running.

signal spawned(pickup: Pickup)

const PICKUP_SCENE := preload("res://pickups/pickup.tscn")
const EDGE := 14.0
## A weapon never lands this close to an armed player, who would swap by accident.
const SWAP_DISTANCE := 40.0

@export var weapons: Array[WeaponType] = []
@export var target: Player
## Chance of a kill leaving a weapon while the player only has the pistol.
@export var rescue_chance := 0.14
## Chance of a kill leaving anything otherwise.
@export var chance := 0.07
## Seconds between drops, so fast weapons do not flood the floor.
@export var min_gap := 3.5
## Relative chance of each kind.
@export var weights: Dictionary[Pickup.Kind, float] = {
	Pickup.Kind.WEAPON: 5.0,
	Pickup.Kind.MEDKIT: 4.0,
	Pickup.Kind.BOMB: 1.5,
	Pickup.Kind.FREEZE: 1.5,
	Pickup.Kind.SHIELD: 1.5,
}

var _since_drop := 0.0
var _bag: Array[WeaponType] = []


func _physics_process(delta: float) -> void:
	_since_drop += delta


## Call for every kill that may leave something.
func roll(at: Vector2) -> void:
	if _since_drop < min_gap:
		return
	var unarmed := target.gun.weapon == target.gun.default_weapon
	if unarmed and _can_drop(Pickup.Kind.WEAPON, at) and randf() < rescue_chance:
		drop(Pickup.Kind.WEAPON, at)
	elif randf() < chance:
		var kinds := weights.keys().filter(_can_drop.bind(at))
		if not kinds.is_empty():
			var odds := PackedFloat32Array(kinds.map(func(kind: Pickup.Kind) -> float: return weights[kind]))
			drop(kinds[RandomNumberGenerator.new().rand_weighted(odds)], at)


func drop(kind: Pickup.Kind, at: Vector2) -> void:
	_since_drop = 0.0
	var pickup: Pickup = PICKUP_SCENE.instantiate()
	pickup.kind = kind
	if kind == Pickup.Kind.WEAPON:
		pickup.weapon = _next_weapon()
	pickup.position = at.clamp(Vector2.ONE * EDGE, ScreenFit.arena_size - Vector2.ONE * EDGE).round()
	# Deferred: kills happen inside physics callbacks, where areas cannot be added.
	spawned.emit.call_deferred(pickup)


## One of each kind on the ground at a time, and medkits only for the hurt.
func _can_drop(kind: Pickup.Kind, at: Vector2) -> bool:
	for pickup: Pickup in get_tree().get_nodes_in_group(&"pickups"):
		if pickup.kind == kind:
			return false
	match kind:
		Pickup.Kind.WEAPON:
			var armed := target.gun.weapon != target.gun.default_weapon
			return not armed or at.distance_to(target.position) > SWAP_DISTANCE
		Pickup.Kind.MEDKIT:
			return target.health < target.max_health
	return true


## Shuffled bag: every weapon shows up once before any repeats.
## The one in the player's hands is put off, since it would bring nothing new.
func _next_weapon() -> WeaponType:
	if _bag.is_empty():
		_bag = weapons.duplicate()
		_bag.shuffle()
	if _bag.back() == target.gun.weapon and _bag.size() > 1:
		_bag.push_front(_bag.pop_back())
	return _bag.pop_back()
