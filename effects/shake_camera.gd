class_name ShakeCamera
extends Camera2D
## Shakes by whole pixels and settles quickly, so aiming never suffers.

const DECAY := 14.0
const MAX_STRENGTH := 5.0

var _strength := 0.0


func shake(strength: float) -> void:
	_strength = minf(maxf(_strength, strength), MAX_STRENGTH)


func _process(delta: float) -> void:
	_strength = maxf(_strength - DECAY * delta, 0.0)
	offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _strength
	offset = offset.round()
