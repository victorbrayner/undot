extends Node2D
## Wires the pieces of a run together.

const RESTART_DELAY := 1.5

var score := 0

@onready var _player: Player = $Player
@onready var _pickups: Node2D = $Pickups
@onready var _enemies: Node2D = $Enemies
@onready var _projectiles: Node2D = $Projectiles
@onready var _spawner: Spawner = $Spawner
@onready var _pickup_spawner: PickupSpawner = $PickupSpawner


func _ready() -> void:
	_player.gun.fired.connect(_projectiles.add_child)
	_player.died.connect(_on_player_died)
	_spawner.spawned.connect(_on_enemy_spawned)
	_pickup_spawner.spawned.connect(_pickups.add_child)


func _on_enemy_spawned(enemy: Enemy) -> void:
	enemy.died.connect(_on_enemy_died)
	_enemies.add_child(enemy)


func _on_enemy_died(enemy: Enemy) -> void:
	score += enemy.type.score


func _on_player_died() -> void:
	await get_tree().create_timer(RESTART_DELAY).timeout
	get_tree().reload_current_scene()
