extends Node
## Autoload. Player preferences, kept on the device.

signal tick_rate_changed(rate: int)

const TICK_RATES: Array[int] = [60, 120]
const PATH := "user://settings.cfg"

## Simulation steps per second. Drawing always follows the screen.
var tick_rate := TICK_RATES[0]:
	set(value):
		tick_rate = value if value in TICK_RATES else TICK_RATES[0]
		Engine.physics_ticks_per_second = tick_rate
		tick_rate_changed.emit(tick_rate)


func _ready() -> void:
	var file := ConfigFile.new()
	file.load(PATH)
	tick_rate = file.get_value("video", "tick_rate", TICK_RATES[0])


func switch_tick_rate() -> void:
	tick_rate = TICK_RATES[(TICK_RATES.find(tick_rate) + 1) % TICK_RATES.size()]
	var file := ConfigFile.new()
	file.set_value("video", "tick_rate", tick_rate)
	file.save(PATH)
