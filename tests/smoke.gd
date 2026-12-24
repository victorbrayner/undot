extends SceneTree
## Headless smoke test. Run it with:
##   godot --headless --fixed-fps 60 --quit-after 16000 --path . -s res://tests/smoke.gd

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
	main.get_node("PickupSpawner").set_physics_process(false)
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
	# With the buttons themselves: Godot does not tie A to accepting on its own.
	await _press_button(JOY_BUTTON_A)
	_check(not paused, "A starts the run")
	await _press_button(JOY_BUTTON_START)
	_check(paused, "Start pauses")
	await _ticks(60)
	await _press_button(JOY_BUTTON_A)
	_check(not paused, "A resumes")
	await _press("pause")
	await _ticks(60)
	await _press_button(JOY_BUTTON_B)
	_check(not paused, "B resumes")
	await _press("pause")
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
	var version: String = main.get_node("Menu/Version").text
	_check(version.length() > 1, "the menus show the version")
	var tiny: Dictionary = load("res://ui/tiny_text.gd").GLYPHS
	for letter in version + "-DEV 0123456789ABCDEF":
		if not tiny.has(letter):
			_check(false, "%s can be drawn in the version" % letter)

	# The leaderboard stays out of the way without a server. With one, it asks for a name.
	var online: Node = root.get_node("Online")
	_check(online.path_for("https://a") != online.path_for("https://b"), "each server has its own player")
	online.path = "user://smoke_online.cfg"
	online.server = ""
	var menu: Node = main.get_node("Menu")
	menu._refresh()
	_check(not menu._name.visible, "no name is asked without a server")
	online.server = "http://127.0.0.1:9"
	online._working = true # Keeps it from calling anyone.
	menu.open("PAUSED", func() -> String: return "", "RESUME")
	_check(menu._name.visible, "the menus show the name")
	await _ticks(60)
	await _press_button(JOY_BUTTON_DPAD_DOWN)
	_check(menu._name.has_focus(), "down leads to the first option")
	menu._ask_name()
	await _ticks(2)
	await _press("ui_accept")
	await _press("ui_right")
	await _press("ui_accept")
	var reached := {}
	for step in ["ui_right", "ui_right", "ui_right", "ui_down", "ui_down", "ui_down", "ui_left"]:
		await _press(step)
		reached[root.gui_get_focus_owner().text] = true
	_check(reached.keys() == ["E", "R", "T", "G", "V", "DELETE", "SPACE"], "keys follow the gamepad")
	_check(menu._name_entry._ok.disabled, "names have at least three letters")
	var typed := InputEventKey.new()
	typed.unicode = "e".unicode_at(0)
	typed.pressed = true
	Input.parse_input_event(typed)
	await _ticks(2)
	await _press("ui_accept")
	_check(online.player_name == "QWE", "names can be written with a gamepad and a keyboard")
	_check(menu.get_node("Column").visible and not menu._name_entry.visible, "then the menu is back")
	menu._ask_name()
	for button: JoyButton in [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_A]:
		await _press_button(button)
	_check(menu._name_entry._text == "QW Q", "X deletes, Y leaves a space and A types")
	await _press_button(JOY_BUTTON_B)
	_check(menu.get_node("Column").visible and online.player_name == "QWE", "B gives up on the name")
	menu._ask_name()
	await _press_button(JOY_BUTTON_A)
	await _press_button(JOY_BUTTON_START)
	_check(online.player_name == "QWEQ", "Start confirms the name")
	menu._show_board()
	online.board = {
		"top": [{"rank": 1.0, "name": "ANA", "score": 9.0, "seconds": 61.0, "input": "touch"}],
		"me": {"rank": 12.0, "name": "QWE", "score": 1.0, "seconds": 5.0, "input": "mouse"},
	}
	online.changed.emit()
	await _ticks(2)
	_check(menu._board_screen.visible and not menu.get_node("Column").visible, "the leaderboard opens from the menus")
	await _press_button(JOY_BUTTON_B)
	_check(menu.visible and menu.get_node("Column").visible, "B goes back from it and does not resume the game")
	menu.hide()
	online.server = ""
	online._working = false
	online.player_name = ""
	DirAccess.remove_absolute(online.path)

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
	for old in main.get_node("Pickups").get_children():
		old.free()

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
	var loot: Node = main.get_node("PickupSpawner")
	# Naming the Pickup class here would compile the game before its autoloads exist.
	var kinds: Dictionary = load("res://pickups/pickup.gd").Kind
	var center: Vector2 = main.get_node("Arena").size / 2.0
	player.health = player.max_health
	loot.drop(kinds.MEDKIT, center)
	await _ticks(10)
	_check(pickups.get_child_count() == 1, "a medkit is not wasted at full health")
	player.health = 50.0
	await _ticks(5)
	_check(player.health > 50.0 and pickups.get_child_count() == 0, "a medkit heals a hurt player")

	# Powers.
	player._mercy = 0.0
	loot.drop(kinds.SHIELD, center)
	await _ticks(10)
	var health: float = player.health
	player.take_damage(20.0)
	_check(player.health == health, "a shield blocks damage")
	player._shield = 0.0
	spawner.spawn(spawner.types[0])
	var frozen: Node2D = main.get_node("Enemies").get_child(-1)
	await _ticks(30)
	loot.drop(kinds.FREEZE, center)
	await _ticks(10)
	var stopped := frozen.position
	await _ticks(60)
	_check(frozen.position.distance_to(stopped) < 0.5, "a freeze stops zombies")
	frozen.position = center + Vector2(50, 0)
	var kills_before: int = main.score
	loot.drop(kinds.BOMB, center)
	await _ticks(10)
	_check(not is_instance_valid(frozen) and main.score > kills_before, "a bomb kills zombies around")
	_check(pickups.get_child_count() == 0, "bomb victims leave nothing behind")

	# Kills in a row multiply the score; a hit costs a level and time wears it down.
	var combo: Node = main.combo
	combo._kills = 0.0
	for i in 25:
		combo.add_kill()
	_check(combo.multiplier() == 3, "a combo raises the multiplier")
	player._mercy = 0.0
	player.take_damage(1.0)
	_check(combo.multiplier() == 2, "a hit costs a level of the combo")
	await _ticks(600)
	_check(combo.multiplier() == 1, "the combo wears down")

	# Kills eventually leave a weapon for an unarmed player.
	for i in 200:
		loot._since_drop = 99.0
		loot.roll(center + Vector2(60, 0))
		await _ticks(1)
	var weapons_down := pickups.get_children().filter(func(p: Node) -> bool: return p.kind == kinds.WEAPON)
	_check(weapons_down.size() == 1, "kills leave one weapon at a time")

	# Tougher zombies leave more.
	var left := { 1.0: 0, 6.0: 0 }
	for generosity: float in left:
		for i in 200:
			for old in pickups.get_children():
				old.free()
			loot._since_drop = 99.0
			loot.roll(center + Vector2(60, 0), generosity)
			await _ticks(1)
			left[generosity] += pickups.get_child_count()
	_check(left[6.0] > left[1.0] * 1.5, "tougher zombies leave more")
	_check(load("res://enemies/types/giant.tres").loot > load("res://enemies/types/common.tres").loot, "giants are generous")

	# The weaker the player, the more medkits.
	var medkits: Array[int] = []
	for share: float in [0.9, 0.4, 0.1]:
		player.health = player.max_health * share
		var found := 0
		for i in 300:
			for old in pickups.get_children():
				old.free()
			loot._since_drop = 99.0
			loot.roll(center + Vector2(60, 0))
			await _ticks(1)
			found += pickups.get_children().filter(func(p: Node) -> bool: return p.kind == kinds.MEDKIT).size()
		medkits.append(found)
	_check(medkits[0] < medkits[1] and medkits[1] < medkits[2], "the weaker the player, the more medkits %s" % [medkits])
	player.health = player.max_health

	# Bumping into a zombie hurts both. With a shield, only the zombie.
	player.position = center
	player._mercy = 0.0
	var bumped: Node2D = await _place_enemy(main, "brute", center + Vector2(13, 0))
	await _ticks(3)
	_check(bumped.health < bumped.max_health and player.health < player.max_health, "bumping hurts both")
	var after_bump: float = bumped.health
	await _ticks(5)
	_check(bumped.health == after_bump, "but not on every tick")
	bumped.free()
	player.raise_shield(5.0)
	player.health = player.max_health
	bumped = await _place_enemy(main, "common", center + Vector2(10, 0))
	await _ticks(5)
	_check(not is_instance_valid(bumped) and player.health == player.max_health, "a shield turns bumping into a weapon")
	player._shield = 0.0

	# Wiping out a crowd pays; a few zombies do not.
	for size: int in [5, 20]:
		for i in size:
			await _place_enemy(main, "common", center + Vector2.from_angle(TAU * i / size) * 80.0)
		await _ticks(2)
		var crowd := main.get_node("Enemies").get_children().filter(func(e: Node) -> bool: return not e.is_queued_for_deletion())
		for one: Node in crowd:
			one.has_loot = false
			one.take_damage(1e6)
		var score_before: int = main.score
		await _ticks(3)
		_check((main.score > score_before) == (size == 20), "a crowd of %d %s" % [size, "pays" if size == 20 else "does not pay"])
	_check(spawner._held > 0.0, "and gives a respite")
	loot.drop(kinds.SHIELD, main._player.position)
	await _ticks(3)
	var words := get_nodes_in_group(&"float_texts")
	var banner: Label = words.filter(func(word: Label) -> bool: return word.is_banner)[0]
	_check(words.size() > 1 and words.all(func(word: Label) -> bool:
		return word == banner or not word.covered().intersects(banner.covered())), "other words stay out of its way")
	spawner._held = 0.0
	for old in pickups.get_children():
		old.free()

	# A wipeout kills everyone, the boss included, but is no feat.
	for i in 20:
		await _place_enemy(main, "brute", center + Vector2.from_angle(TAU * i / 20) * 80.0)
	var survivor: Node2D = await _place_enemy(main, "boss", center + Vector2(0, -70))
	await _ticks(2)
	var points: int = main.score
	loot.drop(kinds.WIPEOUT, center)
	await _ticks(90)
	_check(main.get_node("Enemies").get_child_count() == 1 and main.score > points, "a wipeout kills every zombie")
	_check(is_instance_valid(survivor) and absf(survivor.health / survivor.max_health - 0.5) < 0.1, "but only halves the boss")
	survivor.free()
	await _ticks(3)
	_check(pickups.get_child_count() == 0, "and does not count as clearing the arena")
	_check(main.get_node("ClearWatch").is_physics_processing(), "which can still be done later")
	spawner._held = 0.0
	for old in pickups.get_children():
		old.free()

	# The prize for the crowd may have been a shield.
	player._shield = 0.0

	# Weapons also come with time, even with one from a kill on the ground.
	for old in pickups.get_children():
		old.free()
	loot.drop(kinds.WEAPON, center + Vector2(60, 0))
	loot._until_weapon = 0.05
	loot.set_physics_process(true)
	await _ticks(10)
	loot.set_physics_process(false)
	_check(pickups.get_child_count() == 2 and pickups.get_child(1).timed, "weapons come with time")
	_check(pickups.get_child(1).position.distance_to(player.position) > 40.0, "they land away from the player")

	# Spitters keep away and shoot; chargers stop, then dash.
	var enemies: Node = main.get_node("Enemies")
	for old in enemies.get_children() + pickups.get_children():
		old.free()
	player.max_health = 1e9
	player.health = 1e9
	player.position = center
	var spitter: Node2D = await _place_enemy(main, "spitter", center + Vector2(80, 0))
	var health_before: float = player.health
	await _ticks(360)
	_check(player.health < health_before, "spitters hurt from a distance")
	_check(spitter.position.distance_to(center) > 50.0, "spitters keep their distance")
	spitter.free()
	var charger: Node2D = await _place_enemy(main, "charger", center + Vector2(85, 0))
	charger.health = 1e6 # Or it would die from bumping into the player.
	var fastest := 0.0
	var stood_still := false
	for i in 300:
		await _ticks(1)
		fastest = maxf(fastest, charger.linear_velocity.length())
		stood_still = stood_still or charger._windup > 0.0
	_check(stood_still and fastest > 150.0, "chargers warn, then dash")
	charger.free()

	# Hordes are announced before coming.
	for old in enemies.get_children():
		old.free()
	spawner._until_horde = spawner.HORDE_WARNING + 0.1
	spawner._until_boss = 99.0
	spawner._until_spawn = 99.0
	spawner._held = 0.0
	spawner.set_physics_process(true)
	await _ticks(20)
	_check(main.get_node("Hud").horde_alert._left > 0.0 and enemies.get_child_count() == 0, "hordes are announced")
	await _ticks(150)
	_check(enemies.get_child_count() >= spawner.horde_size, "then they come")
	spawner.set_physics_process(false)
	for old in enemies.get_children():
		old.free()

	# The boss is announced, comes on time, holds hordes back and leaves supplies.
	get_nodes_in_group("enemy_shots").map(func(shot: Node) -> void: shot.free())
	spawner.set_physics_process(true)
	spawner._held = 0.0
	spawner._until_boss = 3.2
	spawner._until_horde = 4.0
	spawner._until_spawn = 1e9
	await _ticks(30)
	_check(main.get_node("Hud").boss_bar._warning > 0.0, "the boss is announced")
	await _ticks(240)
	var boss: Node2D = spawner._boss
	_check(is_instance_valid(boss) and enemies.get_child_count() == 1, "the boss comes and hordes wait")
	boss.take_damage(1e9)
	await _ticks(5)
	_check(pickups.get_child_count() == 2, "the boss leaves a weapon and a medkit")
	spawner.set_physics_process(false)
	for old in enemies.get_children() + pickups.get_children():
		old.free()

	# Shotgun pellets and explosions take enemy shots down; other weapons do not.
	for kind: String in ["pistol", "smg", "flamethrower", "rifle", "shotgun", "launcher"]:
		player.position = center
		player.gun.equip(load("res://weapons/types/%s.tres" % kind))
		if kind == "launcher":
			await _place_enemy(main, "giant", center + Vector2(60, 0))
		var shot: Node2D = load("res://enemies/enemy_shot.tscn").instantiate()
		# Close enough for the shotgun's random spread not to miss it.
		shot.position = center + Vector2(45 if kind == "launcher" else 20, 0)
		main.get_node("Projectiles").add_child(shot)
		_aim(Vector2.RIGHT)
		await _ticks(40)
		_aim(Vector2.ZERO)
		var cleared := not is_instance_valid(shot)
		_check(cleared == (kind in ["shotgun", "launcher"]), "%s %s enemy shots" % [kind, "clears" if cleared else "ignores"])
		if not cleared:
			shot.free()
		for old in enemies.get_children() + pickups.get_children():
			old.free()
	player.gun.equip(player.gun.default_weapon)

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
	player.position = center
	loot.drop(kinds.WEAPON, center)
	await _ticks(10)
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


func _place_enemy(main: Node, kind: String, at: Vector2) -> Node2D:
	var enemy: Node2D = load("res://enemies/enemy.tscn").instantiate()
	enemy.setup(load("res://enemies/types/%s.tres" % kind), main.get_node("Player"))
	enemy.position = at
	main.get_node("Spawner").spawned.emit(enemy)
	await _ticks(1)
	return enemy


func _press(action: String) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await _ticks(2)


func _press_button(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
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
