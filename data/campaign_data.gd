@tool
class_name CampaignData
extends Resource

@export var levels: Array[LevelData] = []

func validation_error() -> String:
	if levels.is_empty():
		return "A campanha não tem fases."
	for level in levels:
		if level == null:
			return "A campanha contém uma fase ausente."
		var error := level.validation_error()
		if not error.is_empty():
			return "%s: %s" % [level.title, error]
	return ""
