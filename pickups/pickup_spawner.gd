class_name PickupSpawner
extends Node
## Decides what killed zombies leave behind, and drops a weapon somewhere every few seconds.
## Only weapons come with time: everything else has to be fought for.

signal spawned(pickup: Pickup)

const PICKUP_SCENE := preload("res://pickups/pickup.tscn")
const EDGE := 14.0
## Shares of full health below which kills leave more medkits.
const HURT := 0.5
const CRITICAL := 0.2
## A weapon never lands this close to an armed player, who would swap by accident.
const SWAP_DISTANCE := 40.0
## Weapons that come with time land at least this far, so they are worth a trip.
const MIN_PLAYER_DISTANCE := 45.0

@export var weapons: Array[WeaponType] = []
@export var target: Player
## Seconds until the first weapon that comes with time, and between the next ones.
@export var first_weapon_at := 5.0
@export var weapon_every := 9.0
## Chance of a kill leaving a weapon while the player only has the pistol.
@export var rescue_chance := 0.2
## Chance of a kill leaving a medkit while health is below half, and below a fifth.
@export var hurt_chance := 0.08
@export var critical_chance := 0.2
## Chance of a kill leaving anything otherwise.
@export var chance := 0.1
## Seconds between drops, so fast weapons do not flood the floor.
@export var min_gap := 3.0
## Relative chance of each kind.
@export var weights: Dictionary[Pickup.Kind, float] = {
	Pickup.Kind.WEAPON: 5.0,
	Pickup.Kind.MEDKIT: 4.0,
	Pickup.Kind.BOMB: 1.5,
	Pickup.Kind.FREEZE: 1.5,
	Pickup.Kind.SHIELD: 1.5,
	Pickup.Kind.WIPEOUT: 0.06,
}

var _since_drop := 0.0
var _until_weapon := 0.0
var _bag: Array[WeaponType] = []


func _ready() -> void:
	_until_weapon = first_weapon_at


func _physics_process(delta: float) -> void:
	_since_drop += delta
	_until_weapon -= delta
	if _until_weapon <= 0.0:
		_until_weapon += weapon_every
		_place(Pickup.Kind.WEAPON, _far_point(), true)


## Call for every kill that may leave something. Tougher zombies have more [param loot]:
## it multiplies the chances and shortens the wait since the last drop.
func roll(at: Vector2, loot := 1.0) -> void:
	var health := target.health / target.max_health
	# In danger, help does not wait for the gap between drops.
	if _since_drop < min_gap / loot and health >= CRITICAL:
		return
	var medkit_chance := critical_chance if health < CRITICAL else hurt_chance if health < HURT else 0.0
	if randf() < medkit_chance * loot and _can_drop(Pickup.Kind.MEDKIT, at):
		drop(Pickup.Kind.MEDKIT, at)
		return
	if _since_drop < min_gap / loot:
		return
	var unarmed := target.gun.weapon == target.gun.default_weapon
	if unarmed and _can_drop(Pickup.Kind.WEAPON, at) and randf() < rescue_chance * loot:
		drop(Pickup.Kind.WEAPON, at)
	elif randf() < chance * loot:
		var kinds := weights.keys().filter(_can_drop.bind(at))
		if not kinds.is_empty():
			var odds := PackedFloat32Array(kinds.map(func(kind: Pickup.Kind) -> float: return weights[kind]))
			drop(kinds[RandomNumberGenerator.new().rand_weighted(odds)], at)


func drop(kind: Pickup.Kind, at: Vector2) -> void:
	_since_drop = 0.0
	_place(kind, at, false)


## A bomb, a freeze or a shield, as a prize.
func drop_power(at: Vector2) -> void:
	var kinds := [Pickup.Kind.BOMB, Pickup.Kind.FREEZE, Pickup.Kind.SHIELD].filter(_can_drop.bind(at))
	if not kinds.is_empty():
		drop(kinds.pick_random(), at)


func _place(kind: Pickup.Kind, at: Vector2, timed: bool) -> void:
	var pickup: Pickup = PICKUP_SCENE.instantiate()
	pickup.kind = kind
	pickup.timed = timed
	if kind == Pickup.Kind.WEAPON:
		pickup.weapon = _next_weapon()
	pickup.position = at.clamp(Vector2.ONE * EDGE, ScreenFit.arena_size - Vector2.ONE * EDGE).round()
	# Deferred: kills happen inside physics callbacks, where areas cannot be added.
	spawned.emit.call_deferred(pickup)


func _far_point() -> Vector2:
	var area := Rect2(Vector2.ZERO, ScreenFit.arena_size).grow(-EDGE)
	var point := Vector2.ZERO
	for attempt in 8:
		point = area.position + Vector2(randf(), randf()) * area.size
		if point.distance_to(target.position) > MIN_PLAYER_DISTANCE:
			break
	return point


## One of each kind on the ground at a time, and medkits only for the hurt.
## Weapons that came with time do not count, or they would hold back the ones from kills.
func _can_drop(kind: Pickup.Kind, at: Vector2) -> bool:
	for pickup: Pickup in get_tree().get_nodes_in_group(&"pickups"):
		if pickup.kind == kind and not pickup.timed:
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
