class_name Spawner
extends Node
## Endless, ever faster stream of zombies, with a burst of them every so often.

signal spawned(enemy: Enemy)
signal horde_started

const ENEMY_SCENE := preload("res://enemies/enemy.tscn")
## Zombies start hidden under the arena border and walk in.
const MARGIN := 12.0
const SAFE_DISTANCE := 70.0

@export var types: Array[EnemyType] = []
@export var target: Player
## Keeps the crowd within what a phone can simulate.
@export var max_alive := 110
@export var first_interval := 0.65
@export var last_interval := 0.14
## Seconds until spawning reaches its fastest.
@export var ramp_time := 360.0
@export var horde_every := 40.0

var elapsed := 0.0

var _until_spawn := 0.6
var _until_horde := 40.0
var _held := 0.0


func _ready() -> void:
	_until_horde = horde_every
	for type in types:
		PixelDisc.prepare(type.radius, type.color, type.shade)


## Keeps new zombies out for a while. The clock goes on.
func hold(seconds: float) -> void:
	_held = seconds


func _physics_process(delta: float) -> void:
	elapsed += delta
	if _held > 0.0:
		_held -= delta
		return
	_until_spawn -= delta
	if _until_spawn <= 0.0:
		_until_spawn += interval()
		spawn(_pick_type())
	_until_horde -= delta
	if _until_horde <= 0.0:
		_until_horde += horde_every
		horde_started.emit()
		for i in 10 + int(elapsed / 20.0):
			spawn(_pick_type())


func interval() -> float:
	var base := lerpf(first_interval, last_interval, minf(elapsed / ramp_time, 1.0))
	# Larger arenas give more room to run, so they get more zombies.
	return base * sqrt(Arena.BASE_AREA / (ScreenFit.arena_size.x * ScreenFit.arena_size.y))


## From halfway up the ramp, zombies keep getting tougher so no run lasts forever.
func health_scale() -> float:
	return 1.0 + maxf(elapsed - ramp_time * 0.5, 0.0) / ramp_time


func spawn(type: EnemyType) -> void:
	if get_tree().get_node_count_in_group(Enemy.GROUP) >= max_alive:
		return
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.setup(type, target, health_scale())
	enemy.position = _spawn_point()
	spawned.emit(enemy)


func _pick_type() -> EnemyType:
	var unlocked := types.filter(func(t: EnemyType) -> bool: return t.unlock_time <= elapsed)
	var weights := PackedFloat32Array(unlocked.map(func(t: EnemyType) -> float: return t.weight))
	return unlocked[RandomNumberGenerator.new().rand_weighted(weights)]


func _spawn_point() -> Vector2:
	var point := Vector2.ZERO
	for attempt in 8:
		point = _random_edge_point()
		if point.distance_to(target.position) > SAFE_DISTANCE:
			break
	return point


func _random_edge_point() -> Vector2:
	var size := ScreenFit.arena_size
	var along := randf() * (size.x + size.y)
	var far_side := randf() < 0.5
	if along < size.x:
		return Vector2(along, size.y + MARGIN if far_side else -MARGIN)
	return Vector2(size.x + MARGIN if far_side else -MARGIN, along - size.x)
