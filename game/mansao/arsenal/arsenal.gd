extends CanvasLayer

signal equipamento_alterado(equipamento: Array, melhorias: Array, cargas: Array)
signal quarto_liberado
signal bancada_alterada(aberta: bool)

const Economia = preload("res://game/mansao/arsenal/economia.gd")
const Progresso = preload("res://game/mansao/arsenal/progresso.gd")
const OURO := Color("#e7b66e")
const MENTA := Color("#9ddfba")
const SUAVE := Color("#c1cdbe")
const PAINEL := Color("#203338")
const BORDA := Color("#405455")
const CREME := Color("#f3ecd9")

@export var economia: Economia
var bancada_aberta := false
var _perto := false
var _dados: Progresso
var _ramo := 0
var _abas: Array[Button] = []
var _seletores: Array[OptionButton] = []
var _recarga: Button
var _cartoes: Dictionary = {}
var _tempo_save := 0.0
var _tempo_acerto := 0.0
var _tempo_ganho := 0.0
var _ganho := 0

@onready var _hud := $Tela/HUD as Control
@onready var _modal := $Tela/Modal as Control
@onready var _moedas := $Tela/HUD/Carteira/Moedas as Label
@onready var _portal := $Tela/HUD/Carteira/Portal as Label
@onready var _aviso := $Tela/HUD/Carteira/Aviso as Label
@onready var _mira := $Tela/HUD/Mira as Label
@onready var _interacao := $Tela/HUD/Interacao as Label
@onready var _armas := $Tela/HUD/Armas as Label
@onready var _controles := $Tela/HUD/Controles as Label
@onready var _coluna := $Tela/Modal/Moldura/Coluna as VBoxContainer
@onready var _habilidades := _coluna.get_node("Corpo/Habilidades") as VBoxContainer
@onready var _lista := _habilidades.get_node("Scroll/Lista") as VBoxContainer
@onready var _equipamento := _coluna.get_node("Corpo/Equipamento") as VBoxContainer
@onready var _saldo := _coluna.get_node("Cabecalho/Saldo") as Label
@onready var _feedback := _coluna.get_node("Feedback") as Label
@onready var _fechar := _coluna.get_node("Cabecalho/Fechar") as Button

func _ready() -> void:
	_dados = Progresso.new(economia)
	_dados.carregar()
	for rotulo: Label in [_moedas, _portal, _aviso, _mira, _interacao, _armas, _controles]:
		rotulo.add_theme_color_override("font_shadow_color", Color(0.028, 0.05, 0.05, 0.95))
		rotulo.add_theme_constant_override("shadow_offset_y", 2)
		rotulo.add_theme_constant_override("shadow_outline_size", 4)
	_moedas.add_theme_color_override("font_color", OURO)
	_interacao.add_theme_color_override("font_color", MENTA)
	_estilizar_botao(_fechar)
	_fechar.pressed.connect(fechar_bancada)
	_montar_habilidades()
	_montar_equipamento()
	_atualizar_hud()

func sincronizar() -> void:
	_emitir_equipamento()
	if _dados.quarto_aberto:
		quarto_liberado.emit()

func _emitir_equipamento() -> void:
	equipamento_alterado.emit(_dados.tipos_equipados(), _dados.melhorias.duplicate(), _dados.cargas_equipadas())

func registrar_abate() -> void:
	var ja_aberto := _dados.quarto_aberto
	_dados.abater()
	_ganho += economia.moedas_por_abate
	_tempo_ganho = 1.2
	if not ja_aberto and _dados.quarto_aberto:
		quarto_liberado.emit()
		_dados.gravar()
	_atualizar_hud()
	if bancada_aberta:
		_atualizar_bancada()

func registrar_carga(mao: int, segundos: float) -> void:
	if mao not in [0, 1]:
		return
	var item: String = _dados.maos[mao]
	if not item.begins_with("spray_"):
		return
	var i := _dados.indice_lata(item)
	var exibido := roundi(float(_dados.reservas[i]) * 10.0)
	_dados.registrar_carga(mao, segundos)
	if exibido != roundi(float(_dados.reservas[i]) * 10.0):
		_atualizar_armas()

func confirmar_acerto() -> void:
	_tempo_acerto = 0.12
	_mira.text = "×"
	_mira.modulate = OURO

func definir_perto_da_bancada(perto: bool) -> void:
	if perto == _perto:
		return
	_perto = perto
	_interacao.visible = perto
	if not perto and bancada_aberta:
		fechar_bancada()

func alternar_bancada() -> void:
	if bancada_aberta:
		fechar_bancada()
	elif _perto:
		bancada_aberta = true
		_hud.hide()
		_modal.show()
		_atualizar_bancada()
		_dizer("")
		_abas[_ramo].grab_focus()
		bancada_alterada.emit(true)

func fechar_bancada() -> void:
	if not bancada_aberta:
		return
	bancada_aberta = false
	_modal.hide()
	_hud.show()
	_dados.gravar()
	_atualizar_hud()
	bancada_alterada.emit(false)

func _process(delta: float) -> void:
	if _tempo_acerto > 0.0:
		_tempo_acerto -= delta
		if _tempo_acerto <= 0.0:
			_mira.text = "·"
			_mira.modulate = Color.WHITE
	if _tempo_ganho > 0.0:
		_tempo_ganho -= delta
		if _tempo_ganho <= 0.0:
			_ganho = 0
			_atualizar_hud()
	_tempo_save += delta
	if _tempo_save >= 2.0:
		_tempo_save = 0.0
		if _dados.pendente:
			_dados.gravar()
			_aviso.text = _dados.aviso
			if bancada_aberta and not _dados.aviso.is_empty():
				_dizer("")

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE] and _dados != null:
		_dados.gravar()

func _atualizar_hud() -> void:
	_moedas.text = "%d moedas" % _dados.moedas
	if _ganho > 0:
		_moedas.text += "   +%d" % _ganho
	if _dados.quarto_aberto:
		_portal.text = "Quarto do portal aberto   ·   %d abates" % _dados.abates
	else:
		_portal.text = "Quarto trancado   ·   %d / %d abates" % [_dados.abates, economia.abates_para_abrir]
	_aviso.text = _dados.aviso
	var tipos := _dados.tipos_equipados()
	if "" not in tipos:
		_controles.text = "WASD   Mover\nBotão esquerdo / direito   Usar a mão correspondente"
	elif "chinelo" in tipos:
		_controles.text = "WASD   Mover\nBotão esquerdo   Golpear     ·     Direito   Arremessar"
	else:
		_controles.text = "WASD   Mover\nSegure o botão esquerdo para pulverizar"
	_atualizar_armas()

func _atualizar_armas() -> void:
	var linhas: PackedStringArray = []
	for mao: int in range(2):
		var item: String = _dados.maos[mao]
		if item != "":
			var lado := "ESQ" if mao == 0 else "DIR"
			linhas.append("%s   %s" % [lado, _nome_item(item)])
	_armas.text = "\n".join(linhas)

func _nome_item(item: String) -> String:
	var nome: String = Progresso.ITENS[item]
	if item.begins_with("spray_"):
		var restante: float = _dados.reservas[_dados.indice_lata(item)]
		return "%s   %s s" % [nome, ("%.1f" % restante).replace(".", ",")]
	return nome

func _montar_habilidades() -> void:
	for ramo: int in range(Economia.RAMOS.size()):
		var aba := Button.new()
		aba.text = Economia.RAMOS[ramo]
		aba.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		aba.toggle_mode = true
		_estilizar_botao(aba)
		aba.pressed.connect(_abrir_ramo.bind(ramo))
		_habilidades.get_node("Ramos").add_child(aba)
		_abas.append(aba)
	for id: String in Economia.HABILIDADES:
		var habilidade: Array = Economia.HABILIDADES[id]
		var painel := PanelContainer.new()
		painel.add_theme_stylebox_override("panel", _caixa(PAINEL, BORDA, 11, 7))
		_lista.add_child(painel)
		var coluna := VBoxContainer.new()
		coluna.add_theme_constant_override("separation", 2)
		painel.add_child(coluna)
		var linha := HBoxContainer.new()
		coluna.add_child(linha)
		var titulo := _rotulo(habilidade[0], 18, CREME)
		titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_child(titulo)
		var botao := Button.new()
		_estilizar_botao(botao)
		botao.pressed.connect(_comprar.bind(id))
		linha.add_child(botao)
		var texto: String = habilidade[3]
		if id == "lata_economica":
			texto = "Cada lata passa de %s para %s segundos de jato." % [str(economia.segundos_por_lata), str(economia.segundos_lata_economica)]
		var descricao := _rotulo(texto, 15, SUAVE)
		descricao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		coluna.add_child(descricao)
		var requisito := _rotulo("", 14, OURO)
		coluna.add_child(requisito)
		_cartoes[id] = {"painel": painel, "botao": botao, "requisito": requisito}

func _montar_equipamento() -> void:
	for mao: int in range(2):
		var nome := "Mão esquerda" if mao == 0 else "Mão direita"
		_equipamento.add_child(_rotulo(nome, 15, SUAVE))
		var seletor := OptionButton.new()
		seletor.fit_to_longest_item = false
		seletor.custom_minimum_size = Vector2(0, 38)
		_estilizar_botao(seletor)
		seletor.item_selected.connect(_selecionar_item.bind(mao))
		_equipamento.add_child(seletor)
		_seletores.append(seletor)
	_recarga = Button.new()
	_recarga.text = "Reabastecer sprays"
	_estilizar_botao(_recarga)
	_recarga.pressed.connect(_recarregar)
	_equipamento.add_child(_recarga)
	var ajuda := _rotulo("Reabastecimento gratuito na bancada.", 14, SUAVE)
	ajuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_equipamento.add_child(ajuda)

func _abrir_ramo(ramo: int) -> void:
	_ramo = ramo
	_atualizar_cartoes()
	(_habilidades.get_node("Scroll") as ScrollContainer).scroll_vertical = 0

func _atualizar_cartoes() -> void:
	for i: int in range(_abas.size()):
		_abas[i].set_pressed_no_signal(i == _ramo)
	for id: String in _cartoes:
		var card: Dictionary = _cartoes[id]
		var habilidade: Array = Economia.HABILIDADES[id]
		var requisito: String = habilidade[2]
		var adquirida := id in _dados.melhorias
		var bloqueada := requisito != "" and requisito not in _dados.melhorias
		var botao := card.botao as Button
		var condicao := card.requisito as Label
		(card.painel as Control).visible = habilidade[1] == _ramo
		botao.text = "Adquirida" if adquirida else "%d moedas" % economia.precos.get(id, 0)
		botao.disabled = not _dados.pode_comprar(id)
		condicao.visible = bloqueada
		if bloqueada:
			condicao.text = "Requer %s" % Economia.HABILIDADES[requisito][0]

func _atualizar_bancada() -> void:
	_saldo.text = "%d moedas" % _dados.moedas
	_atualizar_cartoes()
	for mao: int in range(2):
		var seletor := _seletores[mao]
		seletor.clear()
		seletor.add_item("Mão livre")
		seletor.set_item_metadata(0, "")
		seletor.set_item_disabled(0, _dados.maos[1 - mao] == "")
		for item: String in Progresso.ITENS:
			if _dados.possui(item):
				seletor.add_item(_nome_item(item))
				var indice := seletor.item_count - 1
				seletor.set_item_metadata(indice, item)
				if item == _dados.maos[mao]:
					seletor.select(indice)
		if _dados.maos[mao] == "":
			seletor.select(0)
	var falta_carga := false
	for i: int in range(2):
		if _dados.possui("spray_%d" % (i + 1)) and _dados.reservas[i] < _dados.capacidade():
			falta_carga = true
	_recarga.disabled = not falta_carga

func _comprar(id: String) -> void:
	if bancada_aberta and _dados.comprar(id):
		_confirmar_compra("Você adquiriu %s." % Economia.HABILIDADES[id][0])

func _selecionar_item(indice: int, mao: int) -> void:
	if not bancada_aberta:
		return
	var item: String = _seletores[mao].get_item_metadata(indice)
	if _dados.equipar(mao, item):
		_confirmar_compra("Equipamento atualizado.")
	else:
		_atualizar_bancada()

func _recarregar() -> void:
	if bancada_aberta:
		_dados.reabastecer()
		_confirmar_compra("Sprays reabastecidos.")

func _confirmar_compra(mensagem: String) -> void:
	_emitir_equipamento()
	_dados.gravar()
	_atualizar_hud()
	_atualizar_bancada()
	_dizer(mensagem)

func _dizer(mensagem: String) -> void:
	_feedback.text = mensagem if _dados.aviso.is_empty() else _dados.aviso

func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_color", cor)
	return rotulo

func _estilizar_botao(botao: Button) -> void:
	botao.add_theme_stylebox_override("normal", _caixa(Color("#293e40"), BORDA))
	botao.add_theme_stylebox_override("hover", _caixa(Color("#334d49"), MENTA))
	botao.add_theme_stylebox_override("pressed", _caixa(Color("#435140"), OURO))
	botao.add_theme_stylebox_override("disabled", _caixa(Color("#213033"), BORDA))
	botao.add_theme_color_override("font_color", CREME)
	botao.add_theme_color_override("font_disabled_color", Color("#a3b0a6"))
	botao.add_theme_font_size_override("font_size", 15)

func _caixa(fundo: Color, linha: Color, horizontal := 10, vertical := 6) -> StyleBoxFlat:
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = fundo
	caixa.border_color = linha
	caixa.set_border_width_all(1)
	caixa.set_corner_radius_all(3)
	caixa.content_margin_left = horizontal
	caixa.content_margin_right = horizontal
	caixa.content_margin_top = vertical
	caixa.content_margin_bottom = vertical
	return caixa
