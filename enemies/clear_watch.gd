class_name ClearWatch
extends Node
## Notices when the player wipes out a crowd: no zombie left in sight, after there were many.

signal cleared(crowd: int)

## Fewer than this at once, and an empty arena is nothing special: it happens all the time
## early in a run.
@export var min_crowd := 15

## Most zombies in sight at once since the arena was last empty.
var _crowd := 0


func _physics_process(_delta: float) -> void:
	var in_sight := 0
	for enemy: Enemy in get_tree().get_nodes_in_group(Enemy.GROUP):
		if not enemy.is_queued_for_deletion() and _is_in_sight(enemy):
			in_sight += 1
	_crowd = maxi(_crowd, in_sight)
	if in_sight == 0:
		if _crowd >= min_crowd:
			cleared.emit(_crowd)
		_crowd = 0


## Starts over, e.g. when the crowd did not fall to the player's own skill.
func forget() -> void:
	_crowd = 0


## Zombies still under the border do not count: the player could not have shot them.
func _is_in_sight(enemy: Enemy) -> bool:
	return Rect2(Vector2.ZERO, ScreenFit.arena_size).grow(enemy.type.radius - 2.0).has_point(enemy.position)
