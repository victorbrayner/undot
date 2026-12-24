class_name Hud
extends CanvasLayer
## What the player reads during a run. It only displays; the run lives in main.gd.
##
## Everything sits on three rows of 7 px, the height of a capital, starting at y = 11, 22
## and 33. Labels start 1 px above their row, since glyphs have an empty line on top.
## Bars start 1 px to the left of the text: their dark outline blends into the floor, and
## what the eye lines up is the color inside.

signal pause_pressed

## Arena rows covered by the HUD. It fades while the player is up there.
const COVERED_HEIGHT := 42.0
const FADED := 0.3
## Keeps the text out of the rounded corners of phones.
const CORNER_MARGIN := Vector2(10, 3)

var _player: Player

@onready var _arena: Control = $Arena
@onready var _health_bar: Control = %HealthBar
@onready var _weapon: Label = %Weapon
@onready var _time: Label = %Time
@onready var _score: Label = %Score
@onready var _combo: Control = %Combo
@onready var boss_bar: Control = %BossBar
@onready var horde_alert: Label = %HordeAlert


func _ready() -> void:
	%PauseButton.pressed.connect(pause_pressed.emit)
	ScreenFit.changed.connect(_place)
	_place()


func _place() -> void:
	var margin := CORNER_MARGIN if ScreenFit.has_cutout else Vector2.ZERO
	_arena.position = ScreenFit.arena_origin + margin
	_arena.size = ScreenFit.arena_size - Vector2(margin.x * 2.0, margin.y)


func _process(delta: float) -> void:
	var covering := _player != null and _player.position.y < COVERED_HEIGHT
	_arena.modulate.a = move_toward(_arena.modulate.a, FADED if covering else 1.0, 5.0 * delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _player:
		_show_gun(_player.gun)


func track(player: Player) -> void:
	_player = player
	player.health_changed.connect(_health_bar.set_health)
	player.gun.ammo_changed.connect(func(_ammo: int) -> void: _show_gun(player.gun))
	_show_gun(player.gun)


func show_time(seconds: float) -> void:
	_time.text = format_time(seconds)


func show_score(score: int) -> void:
	_score.text = str(score)


func show_combo(multiplier: int, progress: float) -> void:
	_combo.show_combo(multiplier, progress)


static func format_time(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


func _show_gun(gun: Gun) -> void:
	_weapon.text = tr(gun.weapon.display_name)
	if gun.weapon.ammo > 0:
		_weapon.text += " %d" % gun.ammo
