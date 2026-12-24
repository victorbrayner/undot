extends Control
## The boss's health, while there is one, and the warning before it shows up.

const BLINK_SECONDS := 0.5

var _boss: Enemy
var _warning := 0.0

@onready var _label: Label = $Label


func _ready() -> void:
	_label.hide()


func warn(seconds: float) -> void:
	_warning = seconds


func track(boss: Enemy) -> void:
	_boss = boss


func _process(delta: float) -> void:
	_warning = maxf(_warning - delta, 0.0)
	_label.visible = fmod(_warning, BLINK_SECONDS) > BLINK_SECONDS * 0.3
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(_boss):
		return
	var bar := Rect2(Vector2.ZERO, size)
	draw_rect(bar, PixelDisc.OUTLINE)
	bar = bar.grow(-1.0)
	bar.size.x = ceilf(bar.size.x * clampf(_boss.health / _boss.max_health, 0.0, 1.0))
	draw_rect(bar, _boss.type.color)
