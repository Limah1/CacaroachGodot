@tool
class_name BlockData
extends Resource

@export var cell := Vector2i.ZERO
@export_range(1, 1000000) var health: int = 1
@export_range(1, 1000000) var reward: int = 1
@export var color := Color("f06486")

func copy() -> BlockData:
	return duplicate(true) as BlockData

static func health_text(value: int) -> String:
	if value >= 1000000:
		return "1M"
	if value >= 1000:
		return "%sk" % ("%.1f" % (value / 1000.0)).trim_suffix(".0")
	return str(value)
