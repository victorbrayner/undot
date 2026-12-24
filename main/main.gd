extends Node2D
## One run, from the title screen to game over.

enum State { TITLE, PLAYING, PAUSED, DYING, GAME_OVER }

const DEATH_DELAY := 1.2
const BOMB_RADIUS := 95.0
const BOMB_DAMAGE := 30.0
const FREEZE_TIME := 5.0
## Seconds without new zombies after a boss dies.
const BOSS_RESPITE := 4.0
## For wiping out a crowd: points for each zombie it had, times the combo, and a respite.
const CLEAR_POINTS := 25
const CLEAR_RESPITE := 3.0
const GOLD := Color("d8cd9c")

## After the first run, playing again skips the title.
static var _seen_title := false

var score := 0

var _state := State.TITLE
var _kills := 0
## What the player is holding: "touch", "gamepad" or "mouse", as the leaderboard calls them.
var _input_kind := "mouse"
var _shots_by_input := {}

@onready var combo: Combo = $Combo
@onready var _player: Player = $Player
@onready var _pickups: Node2D = $Pickups
@onready var _enemies: Node2D = $Enemies
@onready var _projectiles: Node2D = $Projectiles
@onready var _spawner: Spawner = $Spawner
@onready var _pickup_spawner: PickupSpawner = $PickupSpawner
@onready var _clear_watch: ClearWatch = $ClearWatch
@onready var _arena: Arena = $Arena
@onready var _effects: Node2D = $Effects
@onready var _camera: ShakeCamera = $Camera
@onready var _touch_controls: CanvasLayer = $TouchControls
@onready var _hud: Hud = $Hud
@onready var _menu: Menu = $Menu


func _ready() -> void:
	_player.gun.fired.connect(_projectiles.add_child)
	_player.gun.shot.connect(_on_shot)
	_player.hurt.connect(_on_player_hurt)
	_player.died.connect(_on_player_died)
	_player.picked_up.connect(_on_picked_up)
	combo.changed.connect(_hud.show_combo)
	_projectiles.child_entered_tree.connect(_on_projectile_added)
	_spawner.spawned.connect(_on_enemy_spawned)
	_spawner.boss_warned.connect(_on_boss_warned)
	_spawner.boss_spawned.connect(_hud.boss_bar.track)
	_spawner.horde_warned.connect(_on_horde_warned)
	_pickup_spawner.spawned.connect(_pickups.add_child)
	_clear_watch.cleared.connect(_on_cleared)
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
		_open_menu("UNDOT", func() -> String: return _how_to_play() + "\n" + _best_line(), "PLAY")


func _process(_delta: float) -> void:
	if _state == State.PLAYING:
		_hud.show_time(_spawner.elapsed)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_input_kind = "touch"
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion and absf(event.axis_value) > 0.4:
		_input_kind = "gamepad"
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		_input_kind = "mouse"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_pause()


func _play() -> void:
	_state = State.PLAYING
	_touch_controls.enabled = true
	_hud.show()
	get_tree().paused = false


func _pause() -> void:
	if _state != State.PLAYING:
		return
	_state = State.PAUSED
	get_tree().paused = true
	_open_menu("PAUSED", func() -> String: return "", "RESUME", false, true)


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
	enemy.spat.connect(_on_enemy_spat)
	enemy.charged.connect(Sfx.play.bind(&"charge", -4.0))
	enemy.skidded.connect(_on_enemy_skidded)
	_enemies.add_child(enemy)


func _on_shot(weapon: WeaponType) -> void:
	Sfx.play(weapon.sound, -9.0)
	_camera.shake(weapon.shake)
	_shots_by_input[_input_kind] = _shots_by_input.get(_input_kind, 0) + 1


func _on_projectile_added(node: Node) -> void:
	if node is Explosion:
		Sfx.play(&"explosion", -3.0)
		_camera.shake(4.0)
		_arena.scorch(node.position, node.radius)
		_arena.shatter(node.position, node.radius)
		_burst(node.position, _arena.background.darkened(0.45), int(node.radius / 4.0), node.radius * 3.0)
	elif node is Projectile:
		node.hit_wall.connect(_arena.chip)
		node.burned_out.connect(_arena.singe)


func _on_enemy_died(enemy: Enemy) -> void:
	Sfx.play(&"splat", -8.0)
	_arena.splat(enemy.position, enemy.type.radius)
	_burst(enemy.position, enemy.type.color, 4 + enemy.type.radius)
	if _state != State.PLAYING:
		return
	combo.add_kill()
	_kills += 1
	score += enemy.type.score * combo.multiplier()
	_hud.show_score(score)
	if enemy.type == _spawner.boss_type:
		_on_boss_died(enemy)
	elif enemy.has_loot:
		_pickup_spawner.roll(enemy.position, enemy.type.loot)


func _on_picked_up(pickup: Pickup) -> void:
	Sfx.play(&"pickup")
	if Pickup.NAMES.has(pickup.kind):
		var text := FloatText.new()
		text.text = Pickup.NAMES[pickup.kind]
		text.at = _player.position
		_effects.add_child(text)
	match pickup.kind:
		Pickup.Kind.BOMB:
			var blast := Explosion.new()
			blast.radius = BOMB_RADIUS
			blast.damage = BOMB_DAMAGE
			blast.loot = false
			blast.is_wave = true
			blast.position = _player.position
			_projectiles.add_child(blast)
			get_tree().call_group(EnemyShot.GROUP, &"queue_free")
		Pickup.Kind.FREEZE:
			Sfx.play(&"freeze")
			get_tree().call_group(Enemy.GROUP, &"freeze_for", FREEZE_TIME)
			_spawner.hold(FREEZE_TIME)
		Pickup.Kind.SHIELD:
			Sfx.play(&"shield")
		Pickup.Kind.WIPEOUT:
			_wipe_out()


## Heavy ones that slide into the border crack the floor there.
func _on_enemy_skidded(enemy: Enemy, from: Vector2) -> void:
	_arena.skid(from, enemy.position, enemy.type.radius)
	if enemy.type == _spawner.boss_type:
		_arena.shatter(enemy.position, enemy.type.radius * 1.5)
		_camera.shake(3.0)


func _on_cleared(crowd: int) -> void:
	if _state != State.PLAYING:
		return
	var bonus := crowd * CLEAR_POINTS * combo.multiplier()
	score += bonus
	_hud.show_score(score)
	Sfx.play(&"clear")
	var center := _arena.size / 2.0
	var text := FloatText.new()
	text.text = tr("ARENA CLEARED!") + "\n+%d" % bonus
	text.at = center + Vector2(0, -16)
	text.duration = 2.2
	text.font_size = 18
	text.is_banner = true
	_effects.add_child(text)
	for i in 8:
		_burst(center + Vector2.from_angle(TAU * i / 8.0) * 40.0, GOLD, 8)
	_spawner.hold(CLEAR_RESPITE)
	_pickup_spawner.drop_power(center)


## Every zombie dies, and the boss loses half of what it has left. Too easy to count as clearing the arena.
func _wipe_out() -> void:
	Sfx.play(&"wipeout")
	_camera.shake(4.0)
	_clear_watch.set_physics_process(false)
	var ring := Wipeout.new()
	ring.position = _player.position
	ring.boss_type = _spawner.boss_type
	ring.finished.connect(func() -> void:
		_clear_watch.forget()
		_clear_watch.set_physics_process(_state == State.PLAYING))
	_effects.add_child(ring)


func _on_enemy_spat(shot: EnemyShot) -> void:
	Sfx.play(&"spit", -7.0)
	_projectiles.add_child(shot)


func _on_horde_warned(seconds: float) -> void:
	Sfx.play(&"horde")
	_hud.horde_alert.warn(seconds)


func _on_boss_warned(seconds: float) -> void:
	Sfx.play(&"boss")
	_hud.boss_bar.warn(seconds)


func _on_boss_died(boss: Enemy) -> void:
	Sfx.play(&"explosion")
	_camera.shake(6.0)
	_burst(boss.position, GOLD, 40)
	_arena.splat(boss.position, boss.type.radius)
	_arena.shatter(boss.position, boss.type.radius * 3.0)
	get_tree().call_group(EnemyShot.GROUP, &"queue_free")
	_spawner.hold(BOSS_RESPITE)
	_pickup_spawner.drop(Pickup.Kind.WEAPON, boss.position + Vector2(-14, 0))
	_pickup_spawner.drop(Pickup.Kind.MEDKIT, boss.position + Vector2(14, 0))


func _burst(at: Vector2, color: Color, amount: int, power := 60.0) -> void:
	var burst := Burst.new()
	burst.position = at
	burst.color = color
	burst.amount = amount
	burst.power = power
	_effects.add_child(burst)


func _on_player_hurt() -> void:
	Sfx.play(&"hurt")
	combo.lose_level()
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
	combo.set_physics_process(false)
	_pickup_spawner.set_physics_process(false)
	_clear_watch.set_physics_process(false)
	await get_tree().create_timer(DEATH_DELAY).timeout
	_state = State.GAME_OVER
	_hud.hide()
	var is_record := HighScore.submit(score)
	Online.finish_run(score, int(_spawner.elapsed), _kills, _main_input())
	var time := Hud.format_time(_spawner.elapsed)
	_open_menu("GAME OVER", func() -> String:
		var record := tr("NEW BEST!") if is_record else _best_line()
		return "\n".join([tr("SCORE %d") % score, tr("TIME %s") % time, record] + _board_lines()), "PLAY AGAIN", true)


func _open_menu(title: String, body: Callable, action: String, is_short := false,
		can_go_back := false) -> void:
	_touch_controls.enabled = false
	_menu.open(title, body, action, is_short, can_go_back)


## Installed web versions run from a cache. Reload into the new one, but never mid-run.
func _on_web_update() -> void:
	if _state == State.TITLE:
		JavaScriptBridge.pwa_update()


## Where the last run leaves the player on the online board.
func _board_lines() -> Array[String]:
	if not Online.is_enabled():
		return []
	if Online.player_name.is_empty():
		return [tr("CHOOSE A NAME"), tr("TO GET ON THE BOARD")]
	match Online.status:
		Online.Status.SENDING when Online.standing.is_empty(): return [tr("ASKING THE BOARD...")]
		Online.Status.OFFLINE: return [tr("OFFLINE. IT WILL BE SENT LATER.")]
		Online.Status.REJECTED: return [tr("THE BOARD REFUSED THIS SCORE")]
	var me: Variant = Online.standing.get("me")
	var above: Variant = Online.standing.get("above")
	if me == null:
		return []
	if above == null:
		return [tr("YOU LEAD THE BOARD!")]
	var gap := int(above.score) - score
	return [tr("BOARD POSITION: %d") % me.rank,
		tr("%d SHORT OF %s") % [gap, above.name] if gap > 0 else tr("TIED WITH %s") % above.name]


## The one that fired the most, not whatever was touched last.
func _main_input() -> String:
	var kinds := _shots_by_input.keys()
	kinds.sort_custom(func(a: String, b: String) -> bool: return _shots_by_input[a] > _shots_by_input[b])
	return kinds[0] if not kinds.is_empty() else _input_kind


func _best_line() -> String:
	return tr("BEST %d") % HighScore.best()


func _how_to_play() -> String:
	if DisplayServer.is_touchscreen_available():
		return tr("LEFT THUMB MOVES") + "\n" + tr("RIGHT THUMB SHOOTS")
	return tr("WASD MOVES, MOUSE SHOOTS") + "\n" + tr("OR USE BOTH GAMEPAD STICKS")
