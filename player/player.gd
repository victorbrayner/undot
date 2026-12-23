class_name Player
extends CharacterBody2D
## Movement and continuous fire. Virtual joysticks and gamepad sticks share the
## same input actions; holding the left mouse button aims at the cursor.

## Emitted for each new bullet. Whoever listens decides where it lives in the tree.
signal fired(bullet: Bullet)
signal health_changed(health: float, max_health: float)
signal died

const BULLET_SCENE := preload("res://weapons/bullet.tscn")
const MOVE_DEADZONE := 0.15
const AIM_DEADZONE := 0.25

@export var radius := 6.0
@export var speed := 70.0
@export var max_health := 100.0
## Seconds of invulnerability after being hit, so a crowd cannot kill in one frame.
@export var mercy_time := 0.45
@export var fire_interval := 0.1
@export var muzzle_distance := 7.0

var health := max_health

var _mercy := 0.0
var _cooldown := 0.0
var _mouse_firing := false


@onready var _body: PixelDisc = $Body


func _ready() -> void:
	health = max_health


func is_alive() -> bool:
	return health > 0.0


func take_damage(amount: float) -> void:
	if not is_alive() or _mercy > 0.0:
		return
	health = maxf(health - amount, 0.0)
	_mercy = mercy_time
	health_changed.emit(health, max_health)
	if not is_alive():
		hide()
		set_physics_process(false)
		died.emit()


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
	_body.visible = _mercy == 0.0 or Engine.get_physics_frames() % 8 < 5

	_cooldown = maxf(_cooldown - delta, 0.0)
	var direction := _aim_direction()
	# The tolerance absorbs float error, which would otherwise delay a shot by one tick.
	if direction != Vector2.ZERO and _cooldown < 0.001:
		_fire(direction)
		_cooldown = fire_interval


func _aim_direction() -> Vector2:
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down", AIM_DEADZONE)
	if stick != Vector2.ZERO:
		return stick.normalized()
	_mouse_firing = _mouse_firing and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if _mouse_firing:
		return global_position.direction_to(get_global_mouse_position())
	return Vector2.ZERO


func _fire(direction: Vector2) -> void:
	var bullet: Bullet = BULLET_SCENE.instantiate()
	bullet.position = global_position + direction * muzzle_distance
	bullet.direction = direction
	fired.emit(bullet)
