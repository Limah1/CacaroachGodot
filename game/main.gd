extends Control

@export var preview := false

var campaign: CampaignData
var progress := CampaignProgress.new()
var arena: MalwareArena
var balls: Array[AntivirusBall] = []
var blocks: Dictionary = {}
var viewport: SubViewport
var arena_container: TextureRect
var heading: Label
var phase_label: Label
var coins_label: Label
var stats_label: Label
var status: Label
var completion: VBoxContainer
var completion_stats: Label
var upgrade_buttons: Dictionary = {}
var restart_dialog: ConfirmationDialog
var save_blocked := false
var transitioning := false
var save_clock: float = 0
var hud_clock: float = 0

func _ready() -> void:
	get_tree().auto_accept_quit = false
	_build_ui()
	if preview:
		campaign = CampaignData.new()
		var level := load("res://.godot/editor/malware_test.tres") as LevelData
		if level != null:
			campaign.levels.append(level)
	else:
		campaign = load("res://levels/campaign.tres") as CampaignData
	if campaign == null or not campaign.validation_error().is_empty():
		status.text = "Campanha inválida. Confira as fases no editor."
		save_blocked = true
		return
	progress.start_level(campaign.levels[0])
	if not preview and FileAccess.file_exists(CampaignProgress.SAVE_PATH):
		var file := FileAccess.open(CampaignProgress.SAVE_PATH, FileAccess.READ)
		var error := "Não foi possível ler o save."
		if file != null:
			error = progress.restore(JSON.parse_string(file.get_as_text()), campaign)
		if not error.is_empty():
			_show_invalid_save(error)
			return
	_load_phase()
	_update_hud()

func _build_ui() -> void:
	var theme_data := Theme.new()
	theme_data.default_font_size = 16
	theme_data.set_color("font_color", "Label", Color("d6e9f4"))
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("15354b") if state != "hover" else Color("22546a")
		if state == "disabled":
			style.bg_color = Color("142637")
		style.border_color = Color("2e6276") if state != "focus" else Color("7affe3")
		style.set_border_width_all(1)
		style.set_corner_radius_all(8)
		style.content_margin_left = 16
		style.content_margin_right = 16
		style.content_margin_top = 16
		style.content_margin_bottom = 16
		theme_data.set_stylebox(state, "Button", style)
	theme_data.set_color("font_color", "Button", Color("c2fff0"))
	theme_data.set_color("font_disabled_color", "Button", Color("718da0"))
	self.theme = theme_data
	var background := ColorRect.new()
	background.color = Color("071322")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)
	margin.add_child(columns)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	columns.add_child(left)
	heading = _label("MALWARE / DESTROYER", 28, Color("78ffe0"))
	left.add_child(heading)
	left.add_child(_label("DEFESA AUTÔNOMA  /  PROTOCOLO DE LIMPEZA", 12, Color("638b9f")))
	phase_label = _label("Conectando…", 20)
	left.add_child(phase_label)
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(center)
	arena_container = TextureRect.new()
	arena_container.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arena_container.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	center.add_child(arena_container)
	viewport = SubViewport.new()
	viewport.size = Vector2i(800, 360)
	viewport.world_2d = World2D.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	arena_container.add_child(viewport)
	arena_container.texture = viewport.get_texture()
	arena = MalwareArena.new()
	viewport.add_child(arena)
	center.resized.connect(func():
		var available := center.size - Vector2(8, 8)
		var scale_factor := maxf(0.1, minf(available.x / 800.0, available.y / 360.0))
		arena_container.custom_minimum_size = LevelData.SIZE * scale_factor
		arena_container.size = arena_container.custom_minimum_size
		viewport.size = Vector2i(800, 360)
	)
	# Render at a fixed logical resolution, including when the display is resized.
	status = _label("● ANTIVÍRUS ONLINE   /   destrua malware para coletar créditos", 13, Color("6ea2b3"))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(status)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 290
	right.add_theme_constant_override("separation", 16)
	columns.add_child(right)
	right.add_child(_label("CENTRAL DE DEFESA", 22, Color("78ffe0")))
	right.add_child(_label("APRIMORAMENTOS", 12, Color("638b9f")))
	coins_label = _label("0 créditos", 30)
	right.add_child(coins_label)
	stats_label = _label("", 16)
	right.add_child(stats_label)
	for kind in CampaignProgress.KINDS:
		var button := Button.new()
		button.custom_minimum_size = Vector2(290, 76)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_buy.bind(kind))
		right.add_child(button)
		upgrade_buttons[kind] = button
	completion = VBoxContainer.new()
	completion.visible = false
	completion.add_child(_label("SISTEMA LIMPO", 24, Color("78ffe0")))
	completion_stats = _label("", 15)
	completion.add_child(completion_stats)
	right.add_child(completion)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(spacer)
	var restart := Button.new()
	restart.text = "Reiniciar campanha" if not preview else "Reiniciar teste"
	restart.pressed.connect(func(): restart_dialog.popup_centered())
	right.add_child(restart)
	right.add_child(_label("TESTE LOCAL • SEM SAVE" if preview else "SAVE LOCAL • AUTOMÁTICO", 12, Color("638b9f")))
	restart_dialog = ConfirmationDialog.new()
	restart_dialog.title = "Reiniciar?"
	restart_dialog.dialog_text = "Moedas, upgrades e fases desta campanha serão zerados."
	restart_dialog.ok_button_text = "Reiniciar"
	restart_dialog.cancel_button_text = "Cancelar"
	restart_dialog.confirmed.connect(_restart)
	add_child(restart_dialog)
	get_viewport().size_changed.connect(_resize_arena)
	_resize_arena.call_deferred()

func _resize_arena() -> void:
	if arena_container != null:
		var parent := arena_container.get_parent() as Control
		parent.resized.emit()

func _label(text: String, font_size: int, tint: Color = Color("d6e9f4")) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	return label

func _process(delta: float) -> void:
	if campaign == null or save_blocked:
		return
	if progress.phase < campaign.levels.size():
		progress.elapsed += delta
	save_clock += delta
	hud_clock += delta
	if hud_clock >= 1.0:
		hud_clock = 0
		_update_hud()
	if save_clock >= 5.0:
		save_clock = 0
		_save()

func _load_phase() -> void:
	for child in arena.get_children():
		if child is MalwareBlock or child is AntivirusBall:
			arena.remove_child(child)
			child.queue_free()
	balls.clear()
	blocks.clear()
	transitioning = false
	if progress.phase >= campaign.levels.size():
		_update_hud()
		return
	if progress.remaining.is_empty():
		progress.advance(campaign)
		_load_phase()
		return
	var level := campaign.levels[progress.phase]
	for key in progress.remaining:
		var index := int(key)
		var data := level.blocks[index]
		var block := MalwareBlock.new()
		block.index = index
		block.health = int(progress.remaining[key])
		block.tint = data.color
		block.position = Vector2(data.cell) * LevelData.CELL + LevelData.CELL / 2
		arena.add_child(block)
		blocks[index] = block
	_sync_balls()
	_update_hud()

func _sync_balls() -> void:
	if progress.phase >= campaign.levels.size():
		return
	while balls.size() < progress.ball_count():
		var ball := AntivirusBall.new()
		var index := balls.size()
		ball.position = Vector2(350 + (index % 4) * 30, 292 + (index / 4) * 8)
		ball.direction = Vector2.from_angle(-2.3 + float(index) * 2.399963)
		ball.block_hit.connect(_hit)
		arena.add_child(ball)
		balls.append(ball)
	for ball in balls:
		ball.speed = progress.speed()

func _hit(block: MalwareBlock) -> void:
	if block.dead or transitioning or save_blocked:
		return
	var killed := progress.hit(block.index, progress.damage(), campaign.levels[progress.phase])
	block.flash = 0.2
	if killed:
		block.dead = true
		block.hide()
		block.set_deferred("collision_layer", 0)
		block.queue_free()
		blocks.erase(block.index)
	else:
		block.health = int(progress.remaining[str(block.index)])
	block.queue_redraw()
	_update_hud()
	if progress.remaining.is_empty():
		transitioning = true
		for ball in balls:
			ball.active = false
		_next_phase.call_deferred()

func _next_phase() -> void:
	progress.advance(campaign)
	_load_phase()
	_save()

func _buy(kind: String) -> void:
	if save_blocked or progress.phase >= campaign.levels.size():
		return
	if progress.buy(kind):
		_sync_balls()
		_update_hud()
		_save()

func _update_hud() -> void:
	if campaign == null:
		return
	var finished := progress.phase >= campaign.levels.size()
	phase_label.text = "Campanha concluída" if finished else "SETOR %02d / %02d  ·  %s" % [progress.phase + 1, campaign.levels.size(), campaign.levels[progress.phase].title]
	coins_label.text = "%d créditos" % progress.coins
	stats_label.text = "Dano por impacto     %d\nVelocidade                 %d\nAgentes ativos            %d\nMalwares restantes    %d" % [progress.damage(), int(progress.speed()), progress.ball_count(), progress.remaining.size()]
	var names := {"damage": "↑ Potência do antivírus", "speed": "↑ Velocidade de varredura", "balls": "+ Novo agente antivírus"}
	for kind in CampaignProgress.KINDS:
		var price := progress.cost(kind)
		var button: Button = upgrade_buttons[kind]
		button.text = names[kind] + "\n" + ("MÁXIMO" if price < 0 else "%d créditos" % price)
		button.disabled = save_blocked or finished or price < 0 or progress.coins < price
	completion.visible = finished
	completion_stats.text = "%d malwares removidos\n%d créditos coletados\nTempo ativo: %02d:%02d" % [progress.destroyed, progress.earned, int(progress.elapsed) / 60, int(progress.elapsed) % 60]

func _save() -> void:
	if preview or save_blocked or campaign == null:
		return
	var error := progress.save_to(campaign)
	if error != OK:
		status.text = "Falha ao salvar (%s). Seu save anterior foi mantido." % error_string(error)
	elif status.text.begins_with("Falha ao salvar"):
		status.text = "● ANTIVÍRUS ONLINE   /   progresso salvo"

func _show_invalid_save(reason: String) -> void:
	save_blocked = true
	status.text = reason + " O arquivo original foi preservado."
	_update_hud()
	var dialog := ConfirmationDialog.new()
	dialog.title = "Não foi possível continuar"
	dialog.dialog_text = reason + "\nO arquivo original será preservado como backup.\nDeseja começar uma nova campanha?"
	dialog.ok_button_text = "Nova campanha"
	dialog.cancel_button_text = "Manter arquivo e sair"
	dialog.confirmed.connect(_restart)
	dialog.canceled.connect(func(): get_tree().quit())
	add_child(dialog)
	dialog.popup_centered()

func _restart() -> void:
	if campaign == null or not campaign.validation_error().is_empty():
		return
	# Preserve unreadable progress even if restart is chosen outside the error dialog.
	if save_blocked and FileAccess.file_exists(CampaignProgress.SAVE_PATH):
		var source := ProjectSettings.globalize_path(CampaignProgress.SAVE_PATH)
		var backup := source + ".invalid-" + str(Time.get_unix_time_from_system()).replace(".", "-")
		if DirAccess.copy_absolute(source, backup) != OK:
			status.text = "Falha ao preservar o save original."
			return
	save_blocked = false
	progress = CampaignProgress.new()
	progress.start_level(campaign.levels[0])
	status.text = "● ANTIVÍRUS ONLINE   /   destrua malware para coletar créditos"
	_load_phase()
	_save()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save()
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_save()
