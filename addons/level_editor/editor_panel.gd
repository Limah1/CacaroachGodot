@tool
extends VBoxContainer

const CanvasScript = preload("res://addons/level_editor/grid_canvas.gd")

var plugin: EditorPlugin
var canvas: Control
var level := LevelData.new()
var current_path := ""
var saved_signature := ""
var history := UndoRedo.new()
var title_edit: LineEdit
var health: SpinBox
var reward: SpinBox
var color: ColorPickerButton
var message: Label
var selection_label: Label
var file_dialog: FileDialog
var discard_dialog: ConfirmationDialog
var pending: Callable
var save_as_copy := false
var updating := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_theme_constant_override("separation", 12)
	var toolbar := HBoxContainer.new()
	add_child(toolbar)
	_button(toolbar, "Nova", func(): _request_switch(_new_level))
	_button(toolbar, "Abrir…", func(): _request_switch(_open_dialog))
	_button(toolbar, "Salvar", _save_current)
	_button(toolbar, "Salvar como…", func(): _save_dialog(false))
	_button(toolbar, "Duplicar…", func(): _save_dialog(true))
	_button(toolbar, "Desfazer", func(): history.undo())
	_button(toolbar, "Refazer", func(): history.redo())
	_button(toolbar, "▶ Testar fase", _test_level)
	var title_row := HBoxContainer.new()
	add_child(title_row)
	var name_label := Label.new()
	name_label.text = "Nome da fase:"
	title_row.add_child(name_label)
	title_edit = LineEdit.new()
	title_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title_edit)
	title_edit.text_submitted.connect(func(_text): _commit_title())
	title_edit.focus_exited.connect(_commit_title)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(body)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	canvas = CanvasScript.new()
	canvas.level = level
	scroll.add_child(canvas)
	canvas.stroke_finished.connect(_stroke)
	canvas.block_selected.connect(_select)
	var properties := VBoxContainer.new()
	properties.custom_minimum_size.x = 190
	properties.add_theme_constant_override("separation", 10)
	body.add_child(properties)
	var mode := OptionButton.new()
	mode.add_item("Pincel")
	mode.add_item("Selecionar bloco")
	mode.item_selected.connect(func(index):
		canvas.finish_stroke()
		canvas.select_mode = index == 1
		canvas.selected = -1
		_select(-1)
		canvas.queue_redraw()
	)
	properties.add_child(mode)
	selection_label = Label.new()
	selection_label.text = "Propriedades do pincel"
	properties.add_child(selection_label)
	health = _number_field(properties, "Vida", 1)
	reward = _number_field(properties, "Recompensa", 1)
	color = ColorPickerButton.new()
	color.color = Color("f06486")
	color.edit_alpha = false
	properties.add_child(color)
	health.value_changed.connect(func(_value): _properties_changed())
	reward.value_changed.connect(func(_value): _properties_changed())
	color.color_changed.connect(func(_value): _properties_changed())
	var hint := Label.new()
	hint.text = "Esquerdo: pintar\nDireito: apagar\nArraste para pintar várias\ncélulas em uma ação.\n\nGrade: 20 × 15\nBloco: 40 × 24\nVerde: nascimento\n\nOrdem da campanha:\nlevels/campaign.tres\n(edite no Inspector)"
	hint.add_theme_font_size_override("font_size", 13)
	properties.add_child(hint)
	message = Label.new()
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(message)
	file_dialog = FileDialog.new()
	file_dialog.access = FileDialog.ACCESS_RESOURCES
	file_dialog.add_filter("*.tres", "Fases Godot")
	file_dialog.file_selected.connect(_file_selected)
	file_dialog.canceled.connect(func(): save_as_copy = false)
	add_child(file_dialog)
	discard_dialog = ConfirmationDialog.new()
	discard_dialog.title = "Alterações não salvas"
	discard_dialog.dialog_text = "Esta fase tem alterações não salvas. Descartar e continuar?"
	discard_dialog.ok_button_text = "Descartar alterações"
	discard_dialog.cancel_button_text = "Voltar para salvar"
	discard_dialog.confirmed.connect(func():
		if pending.is_valid():
			pending.call()
	)
	add_child(discard_dialog)
	_new_level()

func _button(parent: Node, text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(callback)
	parent.add_child(button)

func _number_field(parent: Node, text: String, value: int) -> SpinBox:
	var label := Label.new()
	label.text = text
	parent.add_child(label)
	var input := SpinBox.new()
	input.min_value = 1
	input.max_value = 1000000
	input.step = 1
	input.value = value
	parent.add_child(input)
	return input

func _signature() -> String:
	var data: Array = [level.title]
	for block in level.blocks:
		data.append([block.cell.x, block.cell.y, block.health, block.reward, block.color.to_html()])
	return JSON.stringify(data)

func _dirty() -> bool:
	return _signature() != saved_signature

func _refresh() -> void:
	updating = true
	title_edit.text = level.title
	updating = false
	canvas.level = level
	canvas.queue_redraw()
	message.text = ("● Não salvo  |  " if _dirty() else "Salvo  |  ") + (current_path if not current_path.is_empty() else "Nova fase") + "  |  %d blocos" % level.blocks.size()

func _request_switch(action: Callable) -> void:
	canvas.finish_stroke()
	_commit_title()
	if _dirty():
		pending = action
		discard_dialog.popup_centered()
	else:
		action.call()

func _new_level() -> void:
	level = LevelData.new()
	current_path = ""
	history.clear_history()
	canvas.selected = -1
	saved_signature = _signature()
	_select(-1)
	_refresh()

func _open_dialog() -> void:
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.current_dir = "res://levels"
	file_dialog.popup_centered_ratio(0.7)

func _save_dialog(as_copy: bool) -> void:
	_commit_title()
	var error := level.validation_error()
	if not error.is_empty():
		message.text = error
		return
	save_as_copy = as_copy
	file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	file_dialog.current_path = "res://levels/nova_fase.tres" if current_path.is_empty() else current_path.get_basename() + ("_copia.tres" if as_copy else ".tres")
	file_dialog.popup_centered_ratio(0.7)

func _file_selected(path: String) -> void:
	if file_dialog.file_mode == FileDialog.FILE_MODE_OPEN_FILE:
		var resource := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as LevelData
		if resource == null:
			message.text = "Escolha um recurso LevelData (.tres)."
			return
		var error := resource.validation_error()
		if not error.is_empty():
			message.text = error
			return
		level = resource.duplicate(true)
		current_path = path
		history.clear_history()
		canvas.selected = -1
		saved_signature = _signature()
		_select(-1)
		_refresh()
	else:
		_save(path)

func _save_current() -> void:
	if current_path.is_empty():
		_save_dialog(false)
	else:
		_save(current_path)

func _save(path: String) -> void:
	canvas.finish_stroke()
	_commit_title()
	var error := level.validation_error()
	if not error.is_empty():
		message.text = error
		return
	# Never overwrite campaign resources with level data.
	if ResourceLoader.exists(path) and not ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) is LevelData:
		message.text = "O arquivo de destino não é uma fase. Escolha outro nome."
		return
	if save_as_copy and path == current_path:
		message.text = "Escolha um nome diferente para a cópia."
		return
	var result := ResourceSaver.save(level, path)
	if result != OK:
		message.text = "Não foi possível salvar: " + error_string(result)
		return
	current_path = path
	save_as_copy = false
	saved_signature = _signature()
	if is_instance_valid(plugin):
		plugin.get_editor_interface().get_resource_filesystem().scan()
	_refresh()

func _stroke(before: Array[BlockData], after: Array[BlockData]) -> void:
	if _blocks_signature(before) == _blocks_signature(after):
		return
	history.create_action("Pintar blocos")
	history.add_do_method(_apply_blocks.bind(after))
	history.add_undo_method(_apply_blocks.bind(before))
	history.commit_action()

func _blocks_signature(source: Array[BlockData]) -> String:
	var values: Array = []
	for block in source:
		values.append([block.cell, block.health, block.reward, block.color])
	return str(values)

func _apply_blocks(value: Array[BlockData]) -> void:
	level.blocks = canvas._copy_blocks(value)
	canvas.selected = -1
	_select(-1)
	_refresh()

func _commit_title() -> void:
	if updating or title_edit.text == level.title:
		return
	history.create_action("Nome da fase")
	history.add_do_method(_apply_title.bind(title_edit.text))
	history.add_undo_method(_apply_title.bind(level.title))
	history.commit_action()

func _apply_title(value: String) -> void:
	level.title = value
	_refresh()

func _select(index: int) -> void:
	selection_label.text = "Propriedades do pincel" if index < 0 else "Bloco %s" % level.blocks[index].cell
	if index < 0:
		return
	updating = true
	var block := level.blocks[index]
	health.value = block.health
	reward.value = block.reward
	color.color = block.color
	updating = false
	_update_brush()

func _update_brush() -> void:
	canvas.brush_health = int(health.value)
	canvas.brush_reward = int(reward.value)
	canvas.brush_color = color.color

func _properties_changed() -> void:
	if updating:
		return
	_update_brush()
	var index: int = canvas.selected
	if index < 0 or index >= level.blocks.size():
		return
	var before: Array[BlockData] = canvas._copy_blocks(level.blocks)
	var after: Array[BlockData] = canvas._copy_blocks(level.blocks)
	after[index].health = int(health.value)
	after[index].reward = int(reward.value)
	after[index].color = color.color
	history.create_action("Propriedades do bloco")
	history.add_do_method(_apply_selected.bind(after, index))
	history.add_undo_method(_apply_selected.bind(before, index))
	history.commit_action()

func _apply_selected(value: Array[BlockData], index: int) -> void:
	level.blocks = canvas._copy_blocks(value)
	canvas.selected = index
	_select(index)
	_refresh()

func _test_level() -> void:
	canvas.finish_stroke()
	_commit_title()
	var error := level.validation_error()
	if not error.is_empty():
		message.text = error
		return
	var result := ResourceSaver.save(level, "res://.godot/editor/malware_test.tres")
	if result != OK:
		message.text = "Falha ao preparar o teste: " + error_string(result)
		return
	plugin.get_editor_interface().play_custom_scene("res://tools/test_level.tscn")

