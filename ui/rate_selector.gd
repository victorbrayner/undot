class_name RateSelector
extends Control
## Shows both simulation rates with the current one lit.

const LIT := Color("86b4c2")
const DIM := Color("6b6a64")


func _ready() -> void:
	Settings.tick_rate_changed.connect(_refresh)
	_refresh(Settings.tick_rate)
	%Hint.visible = not DisplayServer.is_touchscreen_available()


func _refresh(rate: int) -> void:
	%Rate60.add_theme_color_override("font_color", LIT if rate == 60 else DIM)
	%Rate120.add_theme_color_override("font_color", LIT if rate == 120 else DIM)
