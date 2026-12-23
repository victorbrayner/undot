extends Node2D
## One run, from the title screen to game over.

enum State { TITLE, PLAYING, PAUSED, DYING, GAME_OVER }

const DEATH_DELAY := 1.2

## After the first run, playing again skips the title.
static var _seen_title := false

var score := 0

var _state := State.TITLE

@onready var _player: Player = $Player
@onready var _pickups: Node2D = $Pickups
@onready var _enemies: Node2D = $Enemies
@onready var _projectiles: Node2D = $Projectiles
@onready var _spawner: Spawner = $Spawner
@onready var _pickup_spawner: PickupSpawner = $PickupSpawner
@onready var _hud: Hud = $Hud
@onready var _menu: Menu = $Menu


func _ready() -> void:
	_player.gun.fired.connect(_projectiles.add_child)
	_player.died.connect(_on_player_died)
	_spawner.spawned.connect(_on_enemy_spawned)
	_pickup_spawner.spawned.connect(_pickups.add_child)
	_hud.track(_player)
	_hud.pause_pressed.connect(_pause)
	_menu.confirmed.connect(_on_menu_confirmed)
	if _seen_title:
		_play()
	else:
		_seen_title = true
		_hud.hide()
		get_tree().paused = true
		_menu.open("UNDOT", "%s\n%s" % [_how_to_play(), _best_line()], "PRESS TO START")


func _process(_delta: float) -> void:
	if _state == State.PLAYING:
		_hud.show_time(_spawner.elapsed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_pause()


func _play() -> void:
	_state = State.PLAYING
	_hud.show()
	get_tree().paused = false


func _pause() -> void:
	if _state != State.PLAYING:
		return
	_state = State.PAUSED
	get_tree().paused = true
	_menu.open("PAUSED", "", "PRESS TO RESUME")


func _on_menu_confirmed() -> void:
	if _state == State.GAME_OVER:
		get_tree().reload_current_scene()
	else:
		_play()


func _on_enemy_spawned(enemy: Enemy) -> void:
	enemy.died.connect(_on_enemy_died)
	_enemies.add_child(enemy)


func _on_enemy_died(enemy: Enemy) -> void:
	if _state != State.PLAYING:
		return
	score += enemy.type.score
	_hud.show_score(score)


func _on_player_died() -> void:
	_state = State.DYING
	_spawner.set_physics_process(false)
	_pickup_spawner.set_physics_process(false)
	await get_tree().create_timer(DEATH_DELAY).timeout
	_state = State.GAME_OVER
	_hud.hide()
	var record := "NEW BEST!" if HighScore.submit(score) else _best_line()
	var time := Hud.format_time(_spawner.elapsed)
	_menu.open("GAME OVER", "SCORE %d\nTIME %s\n%s" % [score, time, record], "PRESS TO PLAY AGAIN")


func _best_line() -> String:
	return "BEST %d" % HighScore.best()


func _how_to_play() -> String:
	if DisplayServer.is_touchscreen_available():
		return "LEFT THUMB MOVES\nRIGHT THUMB SHOOTS"
	return "WASD MOVES, MOUSE SHOOTS\nOR USE BOTH GAMEPAD STICKS"
