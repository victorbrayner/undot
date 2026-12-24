class_name Combo
extends Node
## Score multiplier. Kills raise it, time wears it down, faster the higher it is,
## and getting hit costs a whole level.

signal changed(multiplier: int, progress: float)

const KILLS_PER_LEVEL := 10.0
const MAX_MULTIPLIER := 5

## Kills lost per second, at rest and for each kill in the combo.
@export var decay := 0.5
@export var decay_per_kill := 0.06

var _kills := 0.0


func _physics_process(delta: float) -> void:
	if _kills > 0.0:
		_set_kills(_kills - (decay + _kills * decay_per_kill) * delta)


func add_kill() -> void:
	_set_kills(_kills + 1.0)


func lose_level() -> void:
	_set_kills(_kills - KILLS_PER_LEVEL)


func multiplier() -> int:
	return mini(1 + int(_kills / KILLS_PER_LEVEL), MAX_MULTIPLIER)


func _set_kills(kills: float) -> void:
	_kills = clampf(kills, 0.0, KILLS_PER_LEVEL * MAX_MULTIPLIER)
	changed.emit(multiplier(), _kills / KILLS_PER_LEVEL - multiplier() + 1)
