class_name Player
extends CharacterBody2D
## Movement and continuous fire. Virtual joysticks and gamepad sticks share the
## same input actions; holding the left mouse button aims at the cursor.

signal health_changed(health: float, max_health: float)
signal hurt
signal died
signal picked_up

const MOVE_DEADZONE := 0.15
const AIM_DEADZONE := 0.25

@export var radius := 6.0
@export var speed := 70.0
@export var max_health := 100.0
## Seconds of protection after being hit, so a crowd cannot kill in one frame.
## A stronger hit still gets through, but only for the difference.
@export var mercy_time := 0.45

var health := max_health

var _mercy := 0.0
## Strongest hit taken during the current protection.
var _mercy_hit := 0.0
var _mouse_firing := false

@onready var gun: Gun = $Gun
@onready var _body: PixelDisc = $Body


func _ready() -> void:
	health = max_health


func is_alive() -> bool:
	return health > 0.0


func take_damage(amount: float) -> void:
	if not is_alive():
		return
	if _mercy == 0.0:
		_mercy = mercy_time
		_mercy_hit = 0.0
	if amount <= _mercy_hit:
		return
	health = maxf(health - (amount - _mercy_hit), 0.0)
	_mercy_hit = amount
	health_changed.emit(health, max_health)
	hurt.emit()
	if not is_alive():
		hide()
		set_physics_process(false)
		died.emit()


func heal(amount: float) -> void:
	health = minf(health + amount, max_health)
	health_changed.emit(health, max_health)


func _unhandled_input(event: InputEvent) -> void:
	# Godot emulates mouse clicks from touches; those must not fire.
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT \
			and click.device != InputEvent.DEVICE_ID_EMULATION:
		_mouse_firing = true


func _physics_process(delta: float) -> void:
	velocity = Input.get_vector("move_left", "move_right", "move_up", "move_down", MOVE_DEADZONE) * speed
	move_and_slide()

	_mercy = maxf(_mercy - delta, 0.0)
	_body.visible = _mercy == 0.0 or fmod(_mercy, 0.13) < 0.08

	var aim := _aim_direction()
	_body.face(aim if aim != Vector2.ZERO else velocity)
	gun.update(aim, delta)


func _aim_direction() -> Vector2:
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down", AIM_DEADZONE)
	if stick != Vector2.ZERO:
		return stick.normalized()
	_mouse_firing = _mouse_firing and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if _mouse_firing:
		return global_position.direction_to(get_global_mouse_position())
	return Vector2.ZERO
