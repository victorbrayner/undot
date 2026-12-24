extends Node
## Autoload. The leaderboard's side of the game: who the player is there, and what is still to be sent.
##
## Everything waiting is kept on the device and retried until it gets through, so the game never
## stops for the network. Without a server address in the project settings, all of this stays off.
## The server and its rules are in server/.

signal changed

enum Status { IDLE, SENDING, OFFLINE, REJECTED }

## The same rule as the server's.
const NAME_PATTERN := "^[A-Z0-9][A-Z0-9 _-]{1,10}[A-Z0-9]$"
const MAX_NAME := 12
const TIMEOUT := 10.0
const FIRST_RETRY := 4.0
const LAST_RETRY := 60.0
## Run tokens last 30 days on the server.
const TOKEN_LIFETIME := 29 * 24 * 60 * 60.0

var server: String = ProjectSettings.get_setting("online/server", "")
var path := path_for(server)
## Scores only compare within the same gameplay version: "0.2" for 0.2.1.
var season := ".".join(str(ProjectSettings.get_setting("application/config/version")).split(".").slice(0, 2))

var player_name := ""
var status := Status.IDLE
## The answer about the last run: "me" and "above" are board rows, or null.
var standing := {}
## What the leaderboard screen shows: "top" and "me". Empty until the server answers.
var board := {}

## Identifies the player to the server. Whoever has it can change their scores.
var _key := ""
## The name the server knows.
var _known_name := ""
## A run token at hand, and when it came. It must be older than the run sent with it.
var _token := ""
var _token_since := 0.0
## Best run not sent yet: score, seconds, kills and input. Once a token goes out with it, also "run".
var _pending := {}
## Best score the server took this season.
var _best := 0

var _wants_standing := false
var _wants_board := false
var _is_board_open := false
var _working := false
var _retry := FIRST_RETRY
var _http := HTTPRequest.new()
var _timer := Timer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http.timeout = TIMEOUT
	_http.accept_gzip = false
	_timer.one_shot = true
	_timer.timeout.connect(_work)
	add_child(_http)
	add_child(_timer)
	load_state()
	_work()


func is_enabled() -> bool:
	return not server.is_empty()


## The test and stable sites share the browser's storage, but players and run tokens of one
## server mean nothing to the other.
static func path_for(address: String) -> String:
	return "user://online_%s.cfg" % address.md5_text().left(8)


static func is_valid_name(text: String) -> bool:
	return RegEx.create_from_string(NAME_PATTERN).search(text) != null


func choose_name(text: String) -> void:
	player_name = text
	_wants_standing = true
	_save()
	_work_now()


## Call when a run ends. Only a new best is sent; otherwise this just asks where the player stands.
func finish_run(score: int, seconds: int, kills: int, input: String) -> void:
	if not is_enabled():
		return
	standing = {}
	_wants_standing = true
	if score > maxi(_best, _pending.get("score", 0)):
		_pending = {"score": score, "seconds": seconds, "kills": kills, "input": input}
		_save()
	_work_now()


func open_board() -> void:
	board = {}
	_is_board_open = true
	_wants_board = true
	_work_now()


func close_board() -> void:
	_is_board_open = false
	_wants_board = false


func _work_now() -> void:
	_retry = FIRST_RETRY
	status = Status.IDLE
	_work()


## Does whatever is left to do, one request at a time, and comes back later if one fails.
func _work() -> void:
	if _working or not is_enabled():
		return
	_working = true
	_timer.stop()
	var went_well := true
	while went_well and _has_work():
		if not player_name.is_empty():
			_show_status(Status.SENDING)
		var wait := _seconds_until_token_fits()
		if wait > 0.0 and not _wants_board:
			_working = false
			_timer.start(wait)
			return
		went_well = await _next_step()
	_working = false
	if not went_well:
		_show_status(Status.OFFLINE)
		_timer.start(_retry)
		_retry = minf(_retry * 2.0, LAST_RETRY)
	elif status != Status.REJECTED:
		_retry = FIRST_RETRY
		_show_status(Status.IDLE)


func _has_work() -> bool:
	return _wants_board or _needs_token() or not player_name.is_empty() and (
			_known_name != player_name or not _pending.is_empty() or _wants_standing)


func _needs_token() -> bool:
	return _token.is_empty() or Time.get_unix_time_from_system() - _token_since > TOKEN_LIFETIME


## A run finished with a token younger than itself, e.g. after starting offline, has to wait.
func _seconds_until_token_fits() -> float:
	if _needs_token() or _key.is_empty() or _known_name != player_name \
			or _pending.is_empty() or _pending.has("run"):
		return 0.0
	return clampf(_pending.seconds - (Time.get_unix_time_from_system() - _token_since), 0.0, _pending.seconds)


## Returns false when it is worth trying again later.
func _next_step() -> bool:
	if _wants_board:
		return await _ask_standing()
	if _needs_token():
		var answer := await _call(HTTPClient.METHOD_POST, "/v1/runs", {"season": season})
		if answer.code == 200:
			_token = answer.body.run
			_token_since = Time.get_unix_time_from_system()
			_save()
		return answer.code == 200
	if _key.is_empty():
		return await _sign_up()
	if _known_name != player_name:
		return await _rename()
	if not _pending.is_empty():
		return await _send_run()
	return await _ask_standing()


func _sign_up() -> bool:
	var wanted := player_name
	var answer := await _call(HTTPClient.METHOD_POST, "/v1/players", {"name": wanted})
	if answer.code == 200:
		_key = answer.body.key
		_known_name = wanted
		_save()
	return answer.code == 200


func _rename() -> bool:
	var wanted := player_name
	var answer := await _call(HTTPClient.METHOD_PATCH, "/v1/players/me", {"name": wanted})
	if answer.code == 200:
		_known_name = wanted
		_save()
	return answer.code == 200 or _forgot_player(answer)


func _send_run() -> bool:
	var sent := _pending
	if not sent.has("run"):
		# Bound before sending: if the answer gets lost, the retry must carry the same token,
		# and a better run made meanwhile must not.
		sent.run = _token
		_token = ""
		_save()
	var answer := await _call(HTTPClient.METHOD_POST, "/v1/scores", sent)
	if _forgot_player(answer):
		return true
	match [answer.code, answer.body.get("error", "")]:
		[200, _]:
			_best = maxi(_best, int(sent.score))
			_show_standing(answer.body)
			_wants_board = _is_board_open
		[403, "run_expired"]:
			sent.erase("run")
			_save()
			return true
		[400, _], [403, _]:
			status = Status.REJECTED
			_wants_standing = false
		_:
			return false
	# A better run may have ended while this one was on its way.
	if is_same(sent, _pending):
		_pending = {}
	_save()
	changed.emit()
	return true


func _ask_standing() -> bool:
	var answer := await _call(HTTPClient.METHOD_GET, "/v1/seasons/" + season)
	if answer.code == 200:
		board = answer.body
		_wants_board = false
		_show_standing(answer.body)
	return answer.code == 200 or _forgot_player(answer)


## The server no longer knows this player, so sign up again under the same name.
func _forgot_player(answer: Dictionary) -> bool:
	if answer.code != 401:
		return false
	_key = ""
	_known_name = ""
	_best = 0
	_save()
	return true


func _show_standing(answer: Dictionary) -> void:
	standing = answer
	_wants_standing = false
	changed.emit()


func _show_status(value: Status) -> void:
	# While retrying, the last outcome stays on screen instead of blinking.
	if status != value and not (value == Status.SENDING and status in [Status.REJECTED, Status.OFFLINE]):
		status = value
		changed.emit()


func _call(method: HTTPClient.Method, route: String, body := {}) -> Dictionary:
	var headers := PackedStringArray(["Content-Type: application/json"])
	if not _key.is_empty():
		headers.append("Authorization: Bearer " + _key)
	var text := "" if method == HTTPClient.METHOD_GET else JSON.stringify(body)
	if _http.request(server + route, headers, method, text) != OK:
		return {"code": 0, "body": {}}
	var result: Array = await _http.request_completed
	var parser := JSON.new()
	var is_json := parser.parse(result[3].get_string_from_utf8()) == OK and parser.data is Dictionary
	return {"code": result[1] if is_json else 0, "body": parser.data if is_json else {}}


func load_state() -> void:
	var file := ConfigFile.new()
	file.load(path)
	player_name = file.get_value("player", "name", "")
	_key = file.get_value("player", "key", "")
	_known_name = file.get_value("player", "known_name", "")
	# What belongs to another season is of no use in this one.
	var is_current: bool = file.get_value("season", "id", "") == season
	_token = file.get_value("season", "token", "") if is_current else ""
	_token_since = file.get_value("season", "token_since", 0.0) if is_current else 0.0
	_pending = file.get_value("season", "pending", {}) if is_current else {}
	_best = file.get_value("season", "best", 0) if is_current else 0


func _save() -> void:
	var file := ConfigFile.new()
	file.set_value("player", "name", player_name)
	file.set_value("player", "key", _key)
	file.set_value("player", "known_name", _known_name)
	file.set_value("season", "id", season)
	file.set_value("season", "token", _token)
	file.set_value("season", "token_since", _token_since)
	file.set_value("season", "pending", _pending)
	file.set_value("season", "best", _best)
	file.save(path)
