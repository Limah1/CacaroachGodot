extends SceneTree

const Duelo = preload("res://game/taverna/duelo.gd")
var jogo: Duelo
var falhas := 0

func verificar(ok: bool, detalhe: String) -> void:
	if not ok:
		falhas += 1
		push_error(detalhe)

func _initialize() -> void:
	call_deferred("executar")

func esperar_resposta() -> void:
	await create_timer(2.0).timeout

func executar() -> void:
	jogo = preload("res://game/taverna/duelo.tscn").instantiate()
	jogo.campanha.arquivo = "user://taverna_teste_%d.cfg" % Time.get_ticks_usec()
	jogo.ajustes.arquivo = ""
	root.add_child(jogo)
	jogo.equilibrio.chance_critico_jogador = 0.0
	for i in Duelo.Campanha.RIVAIS.size():
		jogo.equilibrio.desafiante(i).chance_critico = 0.0
	verificar(jogo.fase == Duelo.Fase.TAVERNA, "Campanha começa no balcão")
	jogo._quadro()
	jogo._desafiar(2)
	verificar(jogo.fase == Duelo.Fase.QUADRO, "Troll bloqueado no início")
	jogo._desafiar(0)
	var taverna := jogo.get_node("Taverna")
	var mao := jogo.get_node("Mao")
	var animacoes := taverna.rival.find_child("AnimationPlayer", true, false) as AnimationPlayer
	verificar(animacoes != null and animacoes.has_animation(&"idle")
		and animacoes.has_animation(&"slap_reaction") and animacoes.has_animation(&"recover"),
		"O GLB do bandido deve importar os três clipes")
	verificar(jogo.find_children("*", "Sprite3D", true, false).is_empty(), "Cena jogável ainda usa sprites como modelos")
	verificar(taverna.rival.expressao_atual == &"neutral", "O bandido começa com a expressão neutra")
	taverna.medroso = true
	var pegar := InputEventMouseButton.new()
	pegar.button_index = MOUSE_BUTTON_LEFT
	pegar.pressed = true
	pegar.position = jogo.get_node("Camera").unproject_position(mao.global_position)
	mao._unhandled_input(pegar)
	verificar(mao.agarrada, "A palma 3D deve aceitar a pegada")
	mao.position.x = 0
	taverna._process(0.12)
	verificar(taverna.rival.expressao_atual == &"angry", "O rosto do bandido muda quando a mão se aproxima")
	verificar(jogo.plateia.desde_impacto > 1.0, "Preparar tapa não dispara reação da plateia")
	var arrasto := InputEventMouseMotion.new()
	arrasto.position = jogo.get_node("Camera").unproject_position(Vector3(-2.5, 0.4, mao.position.z))
	mao._input(arrasto)
	verificar(jogo.vida < 50 and jogo.plateia.desde_impacto == 0.0, "Arrasto deve registrar o tapa e acionar a plateia")
	verificar(taverna.rival.expressao_atual == &"hit", "O bandido exibe a expressão de impacto no contato")
	var contato := [false]
	jogo.mao_rival.acertou.connect(func(dano: int, forca: float) -> void:
		var palma := Vector2(jogo.mao_rival.global_position.x, jogo.mao_rival.global_position.y)
		var centro := Vector2(jogo.cabeca_jogador.global_position.x, jogo.cabeca_jogador.global_position.y)
		contato[0] = dano == 12 and is_equal_approx(forca, 1.0) and is_equal_approx(((palma - centro) / Duelo.Mao.RAIOS).length(), 1.0)
	, CONNECT_ONE_SHOT)
	await esperar_resposta()
	verificar(contato[0], "Revide deve acertar o alvo invisível pelo mesmo cálculo de contato, força e dano")
	jogo.hp = jogo.equilibrio.vida_jogador
	jogo._iniciar_duelo()
	for id: int in [0, 1, 2, 3]:
		jogo.hp = 1
		var medroso: bool = jogo.get_node("Taverna").medroso
		jogo.get_node("Mao").acertou.emit(10, 0.0)
		jogo.get_node("Mao").acertou.emit(10, 0.0)
		verificar(jogo.vida == 40, "Dois tapas no mesmo turno")
		verificar(jogo.plateia.desde_impacto == 0.0 and taverna.rival.cabeca.rotation.z > 0.0, "Rival e plateia reagem no contato")
		await create_timer(4.5).timeout
		verificar(jogo.fase == Duelo.Fase.BALCAO and jogo.hp == 0, "Derrota deve abrir o balcão")
		verificar(jogo.get_node("Taverna").medroso == medroso, "Personalidade mudou durante o combate")
		verificar(jogo.bebidas_expostas.size() == 3 and not jogo.menu_bar.visible, "O balcão oferece três objetos 3D")
		verificar(jogo.ofertas_balcao[0] == 0 and jogo.ofertas_balcao[1] != jogo.ofertas_balcao[2], "Oferta inválida")
		var indice := jogo.ofertas_balcao.find(id)
		if indice >= 0:
			await jogo._escolher_item(indice)
		else:
			await jogo._beber(id)
		jogo._desafiar(0)
		var hp_inicial := 40 if id == 0 else 20
		verificar(jogo.hp == hp_inicial and jogo.fase == Duelo.Fase.JOGADOR, "Entrada no duelo após bebida")
		jogo.get_node("Mao").acertou.emit(10, 0.0)
		var bonus: int = [0, 3, 0, 4][id]
		verificar(jogo.vida == 40 - bonus, "Bônus ofensivo incorreto")
		await esperar_resposta()
		verificar(jogo.hp == hp_inicial - (7 if id == 2 else 12), "Dano recebido incorreto")
		verificar(jogo.cargas == (1 if id == 3 else 0), "Duração incorreta")
		var hp_antes := jogo.hp
		jogo.vida = 28
		jogo.get_node("Mao").acertou.emit(50, 1.0)
		verificar(jogo.resultado.visible and not jogo.plateia.brindando, "Nocaute abaixo de 2× não deve arremessar nem iniciar brinde")
		await esperar_resposta()
		verificar(jogo.fase == Duelo.Fase.VITORIA and jogo.hp == hp_antes and jogo.cargas == 0, "Revide após nocaute ou efeito residual")
		jogo._repetir()
	# Quatro vitórias contra o ladrão renderam quatro bolsas.
	verificar(jogo.campanha.moedas == 40 and jogo.campanha.vencidos == 1, "Bolsas em repetição")
	jogo.vida = 25
	jogo.get_node("Mao").acertou.emit(50, 1.0)
	verificar(not jogo.resultado.visible and jogo.plateia.brindando, "Dano de 2× com impacto forte deve iniciar arremesso e brinde antes do resultado")
	await create_timer(0.3).timeout
	verificar(taverna.rival.position.x < -3.0 and jogo.plateia.canecas[0].visible, "Rival deve sair voando e plateia deve levantar canecas")
	await create_timer(1.1).timeout
	verificar(not taverna.rival.visible and jogo.resultado.visible and not jogo.plateia.brindando and jogo.plateia.canecas[0].visible, "Resultado deve aparecer após o arremesso e a plateia deve baixar as canecas")
	await jogo._hub()
	await jogo._loja()
	verificar(not jogo.menu_bar.visible and jogo._objetos_da_visita().size() == 3, "A alquimia oferece três objetos 3D")
	jogo._comprar(1)
	verificar(not jogo.campanha.adquirido[1], "Pré-requisito da resina")
	jogo._comprar(0)
	verificar(jogo.item_consumo != null and jogo.item_consumo.get_parent() == jogo.get_node("Camera") and not jogo.menu_bar.visible, "Compra de bebida deve iniciar consumo em primeira pessoa")
	await create_timer(1.1).timeout
	verificar(jogo.item_consumo == null and not jogo.menu_bar.visible and jogo._objetos_da_visita().size() == 3, "Objetos voltam a aceitar interação após o consumo")
	jogo._comprar(0)
	jogo._comprar(2)
	verificar(jogo.item_consumo != null, "Compra de guloseima deve iniciar consumo")
	await create_timer(0.56).timeout
	verificar(not jogo.item_consumo.get_child(0).visible, "Guloseima deve desaparecer na mordida")
	verificar(jogo.campanha.moedas == 20, "Preço e compra única")
	jogo._comprar(1)
	verificar(not jogo.campanha.adquirido[1], "Compra sem saldo")
	await jogo._hub()
	jogo._quadro()
	jogo._desafiar(1)
	verificar(jogo.vida == 90 and jogo.get_node("Mao").dano_base == 14, "Cavaleiro e óleo")
	jogo.get_node("Mao").acertou.emit(90, 1.0)
	jogo.get_node("Mao").acertou.emit(90, 1.0)
	verificar(jogo.campanha.moedas == 45, "Bolsa melhorada paga uma vez")
	await jogo._hub()
	await jogo._loja()
	jogo._comprar(1)
	await jogo._hub()
	jogo._quadro()
	jogo._desafiar(2)
	verificar(jogo.vida == 160 and jogo.get_node("Mao").dano_base == 20, "Troll e resina")
	jogo.get_node("Mao").acertou.emit(160, 1.0)
	var carregado := Duelo.Campanha.new()
	carregado.arquivo = jogo.campanha.arquivo
	carregado.carregar()
	verificar(carregado.moedas == 60 and carregado.vencidos == 3 and carregado.adquirido == [true,true,true], "Campanha restaurada do disco")
	DirAccess.remove_absolute(carregado.arquivo)
	await create_timer(0.5).timeout
	jogo.queue_free()
	await process_frame
	await process_frame
	print("Teste de campanha, alquimia e duelo: %d falhas" % falhas)
	quit(1 if falhas else 0)
