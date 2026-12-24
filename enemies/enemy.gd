class_name Enemy
extends RigidBody2D
## Walks straight at its target. It is a RigidBody2D so the physics engine sorts out
## the crowd: zombies jostle, and heavy ones push light ones aside.

signal died(enemy: Enemy)

const GROUP := &"enemies"
## How fast it returns to walking speed after a knockback, in px/s².
const ACCELERATION := 260.0
const REACH := 1.5
## Divided by the radius: small zombies turn quickly, giants lumber around.
const TURNING := 40.0
const FLASH_TIME := 0.06
const FROZEN_TINT := Color(0.62, 0.95, 1.35)

var type: EnemyType
var target: Player
var health := 1.0
var has_loot := true

var _frozen := 0.0

@onready var _body: PixelDisc = $Body
@onready var _collision: CollisionShape2D = $Collision


## Call before adding to the tree.
func setup(enemy_type: EnemyType, chased: Player, health_scale := 1.0) -> void:
	type = enemy_type
	target = chased
	health = type.health * health_scale
	mass = type.mass


func _ready() -> void:
	add_to_group(GROUP)
	_body.radius = type.radius
	_body.color = type.color
	_body.shade = type.shade
	_body.turn_speed = TURNING / type.radius
	_body.snap_to(target.global_position - global_position)
	var shape := CircleShape2D.new()
	shape.radius = type.radius
	_collision.shape = shape


func freeze_for(seconds: float) -> void:
	_frozen = seconds
	_body.self_modulate = FROZEN_TINT


func _physics_process(delta: float) -> void:
	if _frozen > 0.0:
		_frozen -= delta
		linear_velocity = Vector2.ZERO
		if _frozen <= 0.0:
			_body.self_modulate = Color.WHITE
		return
	var walk := Vector2.ZERO
	if target and target.is_alive():
		walk = global_position.direction_to(target.global_position) * type.speed
		var contact := type.radius + target.radius + REACH
		if global_position.distance_squared_to(target.global_position) < contact * contact:
			target.take_damage(type.damage)
	_body.face(walk)
	linear_velocity = linear_velocity.move_toward(walk, ACCELERATION * delta)


func take_damage(amount: float, impulse := Vector2.ZERO) -> void:
	if health <= 0.0:
		return
	health -= amount
	linear_velocity += impulse / mass
	if health <= 0.0:
		died.emit(self)
		queue_free()
		return
	_body.modulate = Color(1.8, 1.8, 1.8)
	create_tween().tween_property(_body, "modulate", Color.WHITE, FLASH_TIME)
