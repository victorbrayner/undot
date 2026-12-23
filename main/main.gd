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
@onready var _arena: Arena = $Arena
@onready var _effects: Node2D = $Effects
@onready var _camera: ShakeCamera = $Camera
@onready var _hud: Hud = $Hud
@onready var _menu: Menu = $Menu


func _ready() -> void:
	_player.gun.fired.connect(_projectiles.add_child)
	_player.gun.shot.connect(_on_shot)
	_player.hurt.connect(_on_player_hurt)
	_player.died.connect(_on_player_died)
	_player.picked_up.connect(Sfx.play.bind(&"pickup"))
	_projectiles.child_entered_tree.connect(_on_projectile_added)
	_spawner.spawned.connect(_on_enemy_spawned)
	_spawner.horde_started.connect(Sfx.play.bind(&"horde"))
	_pickup_spawner.spawned.connect(_pickups.add_child)
	if OS.has_feature("web"):
		JavaScriptBridge.pwa_update_available.connect(_on_web_update)
	_player.position = (_arena.size / 2.0).round()
	ScreenFit.changed.connect(_on_screen_changed)
	_on_screen_changed()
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


func _on_screen_changed() -> void:
	_camera.position = -ScreenFit.arena_origin
	# Nothing has happened yet on the title, so rebuild the arena in the new shape.
	if _state == State.TITLE and is_node_ready() and ScreenFit.best_arena_size() != _arena.size:
		_seen_title = false
		get_tree().reload_current_scene.call_deferred()


func _on_menu_confirmed() -> void:
	if _state == State.GAME_OVER:
		get_tree().reload_current_scene()
	else:
		_play()


func _on_enemy_spawned(enemy: Enemy) -> void:
	enemy.died.connect(_on_enemy_died)
	_enemies.add_child(enemy)


func _on_shot(weapon: WeaponType) -> void:
	Sfx.play(weapon.sound, -9.0)
	_camera.shake(weapon.shake)


func _on_projectile_added(node: Node) -> void:
	if node is Explosion:
		Sfx.play(&"explosion", -3.0)
		_camera.shake(4.0)
		_arena.scorch(node.position, node.radius)


func _on_enemy_died(enemy: Enemy) -> void:
	Sfx.play(&"splat", -8.0)
	_arena.splat(enemy.position, enemy.type.radius)
	_burst(enemy.position, enemy.type.color, 4 + enemy.type.radius)
	if _state != State.PLAYING:
		return
	score += enemy.type.score
	_hud.show_score(score)


func _burst(at: Vector2, color: Color, amount: int) -> void:
	var burst := Burst.new()
	burst.position = at
	burst.color = color
	burst.amount = amount
	_effects.add_child(burst)


func _on_player_hurt() -> void:
	Sfx.play(&"hurt")
	_camera.shake(3.0)
	for pad in Input.get_connected_joypads():
		Input.start_joy_vibration(pad, 0.4, 0.6, 0.15)


func _on_player_died() -> void:
	_state = State.DYING
	Sfx.play(&"death")
	_camera.shake(5.0)
	_arena.splat(_player.position, 9)
	_burst(_player.position, Color("86b4c2"), 24)
	_spawner.set_physics_process(false)
	_pickup_spawner.set_physics_process(false)
	await get_tree().create_timer(DEATH_DELAY).timeout
	_state = State.GAME_OVER
	_hud.hide()
	var record := "NEW BEST!" if HighScore.submit(score) else _best_line()
	var time := Hud.format_time(_spawner.elapsed)
	_menu.open("GAME OVER", "SCORE %d\nTIME %s\n%s" % [score, time, record], "PRESS TO PLAY AGAIN")


## Installed web versions run from a cache. Reload into the new one, but never mid-run.
func _on_web_update() -> void:
	if _state == State.TITLE:
		JavaScriptBridge.pwa_update()


func _best_line() -> String:
	return "BEST %d" % HighScore.best()


func _how_to_play() -> String:
	if DisplayServer.is_touchscreen_available():
		return "LEFT THUMB MOVES\nRIGHT THUMB SHOOTS"
	return "WASD MOVES, MOUSE SHOOTS\nOR USE BOTH GAMEPAD STICKS"
