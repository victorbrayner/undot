extends Node
## Autoload. Player preferences, kept on the device.

const TICK_RATES: Array[int] = [60, 120]
const LANGUAGES: Array[String] = ["en", "pt_BR"]

var path := "user://settings.cfg"

## Simulation steps per second. Drawing always follows the screen.
var tick_rate := TICK_RATES[0]:
	set(value):
		tick_rate = value if value in TICK_RATES else TICK_RATES[0]
		Engine.physics_ticks_per_second = tick_rate

var language := LANGUAGES[0]:
	set(value):
		language = value if value in LANGUAGES else LANGUAGES[0]
		TranslationServer.set_locale(language)


func _ready() -> void:
	var file := ConfigFile.new()
	file.load(path)
	tick_rate = file.get_value("video", "tick_rate", TICK_RATES[0])
	language = file.get_value("game", "language", _device_language())


func switch_tick_rate() -> void:
	tick_rate = _next(TICK_RATES, tick_rate)
	_save()


func switch_language() -> void:
	language = _next(LANGUAGES, language)
	_save()


func _next(values: Array, current: Variant) -> Variant:
	return values[(values.find(current) + 1) % values.size()]


func _device_language() -> String:
	return "pt_BR" if OS.get_locale_language() == "pt" else "en"


func _save() -> void:
	var file := ConfigFile.new()
	file.set_value("video", "tick_rate", tick_rate)
	file.set_value("game", "language", language)
	file.save(path)
