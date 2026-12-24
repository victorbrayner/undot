class_name Explosion
extends Node2D
## Hurts every zombie around it once and clears enemy shots, then burns out.

const DURATION := 0.28
const KNOCKBACK := 160.0
const COLORS: Array[Color] = [
	Color("e6dfc0"), Color("d8cd9c"), Color("bd8246"), Color("8c4a37"), Color("40383699"),
]

var radius := 30.0
var damage := 8.0
## Whether its victims may leave something behind.
var loot := true
## Drawn as a spreading shockwave. Big blasts would otherwise hide the arena.
var is_wave := false

var _age := 0.0


func _ready() -> void:
	for enemy: Enemy in get_tree().get_nodes_in_group(Enemy.GROUP):
		if position.distance_to(enemy.position) < radius + enemy.type.radius:
			enemy.has_loot = loot
			enemy.take_damage(damage, position.direction_to(enemy.position) * KNOCKBACK)
			enemy.has_loot = true
	for shot: EnemyShot in get_tree().get_nodes_in_group(EnemyShot.GROUP):
		if position.distance_to(shot.position) < radius:
			shot.pop()


func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var progress := clampf(_age / DURATION, 0.0, 0.999)
	var r := int(radius * minf(0.5 + progress, 1.0))
	var hollow := int(r * maxf(progress - 0.35, 0.0) * 1.4)
	if is_wave:
		r = int(radius * sqrt(progress))
		hollow = int(r * lerpf(0.75, 0.97, progress))
	var color := COLORS[int(progress * COLORS.size())]
	for y in range(-r, r + 1):
		var half := int(sqrt(r * r - y * y))
		var gap := int(sqrt(maxf(hollow * hollow - y * y, 0.0)))
		if gap == 0:
			draw_rect(Rect2(-half, y, half * 2 + 1, 1), color)
		else:
			draw_rect(Rect2(-half, y, half - gap, 1), color)
			draw_rect(Rect2(gap + 1, y, half - gap, 1), color)
