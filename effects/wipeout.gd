class_name Wipeout
extends Node2D
## A ring that sweeps the whole arena from where it starts, killing every zombie it reaches.
## Bosses only lose half of the health they have left.

signal finished

const SPEED := 620.0
const COLOR := Color("e6dfc0")
const WIDTH := 5.0

var boss_type: EnemyType

var _radius := 0.0
var _reach := 0.0
var _halved: Array[Enemy] = []


func _ready() -> void:
	z_index = 5
	var size := ScreenFit.arena_size
	for corner: Vector2 in [Vector2.ZERO, Vector2(size.x, 0), Vector2(0, size.y), size]:
		_reach = maxf(_reach, position.distance_to(corner))
	# Zombies under the border are past the corners.
	_reach += Spawner.MARGIN * 2.0


func _physics_process(delta: float) -> void:
	_radius += SPEED * delta
	for enemy: Enemy in get_tree().get_nodes_in_group(Enemy.GROUP):
		if position.distance_to(enemy.position) >= _radius:
			continue
		if enemy.type == boss_type:
			if enemy not in _halved:
				_halved.append(enemy)
				enemy.take_damage(enemy.health / 2.0)
		else:
			# As with the bomb, its victims score but leave nothing behind.
			enemy.has_loot = false
			enemy.take_damage(enemy.health)
	queue_redraw()
	if _radius >= _reach:
		finished.emit()
		queue_free()


func _draw() -> void:
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 96, COLOR, WIDTH)
	draw_arc(Vector2.ZERO, maxf(_radius - WIDTH * 2.0, 0.0), 0.0, TAU, 96, Color(COLOR, 0.35), WIDTH)
