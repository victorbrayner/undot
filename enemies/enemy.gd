class_name Enemy
extends RigidBody2D
## Walks at its target and, depending on its type, spits or charges. It is a RigidBody2D so
## the physics engine sorts out the crowd: zombies jostle, and heavy ones push light ones aside.

signal died(enemy: Enemy)
signal spat(shot: EnemyShot)
signal charged
## A charge ended, after sliding from there to where it is now.
signal skidded(enemy: Enemy, from: Vector2)

const GROUP := &"enemies"
const SHOT_SCENE := preload("res://enemies/enemy_shot.tscn")
## How fast it returns to walking speed after a knockback, in px/s².
const ACCELERATION := 260.0
const REACH := 1.5
## Divided by the radius: small zombies turn quickly, giants lumber around.
const TURNING := 40.0
const FLASH_TIME := 0.06
## Between hits from a shielded player.
const RAM_GAP := 0.4
const FROZEN_TINT := Color(0.62, 0.95, 1.35)
const WINDUP_TINT := Color(1.6, 1.25, 1.1)
const TELEGRAPH_COLOR := Color("b5573f88")

var type: EnemyType
var target: Player
var health := 1.0
var max_health := 1.0
var has_loot := true

var _frozen := 0.0
var _until_spit := 0.0
var _until_charge := 0.0
var _windup := 0.0
var _dash := 0.0
var _dash_direction := Vector2.ZERO
var _dash_from := Vector2.ZERO
var _until_ram := 0.0

@onready var _body: PixelDisc = $Body
@onready var _collision: CollisionShape2D = $Collision


## Call before adding to the tree.
func setup(enemy_type: EnemyType, chased: Player, health_scale := 1.0) -> void:
	type = enemy_type
	target = chased
	max_health = type.health * health_scale
	health = max_health
	mass = type.mass
	# Different starting points, so a group does not act in unison.
	_until_spit = type.spit_every * randf_range(0.4, 1.0)
	_until_charge = type.charge_every * randf_range(0.2, 0.6)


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
	_until_ram -= delta
	if _frozen > 0.0:
		_frozen -= delta
		linear_velocity = Vector2.ZERO
		if target.is_shielded() and _is_touching():
			_take_ram()
		if _frozen <= 0.0:
			_body.self_modulate = WINDUP_TINT if _windup > 0.0 else Color.WHITE
		return
	if not target.is_alive():
		_stop_charging()
		linear_velocity = linear_velocity.move_toward(Vector2.ZERO, ACCELERATION * delta)
		return
	if _is_touching():
		_bite()
		if health <= 0.0:
			return
	if type.spit_every > 0.0:
		_update_spit(delta)
	if type.charge_every > 0.0 and _update_charge(delta):
		return
	_body.face(global_position.direction_to(target.global_position))
	linear_velocity = linear_velocity.move_toward(_walk(), ACCELERATION * delta)


func _draw() -> void:
	if _windup > 0.0:
		var reach := type.radius + type.charge_speed * type.charge_time
		draw_dashed_line(_dash_direction * (type.radius + 3), _dash_direction * reach, TELEGRAPH_COLOR, 1.0, 4.0)


func _is_touching() -> bool:
	var contact := type.radius + target.radius + REACH
	return global_position.distance_squared_to(target.global_position) < contact * contact


## Both get hurt.
func _bite() -> void:
	if target.take_damage(type.damage) or target.is_shielded():
		_take_ram()


func _take_ram() -> void:
	if _until_ram <= 0.0 and target.is_alive():
		_until_ram = RAM_GAP
		take_damage(Player.RAM_DAMAGE, target.global_position.direction_to(global_position) * Player.RAM_KNOCKBACK)


func _walk() -> Vector2:
	var heading := global_position.direction_to(target.global_position)
	if type.keep_distance > 0.0 and _is_inside():
		var distance := global_position.distance_to(target.global_position)
		if distance < type.keep_distance * 0.7:
			heading = -heading
		elif distance < type.keep_distance:
			heading = Vector2.ZERO
	return heading * type.speed


func _update_spit(delta: float) -> void:
	_until_spit -= delta
	if _until_spit > 0.0 or _windup > 0.0 or _dash > 0.0 or not _is_inside():
		return
	_until_spit = type.spit_every
	var heading := global_position.direction_to(target.global_position)
	for i in type.spit_count:
		var shot: EnemyShot = SHOT_SCENE.instantiate()
		shot.velocity = heading.rotated(TAU * i / type.spit_count) * type.spit_speed
		shot.damage = type.spit_damage
		shot.position = position + shot.velocity.normalized() * type.radius
		spat.emit(shot)


## Stops, shows where it is going, then dashes there. Returns whether it is busy with that.
func _update_charge(delta: float) -> bool:
	if _dash > 0.0:
		_dash -= delta
		linear_velocity = _dash_direction * type.charge_speed
		var leaving := not _is_inside() and _dash_direction.dot(ScreenFit.arena_size / 2.0 - position) < 0.0
		if _dash <= 0.0 or leaving:
			skidded.emit(self, _dash_from)
			_stop_charging()
		return true
	if _windup > 0.0:
		_windup -= delta
		linear_velocity = Vector2.ZERO
		if _windup <= 0.0:
			_dash = type.charge_time
			_dash_from = position
			_body.self_modulate = Color.WHITE
			queue_redraw()
			charged.emit()
		return true
	_until_charge -= delta
	if _until_charge > 0.0 or not _is_inside() \
			or global_position.distance_to(target.global_position) > type.charge_range:
		return false
	_windup = type.charge_windup
	_dash_direction = global_position.direction_to(target.global_position)
	_body.face(_dash_direction)
	_body.self_modulate = WINDUP_TINT
	queue_redraw()
	return true


func _stop_charging() -> void:
	_dash = 0.0
	_windup = 0.0
	_until_charge = type.charge_every
	_body.self_modulate = Color.WHITE
	queue_redraw()


func _is_inside() -> bool:
	return Rect2(Vector2.ZERO, ScreenFit.arena_size).grow(-type.radius - 4.0).has_point(position)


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
