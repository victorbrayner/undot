extends Node2D
## Wires the pieces of a run together.

@onready var _player: Player = $Player
@onready var _projectiles: Node2D = $Projectiles


func _ready() -> void:
	_player.fired.connect(_projectiles.add_child)
