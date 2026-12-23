class_name Hud
extends CanvasLayer
## What the player reads during a run. It only displays; the run lives in main.gd.

signal pause_pressed

@onready var _health_bar: Control = %HealthBar
@onready var _weapon: Label = %Weapon
@onready var _time: Label = %Time
@onready var _score: Label = %Score


func _ready() -> void:
	%PauseButton.pressed.connect(pause_pressed.emit)


func track(player: Player) -> void:
	player.health_changed.connect(_health_bar.set_health)
	player.gun.ammo_changed.connect(func(_ammo: int) -> void: _show_gun(player.gun))
	_show_gun(player.gun)


func show_time(seconds: float) -> void:
	_time.text = format_time(seconds)


func show_score(score: int) -> void:
	_score.text = str(score)


static func format_time(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


func _show_gun(gun: Gun) -> void:
	_weapon.text = gun.weapon.display_name
	if gun.weapon.ammo > 0:
		_weapon.text += " %d" % gun.ammo
