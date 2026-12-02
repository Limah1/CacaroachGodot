extends Node3D

const INSTRUCAO := "Segure a mão e bata para a esquerda. Puxe à direita antes para ganhar embalo."
const CREME := Color("#e9dfca")
const OURO := Color("#d8b67c")
const MADEIRA := Color("#151519")

enum Fase { JOGADOR, RIVAL, VITORIA, BALCAO, QUADRO, TAVERNA, ALQUIMIA, CAMINHANDO, BEBENDO }
const Mao = preload("res://game/taverna/mao.gd")
const Modelo = preload("res://game/taverna/modelo_3d.gd")
const FORCA_BRINDE := 0.68
# Nome, raridade e descrição aparecem juntos antes da escolha.
const BEBIDAS := [
	"Água da casa · Comum\nRecupera todo o HP.",
	"Gengibre ardido · Incomum\n½ HP e +3 de dano no próximo tapa.",
	"Malte de pedra · Rara\n½ HP e −5 de dano no próximo tapa recebido.",
	"Espuma de ogro · Épica\n½ HP e +4 de dano nos próximos 2 tapas."
]
const Campanha = preload("res://game/taverna/campanha.gd")
const Equilibrio = preload("res://game/taverna/equilibrio_duelo.gd")
const Ajustes = preload("res://game/taverna/ajustes_combate.gd")
const MODELOS_BEBIDAS := ["CanecaDaCasa", "GengibreArdido", "MalteDePedra", "EspumaDeOgro"]

@export var equilibrio: Equilibrio = Campanha.EQUILIBRIO_PADRAO

@onready var plateia = $Plateia
var campanha := Campanha.new()
var ajustes := Ajustes.new()
var oponente := 0
var primeiro_duelo_orc := false
var revides := 0
var nome := Label.new()
var proximo := Button.new()
var aviso_save := Label.new()
var rotulo_saldo := Label.new()
var fase := Fase.JOGADOR
var hp := 0
var bebida := 0
var cargas := 0
var ficha := VBoxContainer.new()
var tremor_ficha := Vector2.ZERO
var efeito_ficha: Tween
var restos_ficha: Node2D
var rachadura_ficha := Line2D.new()
var rastro_dano := ColorRect.new()
var numero_dano := Label.new()
var painel_hp := VBoxContainer.new()
var barra_hp := ProgressBar.new()
var rotulo_hp := Label.new()
var menu_bar := VBoxContainer.new()
const COURO := preload("res://game/taverna/couro.tres")
var mao_rival: Mao
@onready var camera: Camera3D = $Camera
@onready var cabeca_jogador: Marker3D = $Camera/CabecaJogador
@onready var posto_balcao: Marker3D = $PosicoesDuelo/NoBalcao
@onready var posto_alquimia: Marker3D = $PosicoesDuelo/NoAlquimista
@onready var expositor: Node3D = $SalaVoxel/MesaLateral
@onready var bebidas_balcao: Node3D = $SalaVoxel/Balcao/BebidasDoBalcao
@onready var pose_duelo := camera.global_transform
var revelacao_vitoria: Tween
var consumo: Tween
var item_consumo: Node3D
var itens_expostos: Array[Node3D] = []
var ofertas_balcao: Array[int] = []
var bebidas_expostas: Array[Node3D] = []
var item_em_hover: Node3D
var foco_item := -1
var tooltip_item := PanelContainer.new()
var detalhes_item := Label.new()
var vida := 0
var barra := ProgressBar.new()
var placar := Label.new()
var dica := Label.new()
var resultado := VBoxContainer.new()
var vitoria := Label.new()
var som := AudioStreamPlayer.new()
var palpebra_superior := ColorRect.new()
var palpebra_inferior := ColorRect.new()
var visao_impacto := ColorRect.new()
var material_visao := ShaderMaterial.new()

func _ready() -> void:
	var tema := tema_da_taverna()
	add_child(ajustes)
	equilibrio = ajustes.configurar(equilibrio if equilibrio != null else Campanha.EQUILIBRIO_PADRAO,
			tema, metal(Color("#191410"), OURO, 22))
	ajustes.abriu.connect(_pausar_interacao)
	ajustes.aplicado.connect(_aplicar_equilibrio)
	campanha.equilibrio = equilibrio
	hp = equilibrio.vida_jogador
	vida = equilibrio.desafiante(oponente).vida
	_virar_atendente($SalaVoxel/Alquimista, posto_alquimia.global_position)
	_virar_atendente($SalaVoxel/Taverneiro, posto_balcao.global_position)
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color("#352632")
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("#bac8de")
	ambiente.ambient_light_energy = 0.34
	$Camera.environment = ambiente
	mao_rival = Mao.new()
	mao_rival.automatico = true
	add_child(mao_rival)
	mao_rival.acertou.connect(_receber_tapa)
	mao_rival.hide()
	criar_interface(tema)
	_montar_mostruario()
	var camada_impacto := CanvasLayer.new()
	camada_impacto.layer = 10
	add_child(camada_impacto)
	material_visao.shader = preload("res://game/taverna/visao_impacto.gdshader")
	visao_impacto.material = material_visao
	visao_impacto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada_impacto.add_child(visao_impacto)
	visao_impacto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_embacar_visao(0.0)
	for palpebra in [palpebra_superior, palpebra_inferior]:
		palpebra.color = Color.BLACK
		palpebra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		camada_impacto.add_child(palpebra)
		palpebra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fechar_olhos(0.0)
	som.stream = som_de_tapa()
	add_child(som)
	$Mao.acertou.connect(_acertou)
	campanha.carregar()
	_atualizar_saldo()
	_hub()

func _virar_atendente(personagem: Node3D, em_direcao_a: Vector3) -> void:
	var direcao := em_direcao_a - personagem.global_position
	personagem.rotation.y = atan2(direcao.x, direcao.z)

func metal(fundo: Color, borda: Color, margem := 0) -> StyleBoxFlat:
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = fundo
	caixa.border_color = borda
	caixa.set_border_width_all(1)
	caixa.content_margin_left = margem
	caixa.content_margin_right = margem
	caixa.content_margin_top = 4 if margem else 0
	caixa.content_margin_bottom = caixa.content_margin_top
	return caixa

func tema_da_taverna() -> Theme:
	var tema := Theme.new()
	var fonte := SystemFont.new()
	fonte.font_names = PackedStringArray(["Baskerville", "Georgia", "Liberation Serif", "serif"])
	tema.default_font = fonte
	tema.default_font_size = 20
	for estado: String in ["normal", "hover", "pressed", "disabled"]:
		var fundos := {"normal": "#171511", "hover": "#794017", "pressed": "#573016", "disabled": "#191817"}
		var bordas := {"normal": "#786549", "hover": "#d4b178", "pressed": "#e3c99a", "disabled": "#514a41"}
		var linha := metal(Color(fundos[estado]), Color(bordas[estado]), 18)
		linha.set_border_width_all(0)
		linha.border_width_bottom = 1
		tema.set_stylebox(estado, "Button", linha)
	var foco := metal(Color("#794017"), OURO)
	foco.border_width_left = 4
	tema.set_stylebox("focus", "Button", foco)
	tema.set_color("font_color", "Button", CREME)
	tema.set_color("font_disabled_color", "Button", Color("#ada596"))
	tema.set_stylebox("background", "ProgressBar", metal(Color("#211b1b"), Color("#997c51")))
	tema.set_stylebox("fill", "ProgressBar", metal(Color("#922f37"), Color("#bf6756")))
	return tema

func moldura(painel: Control, margem: int) -> void:
	var caixa := metal(Color("#131316eb"), Color("#89724f"))
	painel.resized.connect(painel.queue_redraw)
	painel.draw.connect(func():
		var area := Rect2(Vector2.ZERO, painel.size).grow(margem)
		painel.draw_style_box(caixa, area)
		painel.draw_texture_rect(COURO, area.grow(-1), true)
		painel.draw_rect(area.grow(-5), Color("#6b5033"), false, 1)
		for canto: Vector2 in [area.position, area.end, Vector2(area.end.x, area.position.y), Vector2(area.position.x, area.end.y)]:
			painel.draw_colored_polygon(PackedVector2Array([canto + Vector2.UP*4, canto + Vector2.RIGHT*4, canto + Vector2.DOWN*4, canto + Vector2.LEFT*4]), OURO)
	)

func texto(rotulo: Label, conteudo: String, tamanho: int) -> void:
	rotulo.text = conteudo
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_color", OURO if tamanho >= 28 else CREME)
	rotulo.add_theme_constant_override("outline_size", 2)
	rotulo.add_theme_color_override("font_outline_color", MADEIRA)
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE

func criar_interface(tema: Theme) -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	var tela := Control.new()
	tela.theme = tema
	camada.add_child(tela)
	var vinheta := ColorRect.new()
	tela.add_child(vinheta)
	vinheta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vinheta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sombra := Shader.new()
	sombra.code = "shader_type canvas_item; void fragment(){vec2 p = (UV-0.5)*2.0; float edge = smoothstep(0.25,1.45,length(p)); COLOR=vec4(0.035,0.032,0.048,edge*0.61);}"
	var material := ShaderMaterial.new()
	material.shader = sombra
	vinheta.material = material
	tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var painel_saldo := PanelContainer.new()
	tela.add_child(painel_saldo)
	painel_saldo.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	painel_saldo.offset_left = -192
	painel_saldo.offset_right = -20
	painel_saldo.offset_top = 20
	painel_saldo.offset_bottom = 62
	painel_saldo.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	painel_saldo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel_saldo.add_theme_stylebox_override("panel", metal(Color("#171514ed"), OURO, 14))
	painel_saldo.add_child(rotulo_saldo)
	texto(rotulo_saldo, "", 28)
	rotulo_saldo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	tela.add_child(aviso_save)
	aviso_save.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	aviso_save.offset_left = -410
	aviso_save.offset_right = -20
	aviso_save.offset_top = 70
	texto(aviso_save, "", 16)
	aviso_save.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tela.add_child(ficha)
	moldura(ficha, 12)
	ficha.custom_minimum_size.x = 320
	ficha.mouse_filter = Control.MOUSE_FILTER_IGNORE

	texto(nome, "Ladrão de capuz", 32)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ficha.add_child(nome)
	ficha.add_child(barra)
	barra.custom_minimum_size = Vector2(318, 34)
	barra.max_value = vida
	barra.show_percentage = false
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ficha.add_child(rachadura_ficha)
	rachadura_ficha.width = 2.5
	rachadura_ficha.default_color = Color("#ffd287")
	rachadura_ficha.hide()
	barra.add_child(rastro_dano)
	rastro_dano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rastro_dano.hide()
	tela.add_child(numero_dano)
	numero_dano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	numero_dano.z_index = 2
	numero_dano.hide()
	_rotulo_na_barra(barra, placar)
	tela.add_child(painel_hp)
	moldura(painel_hp, 8)
	painel_hp.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	painel_hp.offset_left = -225
	painel_hp.offset_right = 225
	painel_hp.offset_top = -76
	painel_hp.offset_bottom = -22
	painel_hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel_hp.add_child(barra_hp)
	barra_hp.max_value = equilibrio.vida_jogador
	barra_hp.show_percentage = false
	barra_hp.custom_minimum_size = Vector2(260, 34)
	_rotulo_na_barra(barra_hp, rotulo_hp)
	barra_hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.add_child(menu_bar)
	moldura(menu_bar, 22)
	menu_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu_bar.offset_left = -45
	menu_bar.offset_top = -155
	menu_bar.add_theme_constant_override("separation", 10)
	menu_bar.hide()
	tela.add_child(dica)
	dica.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dica.offset_top = -123
	dica.offset_bottom = -79
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto(dica, INSTRUCAO, 23)
	tela.add_child(resultado)
	moldura(resultado, 14)
	resultado.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	resultado.offset_left = -260
	resultado.offset_right = 260
	resultado.offset_top = -285
	resultado.offset_bottom = -45
	texto(vitoria, "Duelo vencido!", 32)
	vitoria.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	resultado.add_child(vitoria)
	var repetir := Button.new()
	repetir.text = "Desafiar de novo"
	repetir.add_theme_font_size_override("font_size", 22)
	resultado.add_child(repetir)
	repetir.pressed.connect(_repetir)
	proximo.text = "Próximo desafiante"
	resultado.add_child(proximo)
	proximo.pressed.connect(func(): _desafiar(oponente + 1))
	var voltar := Button.new()
	voltar.text = "Voltar à taverna"
	resultado.add_child(voltar)
	voltar.pressed.connect(_hub)
	resultado.hide()
	tela.add_child(tooltip_item)
	tooltip_item.z_index = 4
	tooltip_item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip_item.add_theme_stylebox_override("panel", metal(Color("#171514f7"), OURO, 14))
	tooltip_item.add_child(detalhes_item)
	texto(detalhes_item, "", 19)
	tooltip_item.hide()

func _rotulo_na_barra(medidor: ProgressBar, rotulo: Label) -> void:
	medidor.add_child(rotulo)
	rotulo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texto(rotulo, "", 21)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.add_theme_color_override("font_outline_color", Color("#201315"))
	rotulo.add_theme_constant_override("outline_size", 5)

func _preparar_mao_jogador() -> void:
	$Mao.configurar_plano($Camera, $Camera/DescansoMao.global_position, $Taverna.ponto_bochecha, false)

func _process(_delta: float) -> void:
	if fase == Fase.BALCAO or fase == Fase.ALQUIMIA:
		_atualizar_hover_itens()
	if not ficha.visible:
		return
	var bochecha: Marker3D = $Taverna.ponto_bochecha
	var ponto := camera.unproject_position(bochecha.global_position)
	var tela := get_viewport().get_visible_rect().size
	ficha.position = Vector2(
		clampf(ponto.x - ficha.size.x * 0.5, 8.0, maxf(8.0, tela.x - ficha.size.x - 8.0)),
		clampf(ponto.y - ficha.size.y - 135.0, 8.0, maxf(8.0, tela.y - ficha.size.y - 8.0))
	) + tremor_ficha

func _limpar_efeito_ficha() -> void:
	if efeito_ficha:
		efeito_ficha.kill()
	if is_instance_valid(restos_ficha):
		restos_ficha.hide()
		restos_ficha.queue_free()
		restos_ficha = null
	ficha.modulate = Color.WHITE
	tremor_ficha = Vector2.ZERO
	rastro_dano.hide()
	numero_dano.hide()
	rachadura_ficha.hide()

func _feedback_dano(dano: int, vida_anterior: int, forca: float, critico: bool) -> void:
	_limpar_efeito_ficha()
	var peso := clampf(float(dano) / 36.0 * 0.7 + forca * 0.3, 0.0, 1.0)
	var cor := Color("#ffdb86").lerp(Color("#ff814a"), peso)
	var inicio := barra.size.x * vida / barra.max_value
	var largura := barra.size.x * (vida_anterior - vida) / barra.max_value
	rastro_dano.position = Vector2(inicio, 1)
	rastro_dano.size = Vector2(largura, maxf(1.0, barra.size.y - 2.0))
	rastro_dano.color = cor
	rastro_dano.show()
	texto(numero_dano, ("Crítico!  " if critico else "") + ("−%d" % dano), roundi(22 + peso * 22))
	numero_dano.add_theme_color_override("font_color", cor)
	numero_dano.reset_size()
	numero_dano.position = ficha.position + Vector2(ficha.size.x - 65.0, 36.0)
	numero_dano.modulate.a = 1.0
	numero_dano.show()
	var fatal := vida == 0
	var duracao := 0.30 if fatal else lerpf(0.14, 0.28, peso)
	var amplitude := lerpf(9.0, 17.0, peso) if fatal else lerpf(2.0, 9.0, peso)
	ficha.modulate = Color(1.42, 1.22, 1.10, 1)
	efeito_ficha = create_tween().set_parallel(true)
	efeito_ficha.tween_method(func(t: float) -> void:
		tremor_ficha = Vector2(sin(t * TAU * 4.0), cos(t * TAU * 3.0) * 0.48) * amplitude * (1.0 - t)
	, 0.0, 1.0, duracao)
	efeito_ficha.tween_property(ficha, "modulate", Color.WHITE, duracao)
	efeito_ficha.tween_property(rastro_dano, "size:x", 0.0, duracao).set_delay(0.06)
	efeito_ficha.tween_property(numero_dano, "position:y", numero_dano.position.y - 55.0, 0.48)
	efeito_ficha.tween_property(numero_dano, "modulate:a", 0.0, 0.24).set_delay(0.24)
	if fatal:
		var s := ficha.size
		rachadura_ficha.points = PackedVector2Array([
			s * Vector2(0.42, 0.0), s * Vector2(0.53, 0.31),
			s * Vector2(0.46, 0.45), s * Vector2(0.61, 0.64),
			s * Vector2(0.52, 0.78), s * Vector2(0.61, 1.0)
		])
		efeito_ficha.tween_callback(rachadura_ficha.show).set_delay(0.12)
		efeito_ficha.tween_callback(_quebrar_ficha).set_delay(duracao)

func _quebrar_ficha() -> void:
	restos_ficha = Node2D.new()
	ficha.get_parent().add_child(restos_ficha)
	restos_ficha.position = ficha.position
	var tamanho := ficha.size
	var centro := tamanho * Vector2(0.54, 0.47)
	var bordas := PackedVector2Array([
		Vector2.ZERO, Vector2(tamanho.x * 0.42, 0), Vector2(tamanho.x, 0),
		Vector2(tamanho.x, tamanho.y * 0.58), tamanho,
		Vector2(tamanho.x * 0.33, tamanho.y), Vector2(0, tamanho.y), Vector2(0, tamanho.y * 0.43)
	])
	ficha.hide()
	for i in bordas.size():
		var a := bordas[i]
		var b := bordas[(i + 1) % bordas.size()]
		var meio := (a + b + centro) / 3.0
		var fragmento := Polygon2D.new()
		fragmento.polygon = PackedVector2Array([a - meio, b - meio, centro - meio])
		fragmento.color = Color("#31251d").lightened(float(i % 3) * 0.07)
		fragmento.position = meio
		restos_ficha.add_child(fragmento)
		var contorno := Line2D.new()
		contorno.points = fragmento.polygon
		contorno.closed = true
		contorno.width = 2.0
		contorno.default_color = Color("#b78b51")
		fragmento.add_child(contorno)
		var cair := fragmento.create_tween().set_parallel(true)
		var direcao := (meio - centro).normalized()
		cair.tween_property(fragmento, "position", meio + direcao * 76.0 + Vector2(0, 92), 0.42)
		cair.tween_property(fragmento, "rotation", (1.0 if direcao.x > 0 else -1.0) * 0.8, 0.42)
		cair.tween_property(fragmento, "modulate:a", 0.0, 0.24).set_delay(0.18)
		cair.chain().tween_callback(fragmento.queue_free)

func atualizar_vida() -> void:
	barra.value = vida
	placar.text = "%d / %d" % [vida, equilibrio.desafiante(oponente).vida]

	barra_hp.value = hp
	rotulo_hp.text = "Sua vida   %d / %d" % [hp, equilibrio.vida_jogador]
	if cargas > 0:
		rotulo_hp.text += "   ·   %s ×%d" % [BEBIDAS[bebida].split(" · ")[0], cargas]

func _pausar_interacao() -> void:
	_limpar_hover_itens()
	if fase == Fase.JOGADOR and $Mao.agarrada:
		$Mao.reiniciar()

func _aplicar_equilibrio(novo: Equilibrio) -> void:
	var vida_maxima_rival := novo.desafiante(oponente).vida
	hp = ceili(float(hp) * novo.vida_jogador / equilibrio.vida_jogador)
	vida = ceili(float(vida) * vida_maxima_rival / equilibrio.desafiante(oponente).vida)
	equilibrio = novo
	campanha.equilibrio = novo
	barra_hp.max_value = novo.vida_jogador
	barra.max_value = vida_maxima_rival
	$Mao.dano_base = campanha.dano_base()
	mao_rival.dano_base = novo.desafiante(oponente).dano_base
	if fase == Fase.QUADRO:
		for i in Campanha.RIVAIS.size():
			var botao := menu_bar.get_child(i + 1) as Button
			botao.text = _rotulo_do_desafio(i)
	atualizar_vida()

func _rolou_critico(chance: float) -> bool:
	return chance >= 100.0 or randf() * 100.0 < chance

func _acertou(dano: int, forca: float) -> void:
	if fase != Fase.JOGADOR:
		return
	$Mao.set_process_unhandled_input(false)
	$Mao.voltar()
	if cargas > 0 and bebida in [1, 3]:
		dano += 3 if bebida == 1 else 4
		cargas -= 1
	var critico := _rolou_critico(equilibrio.chance_critico_jogador)
	if critico:
		dano = roundi(dano * equilibrio.multiplicador_critico_jogador)
	var arremesso := dano >= 2 * vida
	var vida_anterior := vida
	vida = maxi(0, vida - dano)
	atualizar_vida()
	_feedback_dano(dano, vida_anterior, forca, critico)
	var impacto_visual := clampf(forca * 0.7 + 0.3 * $Mao.bonus_do_golpe / maxf(1.0, $Mao.dano_base), 0, 1)
	if critico:
		impacto_visual = maxf(0.75, impacto_visual)
	var desprendeu: bool = $Taverna.reagir(impacto_visual, vida == 0, oponente, arremesso)
	plateia.reagir(impacto_visual, vida == 0, true,
			arremesso and impacto_visual >= FORCA_BRINDE, desprendeu, critico)
	som.pitch_scale = lerpf(1.3, 0.88, forca)
	som.volume_db = lerpf(-11, -4, forca)
	som.play()
	if vida == 0:
		fase = Fase.VITORIA
		cargas = 0
		var premio := campanha.premio(oponente)
		var primeira := oponente == campanha.vencidos
		campanha.vencer(oponente)
		_salvar()
		vitoria.text = "Vitória!   +%d moedas" % premio
		if primeira and oponente + 1 < Campanha.RIVAIS.size():
			vitoria.text += "\nLiberado: " + Campanha.RIVAIS[oponente + 1]
		elif primeira:
			vitoria.text += "\nQuadro de desafios completo!"
		proximo.visible = oponente + 1 < Campanha.RIVAIS.size()
		dica.hide()
		if arremesso:
			revelacao_vitoria = create_tween()
			revelacao_vitoria.tween_interval(0.25)
			revelacao_vitoria.tween_callback($Mao.hide)
			revelacao_vitoria.tween_interval(0.90 if plateia.brindando else 0.51)
			revelacao_vitoria.tween_callback(resultado.show)
		else:
			revelacao_vitoria = create_tween()
			revelacao_vitoria.tween_interval(0.72)
			revelacao_vitoria.tween_callback($Mao.hide)
			revelacao_vitoria.tween_callback(resultado.show)
	else:
		fase = Fase.RIVAL
		var impacto := ("Crítico!  " if critico else "") + ("%d de dano" % dano)
		if $Mao.bonus_do_golpe > 0:
			impacto += " (%d de embalo)" % $Mao.bonus_do_golpe
		dica.text = impacto + "   ·   Vez do adversário"
		var ataque := create_tween()
		ataque.tween_interval(0.42)
		ataque.tween_callback(_preparar_revide)
	atualizar_vida()

func _preparar_revide() -> void:
	if fase != Fase.RIVAL:
		return
	$Mao.hide()
	var bochecha: Marker3D = $Taverna.ponto_bochecha
	var para_direita := camera.unproject_position(bochecha.global_position).x < camera.unproject_position(cabeca_jogador.global_position).x
	var origem := bochecha.global_position + camera.global_basis.x * (-0.55 if para_direita else 0.55)
	mao_rival.configurar_plano(camera, origem, cabeca_jogador, para_direita)
	mao_rival.reiniciar()
	mao_rival.show()
	$Taverna.preparar_golpe(mao_rival, -1.0 if para_direita else 1.0, oponente)
	mao_rival.golpear_sozinho($Taverna.animar_golpe)

func _receber_tapa(dano: int, forca: float) -> void:
	if fase != Fase.RIVAL:
		return
	mao_rival.finalizar_golpe()
	revides += 1
	var atributos := equilibrio.desafiante(oponente)
	var critico := (primeiro_duelo_orc and revides == 2) or _rolou_critico(atributos.chance_critico)
	if critico:
		dano = roundi(dano * atributos.multiplicador_critico)
	if bebida == 2 and cargas > 0:
		dano = maxi(0, dano - 5)
		cargas -= 1
	hp = maxi(0, hp - dano)
	plateia.reagir(forca, hp == 0, false, false, false, critico)
	atualizar_vida()
	som.pitch_scale = lerpf(1.3, 0.88, forca)
	som.volume_db = lerpf(-11, -4, forca)
	som.play()
	var mensagem := ("Crítico!  " if critico else "") + ("Você recebeu %d de dano." % dano)
	dica.text = mensagem
	var recuo := _animar_visao_do_impacto(forca, critico)
	if hp == 0:
		recuo.tween_callback(func(): dica.text = "Você perdeu o duelo.")
		recuo.tween_interval(0.4)
		recuo.tween_callback(_abrir_balcao)
	else:
		recuo.tween_callback(_devolver_vez.bind(mensagem))

func _fechar_olhos(fechamento: float) -> void:
	palpebra_superior.set_anchor(SIDE_BOTTOM, fechamento * 0.5, true)
	palpebra_inferior.set_anchor(SIDE_TOP, 1.0 - fechamento * 0.5, true)
	palpebra_superior.visible = fechamento > 0.0
	palpebra_inferior.visible = fechamento > 0.0

func _embacar_visao(intensidade: float) -> void:
	material_visao.set_shader_parameter("intensidade", intensidade)
	visao_impacto.visible = intensidade > 0.001

func _animar_visao_do_impacto(forca: float, critico: bool) -> Tween:
	var repouso := camera.transform
	var lado := -1.0 if randi_range(0, 1) == 0 else 1.0
	var giro := deg_to_rad(lerpf(12.0, 23.0, forca) * lado)
	var angulo := deg_to_rad(22.0 if critico else -3.0)
	var desvio := Basis.from_euler(Vector3(angulo, giro, deg_to_rad(6.0 * lado)))
	var pico := Transform3D(repouso.basis * desvio, repouso.origin)
	if critico:
		pico.origin.y += 0.30
	var piscada := 0.40 if critico else 1.0
	var desfoque := 1.0 if critico else 0.48
	var recuo := create_tween().set_trans(Tween.TRANS_SINE)
	recuo.tween_property(camera, "transform", pico, 0.17 if critico else 0.13).set_ease(Tween.EASE_OUT)
	recuo.parallel().tween_method(_fechar_olhos, 0.0, piscada, 0.09).set_delay(0.12 if critico else 0.09)
	if critico:
		recuo.parallel().tween_method(_embacar_visao, 0.0, desfoque, 0.17)
	recuo.tween_interval(0.09)
	recuo.tween_callback(mao_rival.hide)
	recuo.tween_callback($Taverna.recolher_braco)
	recuo.tween_callback(_embacar_visao.bind(desfoque))
	recuo.tween_method(_fechar_olhos, piscada, 0.0, 0.28)
	recuo.parallel().tween_method(_embacar_visao, desfoque, 0.0, 1.12 if critico else 0.81).set_ease(Tween.EASE_IN_OUT)
	if critico:
		var abaixo := repouso.rotated_local(Vector3.RIGHT, deg_to_rad(-5.0))
		abaixo.origin.y -= 0.065
		recuo.parallel().tween_property(camera, "transform", abaixo, 0.29).set_ease(Tween.EASE_IN_OUT)
		recuo.parallel().tween_property(camera, "transform", repouso, 0.50).from(abaixo).set_delay(0.29).set_ease(Tween.EASE_OUT)
	else:
		recuo.parallel().tween_property(camera, "transform", repouso, 0.81).set_ease(Tween.EASE_IN_OUT)
	return recuo

func _devolver_vez(mensagem: String) -> void:
	$Mao.show()
	fase = Fase.JOGADOR
	dica.text = "Sua vez   ·   " + mensagem
	$Mao.set_process_unhandled_input(true)

func _caminhar(destino: Transform3D, volta_do_balcao := false) -> void:
	var origem := camera.global_transform
	if origem.is_equal_approx(destino):
		return
	if fase == Fase.VITORIA:
		hp = equilibrio.vida_jogador
		bebida = 0
		cargas = 0
	fase = Fase.CAMINHANDO
	_limpar_hover_itens()
	_encerrar_consumo()
	_limpar_efeito_ficha()
	menu_bar.hide()
	resultado.hide()
	ficha.hide()
	dica.hide()
	$Mao.hide()
	$Mao.set_process_unhandled_input(false)
	$Taverna.mostrar_rival(false)
	plateia.abrir_passagem(origem.origin, destino.origin)

	var direcao := destino.origin - origem.origin
	var rumo := Basis.looking_at(Vector3(direcao.x, -0.12, direcao.z))
	var duracao := maxf(1.65 if volta_do_balcao else 0.8, direcao.length() / 1.18)
	if volta_do_balcao:
		plateia.incentivar(duracao)
	var caminhada := create_tween()
	caminhada.tween_method(func(t: float) -> void:
		var peso := smoothstep(0.0, 0.24, t)
		var chegada := smoothstep(0.55, 1.0, t)
		var giro := origem.basis.slerp(rumo, peso).slerp(destino.basis, chegada)
		var pos := origem.origin.lerp(destino.origin, smoothstep(0.0, 1.0, t))
		pos.y += sin(t * TAU * duracao * 2.1) * sin(t * PI) * 0.038
		camera.global_transform = Transform3D(giro, pos)
	, 0.0, 1.0, duracao)
	await caminhada.finished
	camera.global_transform = destino

func _abrir_balcao() -> void:
	cargas = 0
	atualizar_vida()
	await _caminhar(posto_balcao.global_transform)
	_limpar_hover_itens()
	var especiais := [1, 2, 3]
	especiais.shuffle()
	ofertas_balcao.assign([0, especiais[0], especiais[1]])
	bebidas_expostas.clear()
	for nome_modelo: String in MODELOS_BEBIDAS:
		(bebidas_balcao.get_node(nome_modelo) as Node3D).hide()
	for i in ofertas_balcao.size():
		var oferta := bebidas_balcao.get_node(MODELOS_BEBIDAS[ofertas_balcao[i]]) as Node3D
		oferta.position = Vector3(-0.68 + i * 0.65, 1.295, 0.38)
		oferta.show()
		bebidas_expostas.append(oferta)
	menu_bar.hide()
	fase = Fase.BALCAO

func _beber(id: int) -> void:
	if fase != Fase.BALCAO or id < 0 or id >= MODELOS_BEBIDAS.size():
		return
	fase = Fase.BEBENDO
	_limpar_hover_itens()
	bebida = id
	hp = equilibrio.vida_jogador if id == 0 else ceili(equilibrio.vida_jogador * 0.5)
	cargas = [0, 1, 1, 2][id]
	atualizar_vida()
	await _animar_bebida(id)
	await _quadro(true)

func _animar_bebida(id: int) -> void:
	var oferta := bebidas_balcao.get_node(MODELOS_BEBIDAS[id]) as Node3D
	var pose := camera.global_transform.affine_inverse() * oferta.global_transform
	var recipiente := oferta.duplicate(0) as Node3D
	oferta.hide()
	item_consumo = Node3D.new()
	camera.add_child(item_consumo)
	item_consumo.position = pose.origin
	item_consumo.add_child(recipiente)
	recipiente.transform = Transform3D(pose.basis, Vector3.ZERO)
	recipiente.show()
	Modelo.peca(item_consumo, Modelo.BLOCO, Vector3(0.13, 0.11, 0.025),
			Vector3(0.13, 0.14, 0.13), Color("#bd8363"))
	var antebraco := Modelo.peca(item_consumo, Modelo.BLOCO, Vector3(0.24, -0.12, 0.10),
			Vector3(0.14, 0.47, 0.16), Color("#53332a"))
	antebraco.rotation.z = 0.46

	var garrafa := id != 0
	consumo = create_tween().set_trans(Tween.TRANS_SINE)
	consumo.tween_property(item_consumo, "position", Vector3(0.28, -0.47 if garrafa else -0.33, -0.64), 0.27)
	consumo.parallel().tween_property(recipiente, "rotation", Vector3.ZERO, 0.27)
	if garrafa:
		consumo.tween_callback((recipiente.get_node("Rolha") as Node3D).hide)
	consumo.tween_property(item_consumo, "position", Vector3(0.12, -0.24, -0.51 if garrafa else -0.40), 0.17)
	consumo.parallel().tween_property(item_consumo, "rotation:x", 1.12, 0.17)
	consumo.tween_interval(0.24)
	if not garrafa:
		consumo.tween_callback((recipiente.get_node("Agua") as Node3D).hide)
	consumo.tween_property(item_consumo, "position", Vector3(0.42, -0.84, -0.52), 0.21)
	consumo.parallel().tween_property(item_consumo, "rotation:x", 0.0, 0.21)
	await consumo.finished
	_concluir_consumo()

func _atualizar_saldo() -> void:
	rotulo_saldo.text = "%d moedas" % campanha.moedas

func _salvar() -> void:
	_atualizar_saldo()
	var erro := campanha.salvar()
	aviso_save.text = "" if erro == OK else "Falha ao salvar progresso: " + error_string(erro)

func _limpar_menu() -> void:
	for item in menu_bar.get_children():
		menu_bar.remove_child(item)
		item.queue_free()

func _pagina(destino: Fase, titulo: String) -> void:
	_limpar_efeito_ficha()
	if revelacao_vitoria:
		revelacao_vitoria.kill()
	_encerrar_consumo()
	if fase == Fase.VITORIA:
		hp = equilibrio.vida_jogador
		bebida = 0
		cargas = 0
	fase = destino
	_limpar_menu()
	resultado.hide()
	dica.hide()
	ficha.hide()
	$Mao.hide()
	$Mao.set_process_unhandled_input(false)
	$Taverna.mostrar_rival(false)
	menu_bar.custom_minimum_size.x = 545
	menu_bar.offset_left = -160
	menu_bar.offset_top = -200
	menu_bar.reset_size.call_deferred()
	menu_bar.show()
	var retrato := mini(campanha.vencidos, 2) if destino == Fase.QUADRO else 3
	_cabecalho(titulo, retrato)
	atualizar_vida()

func _cabecalho(titulo: String, tipo: int) -> void:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 14)
	menu_bar.add_child(linha)
	var selo := TextureRect.new()
	selo.custom_minimum_size = Vector2(58, 58)
	selo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	selo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var medalhao := MarginContainer.new()
	linha.add_child(medalhao)
	moldura(medalhao, 1)
	medalhao.add_child(selo)
	var visor := SubViewport.new()
	visor.size = Vector2i(96, 96)
	visor.transparent_bg = true
	visor.own_world_3d = true
	selo.add_child(visor)
	var busto := Modelo.new()
	busto.montar(tipo)
	busto.rotation.y = 0.22
	visor.add_child(busto)
	var camera_retrato := Camera3D.new()
	camera_retrato.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera_retrato.size = 2.9 if tipo == 1 else 2.3
	camera_retrato.position = Vector3(0, 0.40, 4)
	camera_retrato.environment = camera.environment
	visor.add_child(camera_retrato)
	camera_retrato.make_current()
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-25, -30, 0)
	luz.light_color = Color("#ffe0bd")
	visor.add_child(luz)
	selo.texture = visor.get_texture()
	visor.render_target_update_mode = SubViewport.UPDATE_ONCE
	var rotulo := Label.new()
	texto(rotulo, titulo, 32)
	linha.add_child(rotulo)

func _legenda(mensagem: String, tamanho: int) -> void:
	var linha := Label.new()
	texto(linha, mensagem, tamanho)
	menu_bar.add_child(linha)

func _botao(pai: Container, mensagem: String, acao: Callable) -> Button:
	var botao := Button.new()
	botao.text = mensagem
	botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
	botao.add_theme_color_override("font_disabled_color", Color("#cdbeb0"))
	botao.custom_minimum_size.y = 42
	pai.add_child(botao)
	botao.pressed.connect(acao)
	return botao

func _hub() -> void:
	await _caminhar(pose_duelo)
	_pagina(Fase.TAVERNA, "Taverna do Tapa")
	_legenda("%d de 3 rivais vencidos" % campanha.vencidos, 20)
	_botao(menu_bar, "Quadro de desafios", _quadro).grab_focus()
	_botao(menu_bar, "Copa das Seis Mesas · demo de 30 min", _abrir_copa)
	_botao(menu_bar, "Conversar com o alquimista", _loja)
	_botao(menu_bar, "Ajustes de combate · F2", ajustes.abrir)
	_legenda("↑ ↓  Selecionar     Enter  Abrir", 16)

func _abrir_copa() -> void:
	get_tree().change_scene_to_file("res://game/taverna/copa.tscn")

func _quadro(volta_do_balcao := false) -> void:
	await _caminhar(pose_duelo, volta_do_balcao)
	_pagina(Fase.QUADRO, "Quadro de desafios")
	for i in Campanha.RIVAIS.size():
		_botao(menu_bar, _rotulo_do_desafio(i), _desafiar.bind(i)).disabled = i > campanha.vencidos
	_botao(menu_bar, "Voltar à taverna", _hub)
	(menu_bar.get_child(1 + mini(campanha.vencidos, 2)) as Button).grab_focus()
	_legenda("↑ ↓  Selecionar     Enter  Confirmar     Esc  Voltar", 16)

func _rotulo_do_desafio(i: int) -> String:
	var legenda := "%s   ·   %d HP   ·   %d moedas" % [
		Campanha.RIVAIS[i], equilibrio.desafiante(i).vida, campanha.premio(i)
	]
	if i > campanha.vencidos:
		legenda += "\nVença " + Campanha.RIVAIS[i - 1]
	elif i < campanha.vencidos:
		legenda += "   ✓"
	return legenda

func _loja() -> void:
	await _caminhar(posto_alquimia.global_transform)
	_limpar_hover_itens()
	menu_bar.hide()
	fase = Fase.ALQUIMIA

func _montar_mostruario() -> void:
	for i in Campanha.MELHORIAS.size():
		var item := _montar_consumivel(i, expositor)
		var base := 0.0
		for peca: MeshInstance3D in item.get_children():
			var volume: AABB = peca.transform * peca.get_aabb()
			base = minf(base, volume.position.y)
		item.scale = Vector3.ONE * 0.9
		item.position = Vector3((i - 1) * 0.4, 0.985 - base * item.scale.y, 0.10)
		itens_expostos.append(item)

func _objetos_da_visita() -> Array[Node3D]:
	if fase == Fase.BALCAO:
		return bebidas_expostas
	if fase == Fase.ALQUIMIA and not is_instance_valid(item_consumo):
		return itens_expostos
	return []

func _item_sob_cursor(ponto: Vector2, itens: Array[Node3D]) -> int:
	if not get_viewport().get_visible_rect().has_point(ponto):
		return -1
	var origem := camera.project_ray_origin(ponto)
	var fim := origem + camera.project_ray_normal(ponto) * 10.0
	var menor_distancia := INF
	var alvo := -1
	for i in itens.size():
		for peca: MeshInstance3D in itens[i].get_children():
			if not peca.is_visible_in_tree():
				continue
			var contato: Variant = peca.get_aabb().intersects_segment(peca.to_local(origem), peca.to_local(fim))
			if contato is Vector3:
				var distancia := origem.distance_squared_to(peca.to_global(contato))
				if distancia < menor_distancia:
					menor_distancia = distancia
					alvo = i
	return alvo

func _limpar_hover_itens() -> void:
	item_em_hover = null
	foco_item = -1
	tooltip_item.hide()

func _atualizar_hover_itens() -> void:
	var itens := _objetos_da_visita()
	if itens.is_empty():
		return
	var cursor := get_viewport().get_mouse_position()
	var alvo := foco_item if foco_item >= 0 else _item_sob_cursor(cursor, itens)
	if alvo < 0:
		_limpar_hover_itens()
		return
	var objeto := itens[alvo]
	if objeto != item_em_hover:
		item_em_hover = objeto
		detalhes_item.text = _descricao_item(alvo)
		tooltip_item.reset_size()
		tooltip_item.show()
	if foco_item >= 0:
		cursor = camera.unproject_position(objeto.global_position)
	var tamanho := tooltip_item.size
	var tela := get_viewport().get_visible_rect().size
	var pos := cursor + Vector2(18, 20)
	if pos.x + tamanho.x > tela.x - 8:
		pos.x = cursor.x - tamanho.x - 18
	pos.y = minf(pos.y, tela.y - tamanho.y - 8)
	tooltip_item.position = pos.max(Vector2(8, 8))

func _descricao_item(i: int) -> String:
	if fase == Fase.BALCAO:
		return BEBIDAS[ofertas_balcao[i]] + ("\nGrátis · Enter para beber" if foco_item >= 0 else "\nGrátis · Clique para beber")
	var motivo := campanha.impedimento(i)
	var acao := "Enter para comprar" if foco_item >= 0 else "Clique para comprar"
	return "%s   ·   %d moedas\n%s\n%s" % [
		Campanha.MELHORIAS[i], Campanha.PRECO[i], campanha.efeito(i),
		acao if motivo.is_empty() else motivo
	]

func _escolher_item(i: int) -> void:
	if fase == Fase.BALCAO:
		await _beber(ofertas_balcao[i])
	elif fase == Fase.ALQUIMIA:
		_comprar(i)

func _comprar(i: int) -> void:
	if fase == Fase.ALQUIMIA and not is_instance_valid(item_consumo) and campanha.comprar(i):
		_salvar()
		_consumir(i)

func _montar_consumivel(i: int, pai: Node3D) -> Node3D:
	var item := Node3D.new()
	pai.add_child(item)
	var bloco := Modelo.BLOCO
	match i:
		0:
			Modelo.peca(item, bloco, Vector3(0, -0.03, 0), Vector3(0.28, 0.25, 0.23), Color("#368876"))
			Modelo.peca(item, bloco, Vector3(0, 0.12, 0), Vector3(0.15, 0.09, 0.15), Color("#53a38d"))
			Modelo.peca(item, bloco, Vector3(0, 0.19, 0), Vector3(0.17, 0.065, 0.16), Color("#b7894e"))
			Modelo.peca(item, bloco, Vector3(0, -0.035, 0.12), Vector3(0.17, 0.12, 0.018), Color("#eabf78"))
		1:
			Modelo.peca(item, bloco, Vector3.ZERO, Vector3(0.38, 0.16, 0.30), Color("#ae6132"))
			Modelo.peca(item, bloco, Vector3(0, 0.09, 0), Vector3(0.29, 0.035, 0.23), Color("#e6b062"))
		2:
			Modelo.peca(item, bloco, Vector3.ZERO, Vector3(0.34, 0.22, 0.26), Color("#65392b"))
			var selo := Modelo.peca(item, bloco, Vector3(0, 0.116, 0), Vector3(0.15, 0.032, 0.15), Color("#e9b55e"))
			selo.rotation.y = PI * 0.25
	return item

func _consumir(i: int) -> void:
	_limpar_hover_itens()
	item_consumo = _montar_consumivel(i, $Camera)
	item_consumo.position = Vector3(2.1, -3.2, -2.5)
	item_consumo.scale = Vector3.ONE * 1.7
	Modelo.peca(item_consumo, SphereMesh.new(), Vector3(0.19, -0.18, 0), Vector3(0.37, 0.39, 0.29), Color("#bd8363"))
	var antebraco := Modelo.peca(item_consumo, CylinderMesh.new(), Vector3(0.53, -0.56, 0), Vector3(0.36, 1.04, 0.34), Color("#53332a"))
	antebraco.rotation.z = 0.58
	consumo = create_tween().set_trans(Tween.TRANS_QUAD)
	consumo.tween_property(item_consumo, "position", Vector3(0.41, -0.85, -1.6), 0.32)
	consumo.tween_property(item_consumo, "rotation:x", -1.0 if i == 0 else -0.26, 0.16)
	consumo.parallel().tween_property(item_consumo, "position:y", -0.48, 0.16)
	if i != 0:
		consumo.tween_callback(_morder)
	consumo.tween_interval(0.22)
	consumo.tween_property(item_consumo, "position", Vector3(2.1, -3.2, -2.5), 0.28)
	consumo.tween_callback(_concluir_consumo)

func _morder() -> void:
	item_consumo.get_child(0).hide()
	item_consumo.get_child(1).hide()

func _concluir_consumo() -> void:
	item_consumo.queue_free()
	item_consumo = null

func _encerrar_consumo() -> void:
	if consumo:
		consumo.kill()
	if is_instance_valid(item_consumo):
		item_consumo.hide()
		item_consumo.queue_free()
		item_consumo = null

func _desafiar(i: int) -> void:
	if fase not in [Fase.QUADRO, Fase.VITORIA] or i < 0 or i >= Campanha.RIVAIS.size() or i > campanha.vencidos:
		return
	if fase == Fase.VITORIA:
		hp = equilibrio.vida_jogador
		bebida = 0
		cargas = 0
	oponente = i
	_iniciar_duelo()

func _repetir() -> void:
	_desafiar(oponente)

func _iniciar_duelo() -> void:
	_limpar_efeito_ficha()
	if revelacao_vitoria:
		revelacao_vitoria.kill()
	fase = Fase.JOGADOR
	revides = 0
	primeiro_duelo_orc = oponente == Campanha.ORC and not campanha.enfrentou_orc
	if primeiro_duelo_orc:
		campanha.enfrentou_orc = true
		_salvar()
	vida = equilibrio.desafiante(oponente).vida
	barra.max_value = vida
	nome.text = Campanha.RIVAIS[oponente]
	$Mao.dano_base = campanha.dano_base()
	mao_rival.dano_base = equilibrio.desafiante(oponente).dano_base
	$Taverna.configurar_rival(oponente)
	menu_bar.hide()
	_limpar_menu()
	ficha.show()
	plateia.entrar()
	$Taverna.mostrar_rival(true)
	$Taverna.reiniciar()
	_preparar_mao_jogador()
	$Mao.set_process_unhandled_input(true)
	$Mao.reiniciar()
	$Mao.show()
	resultado.hide()
	dica.text = "Sua vez   ·   " + INSTRUCAO
	dica.show()
	atualizar_vida()

func som_de_tapa() -> AudioStreamWAV:
	var taxa := 22050
	var amostras := PackedByteArray()
	amostras.resize(4400)
	var ruido := RandomNumberGenerator.new()
	ruido.seed = 75
	for i in range(2200):
		var t := float(i) / taxa
		var estalo := ruido.randf_range(-1, 1) * exp(-95 * t)
		var grave := sin(TAU * (145 * t - 340 * t * t)) * exp(-38 * t)
		amostras.encode_s16(i * 2, roundi(28000 * (0.65 * estalo + 0.35 * grave)))
	var audio := AudioStreamWAV.new()
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate = taxa
	audio.data = amostras
	return audio


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and foco_item >= 0:
		_limpar_hover_itens()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var itens := _objetos_da_visita()
		if itens.is_empty():
			return
		var alvo := _item_sob_cursor(event.position, itens)
		if alvo >= 0:
			get_viewport().set_input_as_handled()
			_escolher_item(alvo)

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and fase in [Fase.QUADRO, Fase.ALQUIMIA]:
		get_viewport().set_input_as_handled()
		_hub()
		return
	var itens := _objetos_da_visita()
	if itens.is_empty():
		return
	var anterior := event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up")
	var seguinte := event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down")
	if anterior or seguinte:
		get_viewport().set_input_as_handled()
		if foco_item < 0:
			foco_item = itens.size() - 1 if anterior else 0
		else:
			foco_item = posmod(foco_item + (-1 if anterior else 1), itens.size())
		item_em_hover = null
	elif foco_item >= 0 and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_escolher_item(foco_item)
