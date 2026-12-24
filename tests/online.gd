extends SceneTree
## Checks the game's side of the leaderboard against the real server, running locally:
##   cd server && npm run dev
##   godot --headless --path . -s res://tests/online.gd -- http://127.0.0.1:8787

const NOWHERE := "http://127.0.0.1:9"

var _failures := 0
var _online: Node
var _url: String


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_url = OS.get_cmdline_user_args()[0]
	_online = root.get_node("Online")
	_online.path = "user://online_test.cfg"
	_online.season = "0.2"
	_reset()
	_check(not _online.is_enabled(), "without an address, the leaderboard is off")
	_online.finish_run(100, 0, 5, "touch")
	_check(_online._pending.is_empty(), "and keeps nothing")

	for text: String in ["AB", "ABCDEFGHIJKLM", " ABC", "ABC-", "abc", "ÇÃO"]:
		_check(not _online.is_valid_name(text), "refuses the name '%s'" % text)

	# The first run, before having a name.
	var rival := "R%d" % (randi() % 100000)
	var base := randi_range(1000, 9000) * 100
	_online.server = _url
	_online.finish_run(base + 500, 0, 9000, "mouse")
	await _settle()
	_check(not _online._token.is_empty() and not _online._pending.is_empty(), "a run waits for a name")
	_online.choose_name(rival)
	await _settle()
	_check(_online.standing.get("me", {}).get("score") == base + 500, "naming oneself sends it")
	_check(_online._pending.is_empty() and not _online._token.is_empty(), "and leaves a token for the next run")

	_online.open_board()
	await _settle()
	_check(_online.board.top.any(func(row: Dictionary) -> bool: return row.name == rival), "the board shows it")
	_online.close_board()

	# Another device, to have someone to beat.
	_reset()
	_online.server = _url
	_online.open_board()
	await _settle()
	_check(not _online.board.top.is_empty() and _online.board.me == null, "the board opens without a name")
	_online.close_board()
	_online.choose_name("DOT 1")
	await _settle()
	_check(_online.standing.has("me") and _online.standing.me == null, "a new player has no position")
	_online.finish_run(base + 200, 0, 9000, "touch")
	await _settle()
	_check(_online.standing.above.name == rival and _online.standing.above.score == base + 500, "tells who to beat next")
	_check(_online.standing.me.input == "touch", "and how each one played")
	_online.finish_run(base + 100, 0, 9000, "touch")
	await _settle()
	_check(_online.standing.me.score == base + 200, "a worse run only asks for the position")

	# No connection: the best run waits, survives closing the game, and goes out later.
	_online.server = NOWHERE
	_online.finish_run(base + 300, 0, 9000, "gamepad")
	await _settle()
	_check(_online.status == _online.Status.OFFLINE, "notices there is no connection")
	_online.finish_run(base + 400, 0, 9000, "gamepad")
	_online.finish_run(base + 250, 0, 9000, "gamepad")
	await _settle()
	_online.load_state()
	_check(_online._pending.score == base + 400, "keeps the best run made offline")
	_online.server = _url
	_online._timer.stop()
	_online._work_now()
	await _settle()
	_check(_online.standing.me.score == base + 400, "sends it when back online")

	# The answer to a run gets lost: the retry must not count as another run.
	_online.finish_run(base + 450, 0, 9000, "touch")
	var sent: Dictionary = _online._pending
	await _settle()
	_online._pending = sent
	_online._work_now()
	await _settle()
	_check(_online.status == _online.Status.IDLE and _online.standing.me.score == base + 450, "retrying is harmless")

	# A token that arrived during the run has to grow older than it.
	_online._token = ""
	_online.finish_run(base + 460, 7, 9000, "touch")
	await create_timer(1.0).timeout
	_check(_online._pending.has("score") and not _online._timer.is_stopped(), "waits for a token to be old enough")
	await create_timer(7.0).timeout
	await _settle()
	_check(_online.standing.get("me", {}).get("score") == base + 460, "then sends the run")

	_online.finish_run(base * 1000, 0, 0, "touch")
	await _settle()
	_check(_online.status == _online.Status.REJECTED and _online._pending.is_empty(), "gives up on refused runs")

	_online.choose_name("DOT 2")
	await _settle()
	_check(_online.standing.me.name == "DOT 2", "changes names")

	# E.g. after the server lost or erased the player.
	_online._key = "gone.gone"
	_online.finish_run(base + 470, 0, 9000, "touch")
	await _settle()
	_check(_online.standing.me.score == base + 470, "signs up again when the server forgot the player")

	DirAccess.remove_absolute(_online.path)
	print("FAILED" if _failures else "OK")
	quit(1 if _failures else 0)


## A clean device.
func _reset() -> void:
	DirAccess.remove_absolute(_online.path)
	_online.server = ""
	_online._timer.stop()
	_online.standing = {}
	_online.status = _online.Status.IDLE
	_online.load_state()


func _settle() -> void:
	await process_frame
	while _online._working:
		await process_frame


func _check(passed: bool, what: String) -> void:
	print("%s %s" % ["ok  " if passed else "FAIL", what])
	if not passed:
		_failures += 1
