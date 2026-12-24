extends SceneTree
## Headless smoke test. Run it with:
##   godot --headless --fixed-fps 60 --quit-after 5000 --path . -s res://tests/smoke.gd

var _failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	# Autoloads load the saved preferences on their first frame. Wait for that, then replace
	# them: the checks below must not depend on this machine.
	await process_frame
	var settings: Node = root.get_node("Settings")
	settings.path = "user://smoke_settings.cfg"
	settings.tick_rate = 60
	settings.language = "en"
	var scene: PackedScene = load("res://main/main.tscn")
	if scene == null:
		print("FAILED: main scene does not load")
		quit(1)
		return
	var main: Node = scene.instantiate()
	root.add_child(main)
	var player: Node2D = main.get_node("Player")
	var spawner: Node = main.get_node("Spawner")
	# Random zombies would make the checks below depend on luck.
	spawner.set_physics_process(false)
	await _ticks(5)

	# The title holds the game until something is pressed.
	_check(paused, "the title screen pauses the game")
	await _ticks(60)
	await _press("ui_down")
	await _press("ui_accept")
	_check(settings.language == "pt_BR", "options work with a gamepad or keyboard")
	settings.language = "en"
	DirAccess.remove_absolute(settings.path)
	await _press("ui_up")
	await _press("ui_accept")
	_check(not paused, "the main button starts the run")
	await _press("pause")
	_check(paused, "the pause button pauses")
	await _ticks(60)
	await _press("ui_accept")
	_check(not paused, "the main button resumes")

	# Every text exists in Portuguese, using only letters the font can draw.
	var font: Font = load("res://ui/font.png")
	settings.language = "pt_BR"
	_check(tr("PAUSED") == "PAUSADO", "texts change with the language")
	var portuguese: Translation = load("res://locale/pt_BR.po")
	for message in portuguese.get_translated_message_list():
		for letter in message.replace("%d", "").replace("%s", ""):
			if not font.has_char(letter.unicode_at(0)):
				_check(false, "the font can draw %s in %s" % [letter, message])
	for weapon: Resource in main.get_node("PickupSpawner").weapons:
		_check(not portuguese.get_message(weapon.display_name).is_empty(), "%s is translated" % weapon.display_name)
	settings.language = "en"

	# Zombies walk in and reach an idle player.
	spawner.spawn(spawner.types[0])
	var enemy: Node2D = main.get_node("Enemies").get_child(0)
	var before := enemy.position.distance_to(player.position)
	await _ticks(60)
	_check(enemy.position.distance_to(player.position) < before - 20.0, "zombies chase the player")
	_check(player.health == player.max_health, "zombies do not hurt from a distance")

	# Shooting kills and scores.
	_aim(player.position.direction_to(enemy.position))
	await _ticks(120)
	var facing: float = player.get_node("Body")._angle
	var aimed: float = player.position.direction_to(enemy.position).angle() if is_instance_valid(enemy) else facing
	_check(absf(angle_difference(facing, aimed)) < 0.5, "the player turns towards the aim")
	_aim(Vector2.ZERO)
	_check(main.score >= 10, "shooting a zombie scores")

	# Without aiming, the player faces where it walks.
	Input.action_press("move_down")
	await _ticks(30)
	Input.action_release("move_down")
	_check(absf(angle_difference(player.get_node("Body")._angle, PI / 2.0)) < 0.2, "the player turns towards the walk")
	player.position = main.get_node("Arena").size / 2.0

	# Being touched hurts, with a pause between hits.
	player.health = player.max_health
	player._mercy = 0.0
	player.take_damage(10.0)
	player.take_damage(10.0)
	_check(player.health == player.max_health - 10.0, "mercy time blocks back-to-back hits")
	player.take_damage(25.0)
	_check(player.health == player.max_health - 25.0, "a stronger hit still counts for the difference")

	# A medkit waits until it is needed.
	var pickups: Node = main.get_node("Pickups")
	main.get_node("PickupSpawner").drop(null)
	player.health = player.max_health
	player.position = pickups.get_child(0).position
	await _ticks(10)
	_check(pickups.get_child_count() == 1, "a medkit is not wasted at full health")
	player.health = 50.0
	await _ticks(5)
	_check(player.health > 50.0 and pickups.get_child_count() == 0, "a medkit heals a hurt player")

	# Every weapon fires, runs dry and falls back to the pistol.
	player.max_health = 1e9
	player.health = 1e9
	var pistol: Resource = player.gun.weapon
	for weapon: Resource in main.get_node("PickupSpawner").weapons:
		player.gun.equip(weapon)
		_aim(Vector2.RIGHT)
		await _ticks(int(weapon.interval * (weapon.ammo + 2) * 60.0) + 5)
		_aim(Vector2.ZERO)
		_check(player.gun.weapon == pistol, "%s runs out of ammo" % weapon.display_name)

	# Walking over a pickup equips it.
	for old in pickups.get_children():
		old.free()
	main.get_node("PickupSpawner").drop(main.get_node("PickupSpawner").weapons[0])
	player.position = pickups.get_child(0).position
	await _ticks(5)
	_check(player.gun.weapon != pistol, "walking over a weapon equips it")

	# Both rates run the game at the same speed. Uses the pistol, away from pickups.
	for rate: int in [60, 120]:
		settings.tick_rate = rate
		player.gun.equip(pistol)
		player.position = Vector2(60, 90)
		var shots := [0]
		var count := func(_weapon: Resource) -> void: shots[0] += 1
		player.gun.shot.connect(count)
		_aim(Vector2.RIGHT)
		Input.action_press("move_right")
		await _ticks(rate)
		Input.action_release("move_right")
		_aim(Vector2.ZERO)
		player.gun.shot.disconnect(count)
		var walked: float = player.position.x - 60.0
		_check(absf(walked - player.speed) < 3.0, "walks %.0f px in 1 s at %d Hz" % [walked, rate])
		_check(absi(shots[0] - 7) <= 1, "fires %d shots in 1 s at %d Hz" % [shots[0], rate])
	settings.tick_rate = 60

	# Dying ends the run.
	HighScore.path = "user://smoke_test.cfg"
	player.health = 1.0
	player._mercy = 0.0
	player.take_damage(10.0)
	await _ticks(100)
	_check(main.get_node("Menu").visible, "dying opens the game over screen")
	_check(HighScore.best() == main.score, "a record score is saved")
	DirAccess.remove_absolute(HighScore.path)

	print("FAILED" if _failures else "OK")
	quit(1 if _failures else 0)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _press(action: String) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await _ticks(2)


func _aim(direction: Vector2) -> void:
	Input.action_press("aim_right", maxf(direction.x, 0.0))
	Input.action_press("aim_left", maxf(-direction.x, 0.0))
	Input.action_press("aim_down", maxf(direction.y, 0.0))
	Input.action_press("aim_up", maxf(-direction.y, 0.0))


func _check(passed: bool, what: String) -> void:
	print("%s %s" % ["ok  " if passed else "FAIL", what])
	if not passed:
		_failures += 1
