class_name Spawner
extends Node
## Endless, ever faster stream of zombies, with a burst of them every so often.

signal spawned(enemy: Enemy)
signal horde_warned(seconds: float)
signal boss_warned(seconds: float)
signal boss_spawned(boss: Enemy)

const ENEMY_SCENE := preload("res://enemies/enemy.tscn")
## Zombies start hidden under the arena border and walk in.
const MARGIN := 12.0
const SAFE_DISTANCE := 70.0
const BOSS_WARNING := 3.0
const HORDE_WARNING := 2.5
## Zombies come this much slower during a boss fight.
const BOSS_RELIEF := 1.7
## Each boss is this much tougher than the one before.
const BOSS_GROWTH := 0.5

@export var types: Array[EnemyType] = []
@export var target: Player
## Keeps the crowd within what a phone can simulate.
@export var max_alive := 110
@export var first_interval := 0.65
@export var last_interval := 0.14
## Seconds until spawning reaches its fastest.
@export var ramp_time := 480.0
@export var horde_every := 40.0
@export var horde_size := 6
## Seconds for hordes to grow by one zombie.
@export var horde_growth := 30.0
@export var boss_type: EnemyType
@export var first_boss_at := 180.0
## Seconds from the end of a boss fight to the next one.
@export var boss_every := 100.0

var elapsed := 0.0

var _until_spawn := 0.6
var _until_horde := 40.0
var _held := 0.0
var _until_boss := 0.0
var _bosses := 0
var _boss: Enemy


func _ready() -> void:
	_until_horde = horde_every
	_until_boss = first_boss_at
	for type: EnemyType in types + [boss_type]:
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
		_until_spawn += interval() * (BOSS_RELIEF if is_instance_valid(_boss) else 1.0)
		spawn(_pick_type())
	# Hordes and the next boss wait until this one is dead.
	if is_instance_valid(_boss):
		return
	_update_boss(delta)
	var before := _until_horde
	_until_horde -= delta
	if before > HORDE_WARNING and _until_horde <= HORDE_WARNING:
		horde_warned.emit(HORDE_WARNING)
	if _until_horde <= 0.0:
		_until_horde += horde_every
		for i in horde_size + int(elapsed / horde_growth):
			spawn(_pick_type())


func _update_boss(delta: float) -> void:
	var before := _until_boss
	_until_boss -= delta
	if before > BOSS_WARNING and _until_boss <= BOSS_WARNING:
		boss_warned.emit(BOSS_WARNING)
	if _until_boss <= 0.0:
		_until_boss = boss_every
		_boss = _create(boss_type, health_scale() * (1.0 + BOSS_GROWTH * _bosses))
		_bosses += 1
		# A horde already announced waits too, and is announced again.
		_until_horde = maxf(_until_horde, HORDE_WARNING + 0.5)
		spawned.emit(_boss)
		boss_spawned.emit(_boss)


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
	spawned.emit(_create(type, health_scale()))


func _create(type: EnemyType, health: float) -> Enemy:
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.setup(type, target, health)
	enemy.position = _spawn_point()
	return enemy


func _pick_type() -> EnemyType:
	var unlocked := types.filter(_is_available)
	var weights := PackedFloat32Array(unlocked.map(func(t: EnemyType) -> float: return t.weight))
	return unlocked[RandomNumberGenerator.new().rand_weighted(weights)]


func _is_available(type: EnemyType) -> bool:
	if type.unlock_time > elapsed:
		return false
	if type.max_alive == 0:
		return true
	var alive := 0
	for enemy: Enemy in get_tree().get_nodes_in_group(Enemy.GROUP):
		alive += int(enemy.type == type)
	return alive < type.max_alive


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
