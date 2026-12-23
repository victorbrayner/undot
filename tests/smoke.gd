extends SceneTree
## Headless smoke test. Run it with:
##   godot --headless --fixed-fps 60 --quit-after 5000 --path . -s res://tests/smoke.gd

var _failures := 0


func _init() -> void:
	_run()


func _run() -> void:
	var scene: PackedScene = load("res://main/main.tscn")
	if scene == null:
		print("FAILED: main scene does not load")
		quit(1)
		return
	var main: Node = scene.instantiate()
	root.add_child(main)
	var player: Node2D = main.get_node("Player")
	var spawner: Node = main.get_node("Spawner")
	await _ticks(5)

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
	_aim(Vector2.ZERO)
	_check(main.score >= 10, "shooting a zombie scores")

	# Being touched hurts, with a pause between hits.
	player.take_damage(10.0)
	player.take_damage(10.0)
	_check(player.health == player.max_health - 10.0, "mercy time blocks back-to-back hits")

	print("FAILED" if _failures else "OK")
	quit(1 if _failures else 0)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _aim(direction: Vector2) -> void:
	Input.action_press("aim_right", maxf(direction.x, 0.0))
	Input.action_press("aim_left", maxf(-direction.x, 0.0))
	Input.action_press("aim_down", maxf(direction.y, 0.0))
	Input.action_press("aim_up", maxf(-direction.y, 0.0))


func _check(passed: bool, what: String) -> void:
	print("%s %s" % ["ok  " if passed else "FAIL", what])
	if not passed:
		_failures += 1
