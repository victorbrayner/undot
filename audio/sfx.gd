extends Node
## Autoload. Plays short sounds from a small pool of players.
## Each sound has a minimum gap, so a horde dying at once does not become noise.

const VOICES := 12
const MIN_GAP_MS := 45
const SOUNDS := {
	&"pistol": preload("res://audio/pistol.wav"),
	&"smg": preload("res://audio/smg.wav"),
	&"shotgun": preload("res://audio/shotgun.wav"),
	&"flamethrower": preload("res://audio/flamethrower.wav"),
	&"rifle": preload("res://audio/rifle.wav"),
	&"launcher": preload("res://audio/launcher.wav"),
	&"explosion": preload("res://audio/explosion.wav"),
	&"splat": preload("res://audio/splat.wav"),
	&"hurt": preload("res://audio/hurt.wav"),
	&"death": preload("res://audio/death.wav"),
	&"pickup": preload("res://audio/pickup.wav"),
	&"horde": preload("res://audio/horde.wav"),
	&"freeze": preload("res://audio/freeze.wav"),
	&"shield": preload("res://audio/shield.wav"),
	&"spit": preload("res://audio/spit.wav"),
	&"charge": preload("res://audio/charge.wav"),
	&"boss": preload("res://audio/boss.wav"),
	&"clear": preload("res://audio/clear.wav"),
	&"wipeout": preload("res://audio/wipeout.wav"),
}

var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _last_played := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)


func play(sound: StringName, volume_db := 0.0, min_gap_ms := MIN_GAP_MS) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_played.get(sound, -min_gap_ms) < min_gap_ms:
		return
	_last_played[sound] = now
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = SOUNDS[sound]
	voice.volume_db = volume_db
	voice.pitch_scale = randf_range(0.92, 1.08)
	voice.play()
