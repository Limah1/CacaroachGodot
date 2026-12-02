extends Control

const ARQUIVO := "user://copa_seis_mesas.cfg"
const MESAS := ["Mesa dos Aprendizes", "Balcão do Porto", "Oficina dos Ferreiros", "Salão dos Dados", "Galeria dos Guardas", "Mesa da Coroa"]
const LICOES := ["Treine o tapa e a guarda. O centro vale um crítico.", "O alvo alterna entre perto e longe a cada troca.", "A guarda precisa entrar cedo. Prepare-se após o tapa.", "O ritmo alterna entre lento e rápido.", "Após duas trocas, o rival fecha a guarda. Mire no centro para atravessar.", "A final combina alvos alternados, mudanças de ritmo e guarda fechada."]
const RIVAIS := [
	["Grumete", "Copeira", "Aprendiz de tanoeiro", "Dona do salão"],
	["Remador", "Estivadora", "Timoneiro", "Capitã"],
	["Carvoeiro", "Fundidora", "Cuteleiro", "Mestra da forja"],
	["Carteador", "Crupiê", "Blefadora", "Rei dos dados"],
	["Sentinela", "Batedora", "Escudeiro", "Comandante"],
	["Arauto", "Condessa", "Regente", "Campeã da casa"]]
const SKILLS := ["Palma pesada", "Pulso firme", "Queixo de pedra"]
const EFEITOS := ["+2 de dano por acerto", "+0,025 de margem para acertar", "−2 de dano recebido por falha"]
const TOTAL := 24

var perfil := ConfigFile.new()
var vitorias := 0
var niveis := [0, 0, 0]
var caixa := VBoxContainer.new()
var titulo := Label.new()
var estado := Label.new()
var instrucao := Label.new()
var medidor := Control.new()
var escolhas := VBoxContainer.new()
var aviso := Label.new()
var lutando := false
var ataque := true
var pausa := 0.0
var tempo := 0.0
var duracao := 2.0
var alvo := 0.7
var troca := 0
var vida := 100
var rival := 100
var max_rival := 100

func _ready() -> void:
	perfil.load(ARQUIVO)
	vitorias = clampi(int(perfil.get_value("copa", "vitorias", 0)), 0, TOTAL)
	for i in niveis.size():
		niveis[i] = clampi(int(perfil.get_value("skills", str(i), 0)), 0, 3)
	var centro := CenterContainer.new()
	add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.add_child(caixa)
	caixa.custom_minimum_size.x = 820
	caixa.add_theme_constant_override("separation", 15)
	for item in [titulo, estado, medidor, instrucao, escolhas, aviso]:
		caixa.add_child(item)
	titulo.add_theme_font_size_override("font_size", 32)
	instrucao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	medidor.custom_minimum_size.y = 56
	medidor.draw.connect(_desenhar)
	_painel()

func _salvar() -> void:
	perfil.set_value("copa", "vitorias", vitorias)
	for i in niveis.size():
		perfil.set_value("skills", str(i), niveis[i])
	var erro := perfil.save(ARQUIVO + ".tmp")
	if erro == OK:
		erro = DirAccess.rename_absolute(ARQUIVO + ".tmp", ARQUIVO)
	aviso.text = "" if erro == OK else "Falha ao salvar: " + error_string(erro)

func _limpar() -> void:
	for b in escolhas.get_children():
		escolhas.remove_child(b)
		b.queue_free()

func _botao(rotulo: String, acao: Callable) -> void:
	var b := Button.new()
	escolhas.add_child(b)
	b.text = rotulo
	b.pressed.connect(acao)
	if escolhas.get_child_count() == 1:
		b.grab_focus()

func _mesa() -> int:
	return mini(floori(vitorias / 4.0), 5)

func _painel() -> void:
	lutando = false
	medidor.hide()
	_limpar()
	titulo.text = "Copa das Seis Mesas"
	estado.text = "%d / 24 vitórias     •     Palma %d     Pulso %d     Queixo %d" % [vitorias, niveis[0], niveis[1], niveis[2]]
	if vitorias == TOTAL:
		instrucao.text = "Você venceu a Campeã da casa e conquistou a Copa das Seis Mesas!"
		_botao("Disputar uma nova copa", _nova)
	elif floori(vitorias / 4.0) > int(niveis[0]) + int(niveis[1]) + int(niveis[2]):
		instrucao.text = "Mesa conquistada! Escolha uma habilidade para as próximas lutas."
		for i in niveis.size():
			if niveis[i] < 3:
				_botao("%s   •   nível %d   •   %s" % [SKILLS[i], niveis[i]+1, EFEITOS[i]], _treinar.bind(i))
	else:
		instrucao.text = "%s   •   Rival %d de 4\n%s\nEspaço ou clique quando o marcador passar pela faixa clara." % [MESAS[_mesa()], vitorias%4+1, LICOES[_mesa()]]
		_botao("Enfrentar " + RIVAIS[_mesa()][vitorias%4], _lutar)
	_botao("Voltar à taverna", func(): get_tree().change_scene_to_file("res://game/taverna/duelo.tscn"))

func _nova() -> void:
	vitorias = 0
	niveis = [0, 0, 0]
	_salvar()
	_painel()

func _treinar(i: int) -> void:
	niveis[i] += 1
	_salvar()
	_painel()

func _lutar() -> void:
	_limpar()
	lutando = true
	ataque = true
	troca = 0
	vida = 100
	max_rival = 108 + 9 * _mesa() + 5 * (vitorias % 4)
	rival = max_rival
	medidor.show()
	_turno()

func _turno() -> void:
	tempo = 0
	pausa = 0
	var mesa := _mesa()
	alvo = 0.72 if ataque else 0.60
	if mesa in [1, 5] and troca % 2 == 1:
		alvo -= 0.27
	if mesa == 2 and not ataque:
		alvo = 0.35
	duracao = 2.85 - 0.08 * (vitorias % 4)
	if mesa in [3, 5] and troca % 2 == 1:
		duracao *= 0.74
	titulo.text = "%s   •   %s" % [MESAS[mesa], RIVAIS[mesa][vitorias%4]]
	estado.text = "Você   %d / 100 HP         Rival   %d / %d HP" % [vida, rival, max_rival]
	instrucao.text = "TAPA   •   Acerte a faixa clara." if ataque else "GUARDA   •   Bloqueie na faixa clara."
	if ataque and _fechada():
		instrucao.text += "   Guarda fechada! Mire na linha central."
	medidor.queue_redraw()

func _fechada() -> bool:
	return _mesa() >= 4 and troca % 3 == 2

func _margem() -> float:
	return 0.135 - 0.009 * _mesa() + 0.025 * int(niveis[1])

func _desenhar() -> void:
	var w := medidor.size.x
	medidor.draw_rect(Rect2(0, 8, w, 40), Color.DIM_GRAY)
	medidor.draw_rect(Rect2((alvo-_margem())*w, 8, 2*_margem()*w, 40), Color.SILVER)
	medidor.draw_rect(Rect2((alvo-_margem()*0.34)*w, 8, 0.68*_margem()*w, 40), Color.WHITE_SMOKE)
	medidor.draw_line(Vector2(w*tempo/duracao, 0), Vector2(w*tempo/duracao, 56), Color.BLACK, 6)

func _process(delta: float) -> void:
	if not lutando:
		return
	if pausa > 0:
		pausa -= delta
		if pausa <= 0:
			if not ataque:
				troca += 1
			ataque = not ataque
			_turno()
		return
	tempo = minf(duracao, tempo + delta)
	medidor.queue_redraw()
	if tempo >= duracao:
		_resolver()

func _input(event: InputEvent) -> void:
	if not lutando:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_painel()
	elif event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		get_viewport().set_input_as_handled()
		if pausa <= 0:
			_resolver()

func _resolver() -> void:
	var erro := absf(tempo/duracao - alvo)
	var acerto := erro <= _margem()
	var critico := erro <= _margem()*0.34
	var mensagem: String
	if ataque:
		var dano := 0
		if acerto:
			dano = (13 if critico else 9) + 2 * int(niveis[0])
			if _fechada() and not critico:
				dano = 3
		rival = maxi(0, rival-dano)
		mensagem = ("No centro! " if critico else "") + "%d de dano." % dano if acerto else "Seu tapa passou no vazio."
	else:
		var dano := 0 if acerto else 12 + _mesa() - 2 * int(niveis[2])
		vida = maxi(0, vida-dano)
		mensagem = "Guarda perfeita!" if acerto else "Guarda aberta! −%d HP." % dano
	if rival == 0 or vida == 0:
		if rival == 0:
			vitorias += 1
			_salvar()
		_painel()
		instrucao.text = ("Vitória! " if rival == 0 else "Derrota. Tente novamente com a vida cheia. ") + instrucao.text
		return
	instrucao.text = mensagem
	estado.text = "Você   %d / 100 HP         Rival   %d / %d HP" % [vida, rival, max_rival]
	pausa = 0.7
