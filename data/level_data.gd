@tool
class_name LevelData
extends Resource

const GRID := Vector2i(20, 15)
const CELL := Vector2(40, 24)
const SIZE := Vector2(800, 360)
const SPAWN := Rect2i(8, 11, 4, 4)

@export var title: String = "Nova fase"
@export var blocks: Array[BlockData] = []

static func cell_allowed(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, GRID).has_point(cell) and not SPAWN.has_point(cell)

func validation_error() -> String:
	if title.strip_edges().is_empty():
		return "Informe o nome da fase."
	if blocks.is_empty():
		return "Pinte pelo menos um bloco."
	var occupied := {}
	for block in blocks:
		if block == null or not cell_allowed(block.cell):
			return "Há um bloco fora da grade ou na região de nascimento."
		if occupied.has(block.cell):
			return "Há células duplicadas."
		if block.health < 1 or block.health > 1000000 or block.reward < 1 or block.reward > 1000000:
			return "Vida e recompensa devem estar entre 1 e 1.000.000."
		if not is_finite(block.color.r) or not is_finite(block.color.g) or not is_finite(block.color.b):
			return "Cor inválida."
		occupied[block.cell] = true
	return ""
