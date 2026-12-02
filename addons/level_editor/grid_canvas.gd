@tool
extends Control

signal stroke_finished(before: Array[BlockData], after: Array[BlockData])
signal block_selected(index: int)

var level: LevelData
var select_mode := false
var brush_health: int = 1
var brush_reward: int = 1
var brush_color := Color("f06486")
var selected: int = -1
var painting := false
var erasing := false
var before: Array[BlockData] = []

func _ready() -> void:
	custom_minimum_size = LevelData.SIZE
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	focus_mode = Control.FOCUS_ALL

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, LevelData.SIZE), Color("0b1e35"))
	var reserved := Rect2(Vector2(LevelData.SPAWN.position) * LevelData.CELL, Vector2(LevelData.SPAWN.size) * LevelData.CELL)
	draw_rect(reserved, Color("14483e"))
	var font := ThemeDB.fallback_font
	draw_string(font, reserved.position + Vector2(8, 24), "NASCIMENTO", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("78ffe0"))
	if level != null:
		for i in level.blocks.size():
			var block := level.blocks[i]
			if block == null:
				continue
			var rect := Rect2(Vector2(block.cell) * LevelData.CELL + Vector2(2, 2), LevelData.CELL - Vector2(4, 4))
			draw_rect(rect, block.color.darkened(0.65))
			draw_rect(rect, Color.WHITE if selected == i else block.color, false, 2 if selected == i else 1)
			draw_string(font, rect.position + Vector2(4, 15), BlockData.health_text(block.health), HORIZONTAL_ALIGNMENT_LEFT, 32, 12, Color.WHITE)
	for x in range(0, 801, 40):
		draw_line(Vector2(x, 0), Vector2(x, 360), Color("244255"))
	for y in range(0, 361, 24):
		draw_line(Vector2(0, y), Vector2(800, y), Color("244255"))

func _gui_input(event: InputEvent) -> void:
	if level == null:
		return
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if event.pressed:
			grab_focus()
			if select_mode and event.button_index == MOUSE_BUTTON_LEFT:
				selected = _index_at(_cell(event.position))
				block_selected.emit(selected)
				queue_redraw()
				accept_event()
				return
			before = _copy_blocks(level.blocks)
			painting = true
			erasing = event.button_index == MOUSE_BUTTON_RIGHT
			_paint(event.position)
		else:
			finish_stroke()
		accept_event()
	elif event is InputEventMouseMotion and painting:
		# Interpolate fast strokes so cells between mouse events are painted too.
		var start: Vector2 = event.position - event.relative
		var steps := maxi(1, int(ceil(event.relative.length() / 8.0)))
		for step in range(1, steps + 1):
			_paint(start.lerp(event.position, float(step) / steps))
		accept_event()

func _input(event: InputEvent) -> void:
	if painting and event is InputEventMouseButton and not event.pressed:
		finish_stroke()

func finish_stroke() -> void:
	if not painting:
		return
	painting = false
	stroke_finished.emit(before, _copy_blocks(level.blocks))

func _cell(point: Vector2) -> Vector2i:
	return Vector2i(floor(point.x / LevelData.CELL.x), floor(point.y / LevelData.CELL.y))

func _index_at(cell: Vector2i) -> int:
	for i in level.blocks.size():
		if level.blocks[i] != null and level.blocks[i].cell == cell:
			return i
	return -1

func _paint(point: Vector2) -> void:
	var cell := _cell(point)
	if not LevelData.cell_allowed(cell):
		return
	var index := _index_at(cell)
	if erasing:
		if index >= 0:
			level.blocks.remove_at(index)
	elif index < 0:
		var block := BlockData.new()
		block.cell = cell
		block.health = brush_health
		block.reward = brush_reward
		block.color = brush_color
		level.blocks.append(block)
	else:
		level.blocks[index].health = brush_health
		level.blocks[index].reward = brush_reward
		level.blocks[index].color = brush_color
	selected = -1
	queue_redraw()

func _copy_blocks(source: Array[BlockData]) -> Array[BlockData]:
	var result: Array[BlockData] = []
	for block in source:
		result.append(block.copy())
	return result
