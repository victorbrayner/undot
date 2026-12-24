class_name OptionRow
extends Button
## A menu row: what it changes on the left, the current value on the right.

@onready var _value: Label = $Value


func show_value(value: String) -> void:
	_value.text = value
