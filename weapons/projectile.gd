class_name Projectile
extends Area2D
## Flies in a straight line until it runs out of time, hits a wall
## or goes through as many zombies as its weapon allows.

signal hit_wall(at: Vector2)
## A flame died out over the floor.
signal burned_out(at: Vector2)

const ENEMY_SHOTS_LAYER := 5

var weapon: WeaponType
var direction := Vector2.RIGHT

var _age := 0.0
var _pierce_left := 0

@onready var _collision: CollisionShape2D = $Collision


## Call before adding to the tree.
func setup(weapon_type: WeaponType, heading: Vector2) -> void:
	weapon = weapon_type
	direction = heading
	_pierce_left = weapon.pierce


func _ready() -> void:
	var shape := CircleShape2D.new()
	shape.radius = weapon.hit_radius
	_collision.shape = shape
	body_entered.connect(_on_body_entered)
	if weapon.clears_shots:
		set_collision_mask_value(ENEMY_SHOTS_LAYER, true)
		area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	position += direction * weapon.speed * delta
	_age += delta
	if _age >= weapon.lifetime:
		if weapon.is_flame:
			burned_out.emit(position)
		_finish()
	elif weapon.colors.size() > 1:
		queue_redraw()


func _draw() -> void:
	var progress := clampf(_age / weapon.lifetime, 0.0, 0.999)
	var color := weapon.colors[int(progress * weapon.colors.size())]
	if weapon.is_flame:
		var size := roundf(lerpf(1.0, 5.0, progress))
		draw_rect(Rect2(-size / 2.0, -size / 2.0 - 1.0, size, size + 2.0).abs(), color)
		draw_rect(Rect2(-size / 2.0 - 1.0, -size / 2.0, size + 2.0, size).abs(), color)
	elif weapon.length <= weapon.thickness:
		draw_rect(Rect2(-Vector2.ONE * weapon.thickness / 2.0, Vector2.ONE * weapon.thickness), color)
	else:
		draw_line(-direction * weapon.length, Vector2.ZERO, color, weapon.thickness)


func _on_body_entered(body: Node2D) -> void:
	if is_queued_for_deletion():
		return
	var enemy := body as Enemy
	if enemy == null:
		hit_wall.emit(position)
		_finish()
		return
	enemy.take_damage(weapon.damage, direction * weapon.knockback)
	if _pierce_left == 0:
		_finish()
	_pierce_left -= 1


func _on_area_entered(area: Area2D) -> void:
	var shot := area as EnemyShot
	if shot == null or is_queued_for_deletion() or shot.is_queued_for_deletion():
		return
	shot.pop()
	_finish()


func _finish() -> void:
	if weapon.explosion_radius > 0.0:
		var explosion := Explosion.new()
		explosion.radius = weapon.explosion_radius
		explosion.damage = weapon.damage * 2.0
		explosion.position = position
		add_sibling(explosion)
	queue_free()
