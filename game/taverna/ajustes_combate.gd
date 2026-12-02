extends CanvasLayer

const Equilibrio = preload("res://game/taverna/equilibrio_duelo.gd")
const Desafiante = preload("res://game/taverna/atributos_desafiante.gd")
const SECOES := ["jogador", "ladrao", "cavaleiro", "orc"]
const GUIAS := ["Jogador", "Ladrão", "Cavaleiro", "Orc"]
const CAMPOS := [
	["vida", "Vida máxima", 1.0, 9999.0, 1.0, "HP"],
	["dano_base", "Dano base", 1.0, 9999.0, 1.0, ""],
	["chance_critico", "Chance de crítico", 0.0, 100.0, 0.1, "%"],
	["multiplicador_critico", "Multiplicador de crítico", 1.0, 10.0, 0.05, "×"],
	["premio", "Recompensa por vitória", 0.0, 99999.0, 1.0, "moedas"]
]
const VERSAO := 1

signal abriu
signal aplicado(equilibrio: Equilibrio)

var arquivo := "user://taverna_equilibrio.cfg"
var padrao: Equilibrio
var atual: Equilibrio
var sobreposicao := ColorRect.new()
var editores: Array[Dictionary] = []
var aplicar: Button
var mensagem := Label.new()
var pausa_anterior := false
var foco_anterior: Control

func configurar(base: Equilibrio, tema: Theme, fundo: StyleBoxFlat) -> Equilibrio:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	padrao = _copiar(base)
	atual = _copiar(padrao)
	_carregar()
	_montar_interface(tema, fundo)
	return atual

func _copiar(base: Equilibrio) -> Equilibrio:
	var copia := base.duplicate() as Equilibrio
	copia.ladrao = base.desafiante(0).duplicate() as Desafiante
	copia.cavaleiro = base.desafiante(1).duplicate() as Desafiante
	copia.orc = base.desafiante(2).duplicate() as Desafiante
	return copia

func _recursos(equilibrio: Equilibrio) -> Array[Resource]:
	return [equilibrio, equilibrio.ladrao, equilibrio.cavaleiro, equilibrio.orc]

func _montar_interface(tema: Theme, fundo: StyleBoxFlat) -> void:
	add_child(sobreposicao)
	sobreposicao.color = Color("#110c0ace")
	sobreposicao.theme = tema
	sobreposicao.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sobreposicao.hide()
	var centro := CenterContainer.new()
	sobreposicao.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var painel := PanelContainer.new()
	centro.add_child(painel)
	painel.custom_minimum_size.x = 590
	fundo.content_margin_top = 18
	fundo.content_margin_bottom = 18
	painel.add_theme_stylebox_override("panel", fundo)
	var conteudo := VBoxContainer.new()
	conteudo.add_theme_constant_override("separation", 14)
	painel.add_child(conteudo)
	var titulo := Label.new()
	titulo.text = "Ajustes de combate"
	titulo.add_theme_font_size_override("font_size", 34)
	titulo.add_theme_color_override("font_color", Color("#d8b67c"))
	conteudo.add_child(titulo)

	var abas := TabContainer.new()
	conteudo.add_child(abas)
	for i in GUIAS.size():
		var margem := MarginContainer.new()
		margem.name = GUIAS[i]
		for lado in ["left", "right", "top", "bottom"]:
			margem.add_theme_constant_override("margin_" + lado, 14)
		abas.add_child(margem)
		var linhas := VBoxContainer.new()
		linhas.add_theme_constant_override("separation", 8)
		margem.add_child(linhas)
		var grupo := {}
		for campo: Array in _campos(i):
			var linha := HBoxContainer.new()
			linhas.add_child(linha)
			var rotulo := Label.new()
			rotulo.text = campo[1]
			rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			linha.add_child(rotulo)
			var entrada := SpinBox.new()
			entrada.custom_minimum_size = Vector2(172, 33)
			entrada.min_value = campo[2]
			entrada.max_value = campo[3]
			entrada.step = campo[4]
			entrada.suffix = campo[5]
			entrada.select_all_on_focus = true
			linha.add_child(entrada)
			grupo[_propriedade(i, campo[0])] = entrada
		editores.append(grupo)

	mensagem.custom_minimum_size.y = 22
	mensagem.add_theme_font_size_override("font_size", 16)
	conteudo.add_child(mensagem)
	var acoes := HBoxContainer.new()
	acoes.add_theme_constant_override("separation", 12)
	conteudo.add_child(acoes)
	_botao(acoes, "Carregar padrões", _preencher.bind(padrao))
	_botao(acoes, "Fechar", fechar)
	aplicar = _botao(acoes, "Aplicar", _aplicar)

func _botao(pai: HBoxContainer, titulo: String, acao: Callable) -> Button:
	var botao := Button.new()
	botao.text = titulo
	botao.custom_minimum_size.y = 42
	botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pai.add_child(botao)
	botao.pressed.connect(acao)
	return botao

func _campos(secao: int) -> Array:
	return CAMPOS.slice(0, 4) if secao == 0 else CAMPOS

func _propriedade(secao: int, campo: String) -> String:
	return campo + "_jogador" if secao == 0 else campo

func _preencher(valores: Equilibrio) -> void:
	var recursos := _recursos(valores)
	for i in recursos.size():
		for chave: String in editores[i]:
			var entrada: SpinBox = editores[i][chave]
			entrada.value = float(recursos[i].get(chave))
	mensagem.text = ""

func abrir() -> void:
	if sobreposicao.visible:
		return
	foco_anterior = get_viewport().gui_get_focus_owner()
	pausa_anterior = get_tree().paused
	abriu.emit()
	_preencher(atual)
	get_tree().paused = true
	sobreposicao.show()
	aplicar.grab_focus()

func fechar() -> void:
	sobreposicao.hide()
	get_tree().paused = pausa_anterior
	if is_instance_valid(foco_anterior) and foco_anterior.is_visible_in_tree():
		foco_anterior.grab_focus()

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F2:
		get_viewport().set_input_as_handled()
		if sobreposicao.visible:
			fechar()
		else:
			abrir()
	elif sobreposicao.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		fechar()

func _exit_tree() -> void:
	if sobreposicao.visible:
		get_tree().paused = pausa_anterior

func _definir(recurso: Resource, chave: String, valor: float) -> void:
	if not is_finite(valor):
		return
	if recurso.get(chave) is int:
		recurso.set(chave, roundi(valor))
	else:
		recurso.set(chave, valor)

func _aplicar() -> void:
	var novo := _copiar(atual)
	var recursos := _recursos(novo)
	for i in recursos.size():
		for chave: String in editores[i]:
			var entrada: SpinBox = editores[i][chave]
			entrada.apply()
			_definir(recursos[i], chave, entrada.value)
	atual = novo
	aplicado.emit(novo)
	var erro := _salvar()
	mensagem.text = "Valores aplicados e salvos." if erro == OK else "Valores aplicados. Falha ao salvar: " + error_string(erro)

func _carregar() -> void:
	var dados := ConfigFile.new()
	if arquivo.is_empty() or dados.load(arquivo) != OK or dados.get_value("formato", "versao", 0) != VERSAO:
		return
	var recursos := _recursos(atual)
	for i in SECOES.size():
		for campo: Array in _campos(i):
			var chave := _propriedade(i, campo[0])
			var valor: Variant = dados.get_value(SECOES[i], chave, recursos[i].get(chave))
			if valor is int or valor is float:
				_definir(recursos[i], chave, clampf(float(valor), campo[2], campo[3]))

func _salvar() -> Error:
	if arquivo.is_empty():
		return OK
	var dados := ConfigFile.new()
	dados.set_value("formato", "versao", VERSAO)
	var recursos := _recursos(atual)
	var padroes := _recursos(padrao)
	for i in SECOES.size():
		for campo: Array in _campos(i):
			var chave := _propriedade(i, campo[0])
			var valor: Variant = recursos[i].get(chave)
			var referencia: Variant = padroes[i].get(chave)
			if not is_equal_approx(float(valor), float(referencia)):
				dados.set_value(SECOES[i], chave, valor)
	var erro := dados.save(arquivo + ".tmp")
	if erro != OK:
		return erro
	return DirAccess.rename_absolute(arquivo + ".tmp", arquivo)
