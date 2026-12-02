extends CharacterBody3D

signal carga_alterada(mao: int, segundos: float)
signal acertou

const Visual := preload("res://game/mansao/combate/visual_arsenal.gd")
const Sons := preload("res://game/mansao/combate/sons_armas.gd")
const Ajustes := preload("res://game/mansao/combate/ajustes_armas.gd")
const MUNDO := 1

@export var ajustes: Ajustes
@export var velocidade := 4.15
@export var sensibilidade := 0.0022

@onready var olhar: Node3D = $Olhar
@onready var camera: Camera3D = $Olhar/Camera3D

class Mao:
	var suporte: Node3D
	var dedos: Node3D
	var chinelo: Node3D
	var spray: Node3D
	var projetil: Node3D
	var bocal: CPUParticles3D
	var efeito: AudioStreamPlayer
	var chiado: AudioStreamPlayer
	var lado := 1.0
	var arma := ""
	var carga := 0.0
	var intervalo := 0.0
	var golpe := 0.0
	var encaixe := 0.0
	var voando := false
	var retornando := false
	var destino := Vector3.ZERO
	var acertos_retorno := {}

var maos: Array[Mao] = []
var habilidades: Array = []
var equipado: Array = ["", "chinelo"]
var reservas: Array = [0.0, 0.0]
var controle_ativo := true
var fase_passo := 0.0
var inclinacao := 0.0
var intervalo_feedback := 0.0
var gravidade := float(ProjectSettings.get_setting("physics/3d/default_gravity"))

func _ready() -> void:
	for indice in 2:
		var mao := Mao.new()
		mao.suporte = Node3D.new()
		camera.add_child(mao.suporte)
		mao.chinelo = Visual.chinelo(mao.suporte)
		mao.spray = Visual.spray(mao.suporte)
		mao.projetil = Visual.chinelo(self)
		mao.projetil.top_level = true
		mao.projetil.visible = false
		mao.bocal = Visual.nevoa(mao.spray)
		mao.bocal.position = Vector3(0, 0.134, -0.025)
		mao.efeito = AudioStreamPlayer.new()
		mao.efeito.max_polyphony = 3
		mao.efeito.volume_db = -4.0
		add_child(mao.efeito)
		mao.chiado = AudioStreamPlayer.new()
		mao.chiado.stream = Sons.obter("spray")
		mao.chiado.volume_db = -8.0
		add_child(mao.chiado)
		maos.append(mao)
	configurar(equipado, habilidades, reservas)
	_atualizar_pose(0.0)

func configurar(equipamento: Array, melhorias: Array, cargas: Array) -> void:
	equipado = equipamento.duplicate()
	habilidades = melhorias.duplicate()
	reservas = cargas.duplicate()
	for i in maos.size():
		var mao := maos[i]
		var nova := str(equipado[i]) if i < equipado.size() else ""
		var lado := -1.0 if i == 0 else 1.0
		if mao.dedos == null or lado != mao.lado:
			if mao.dedos != null:
				mao.dedos.visible = false
				mao.dedos.queue_free()
			mao.dedos = Visual.mao(mao.suporte, lado)
		mao.lado = lado
		if mao.arma != nova:
			_encerrar_jato(mao)
			mao.voando = false
			mao.projetil.visible = false
			mao.golpe = 0.0
			mao.intervalo = 0.0
		mao.arma = nova
		mao.carga = maxf(float(reservas[i]), 0.0) if i < reservas.size() else 0.0
		mao.suporte.visible = not nova.is_empty()
		mao.spray.visible = nova == "spray"
		mao.chinelo.visible = nova == "chinelo" and not mao.voando
		mao.bocal.spread = _abertura_spray() * 0.5
		mao.bocal.initial_velocity_min = ajustes.alcance_jato / mao.bocal.lifetime * 0.84
		mao.bocal.initial_velocity_max = ajustes.alcance_jato / mao.bocal.lifetime

func definir_controle(ativo: bool) -> void:
	controle_ativo = ativo
	if not ativo:
		velocity.x = 0.0
		velocity.z = 0.0
		for mao in maos:
			_encerrar_jato(mao)

func mirar_inicio(alvo_global: Vector3) -> void:
	var deslocamento := alvo_global - camera.global_position
	if deslocamento.length_squared() < 0.0001:
		return
	var direcao := deslocamento.normalized()
	rotation.y = atan2(-direcao.x, -direcao.z)
	inclinacao = clampf(asin(clampf(direcao.y, -1.0, 1.0)), -1.53, 1.53)
	olhar.rotation.x = inclinacao

func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion and controle_ativo and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var movimento := evento as InputEventMouseMotion
		rotate_y(-movimento.screen_relative.x * sensibilidade)
		inclinacao = clampf(inclinacao - movimento.screen_relative.y * sensibilidade, -1.53, 1.53)
		olhar.rotation.x = inclinacao

func _physics_process(delta: float) -> void:
	var eixo := Vector2.ZERO
	if controle_ativo:
		eixo = Input.get_vector("mansao_esquerda", "mansao_direita", "mansao_frente", "mansao_tras")
	var direcao := basis * Vector3(eixo.x, 0.0, eixo.y)
	velocity.x = direcao.x * velocidade
	velocity.z = direcao.z * velocidade
	velocity.y = 0.0 if is_on_floor() else velocity.y - gravidade * delta
	move_and_slide()
	intervalo_feedback = maxf(0.0, intervalo_feedback - delta)
	for mao in maos:
		mao.intervalo = maxf(0.0, mao.intervalo - delta)
		mao.golpe = maxf(0.0, mao.golpe - delta)
		mao.encaixe = maxf(0.0, mao.encaixe - delta)
	_atualizar_pose(delta)
	for i in maos.size():
		var mao := maos[i]
		if mao.voando:
			_mover_projetil(mao, delta)
		if not controle_ativo or mao.arma.is_empty():
			continue
		var duplo := _duas_armas()
		var botao := "mansao_primario" if not duplo or i == 0 else "mansao_secundario"
		if mao.arma == "spray":
			if Input.is_action_pressed(botao) and mao.carga > 0.0:
				_pulverizar(i, delta)
			else:
				_encerrar_jato(mao)
		elif not mao.voando and mao.intervalo <= 0.0:
			if Input.is_action_just_pressed(botao):
				if duplo:
					_arremessar(mao)
				else:
					_golpear(mao)
			elif not duplo and Input.is_action_just_pressed("mansao_secundario"):
				_arremessar(mao)

func _duas_armas() -> bool:
	return equipado.size() >= 2 and str(equipado[0]) != "" and str(equipado[1]) != ""

func _abertura_spray() -> float:
	return ajustes.abertura_leque if "bico_leque" in habilidades else ajustes.abertura_jato

func _atualizar_pose(delta: float) -> void:
	var movimento := minf(1.0, Vector2(velocity.x, velocity.z).length() / velocidade)
	fase_passo = fmod(fase_passo + delta * movimento * 9.0, TAU)
	for mao in maos:
		var anim := 1.0 - mao.golpe / maxf(ajustes.intervalo_golpe, 0.01)
		var golpe := sin(PI * pow(clampf(anim, 0.0, 1.0), 0.68))
		var encaixe := sin(PI * clampf(mao.encaixe / 0.17, 0.0, 1.0))
		var tremor := sin(fase_passo + float(Time.get_ticks_msec() % 2000) * 0.050) * 0.0018 if mao.bocal.emitting else 0.0
		mao.suporte.position = Vector3(
			mao.lado * (0.238 - golpe * 0.15) + cos(fase_passo) * movimento * 0.005,
			-0.212 + sin(fase_passo * 2.0) * movimento * 0.004 + golpe * 0.09 - encaixe * 0.020 + tremor,
			-0.389 - golpe * 0.17 + encaixe * 0.034)
		if mao.arma == "spray":
			mao.suporte.rotation = Vector3(-0.12, mao.lado * 0.12, mao.lado * -0.11)
		else:
			mao.suporte.rotation = Vector3(0.50 - golpe * 1.26, mao.lado * (0.16 + golpe * 0.48), mao.lado * (0.25 - golpe * 0.70))

func _som(mao: Mao, tipo: String) -> void:
	mao.efeito.stream = Sons.obter(tipo)
	mao.efeito.pitch_scale = randf_range(0.96, 1.04)
	mao.efeito.play()

func _raio_mundo(origem: Vector3, fim: Vector3) -> Dictionary:
	if origem.distance_squared_to(fim) < 0.0000001:
		return {}
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origem, fim, MUNDO))

func _afetar(alvo: Node3D, dano: float) -> void:
	alvo.call("atingir", dano)
	if intervalo_feedback <= 0.0:
		acertou.emit()
		intervalo_feedback = 0.12

func _alvos_cone(alcance: float, abertura: float) -> Array[Node3D]:
	var origem := camera.global_position
	var frente := -camera.global_basis.z
	var limite := cos(deg_to_rad(abertura * 0.5))
	var alvos: Array[Node3D] = []
	for no in get_tree().get_nodes_in_group("baratas"):
		var alvo := no as Node3D
		if not is_instance_valid(alvo) or alvo.is_queued_for_deletion() or not alvo.is_visible_in_tree():
			continue
		var deslocamento := alvo.global_position - origem
		if deslocamento.length_squared() > alcance * alcance:
			continue
		if frente.dot(deslocamento.normalized()) < limite:
			continue
		if _raio_mundo(origem, alvo.global_position).is_empty():
			alvos.append(alvo)
	return alvos

func _golpear(mao: Mao) -> void:
	mao.golpe = ajustes.intervalo_golpe
	mao.intervalo = mao.golpe
	var arco := ajustes.arco_sola_larga if "sola_larga" in habilidades else ajustes.arco_golpe
	var alvos := _alvos_cone(ajustes.alcance_golpe, arco)
	for alvo in alvos:
		_afetar(alvo, 1.0)
	if not alvos.is_empty():
		_som(mao, "impacto")
	else:
		var origem := camera.global_position
		var contato := _raio_mundo(origem, origem - camera.global_basis.z * ajustes.alcance_golpe)
		_som(mao, "golpe" if contato.is_empty() else "baque")

func _pulverizar(i: int, delta: float) -> void:
	var mao := maos[i]
	var consumo := minf(mao.carga, delta)
	mao.carga = maxf(0.0, mao.carga - consumo)
	reservas[i] = mao.carga
	carga_alterada.emit(i, mao.carga)
	mao.bocal.emitting = true
	if not mao.chiado.playing:
		mao.chiado.play()
	var origem := camera.global_position
	var mira := origem - camera.global_basis.z * ajustes.alcance_jato
	mao.bocal.look_at(mira, camera.global_basis.y)
	for alvo in _alvos_cone(ajustes.alcance_jato, _abertura_spray()):
		_afetar(alvo, consumo / maxf(0.01, ajustes.tempo_para_abate))
	if mao.carga <= 0.0:
		_encerrar_jato(mao)

func _encerrar_jato(mao: Mao) -> void:
	mao.bocal.emitting = false
	if mao.chiado.playing:
		mao.chiado.stop()

func _arremessar(mao: Mao) -> void:
	var alcance := ajustes.alcance_pulso if "pulso_certeiro" in habilidades else ajustes.alcance_voo
	var origem := camera.global_position
	var mira := origem - camera.global_basis.z * alcance
	var parede := _raio_mundo(origem, mira)
	# O centro da mira determina a trajetória; o modelo sai da mão.
	# Usamos uma reta pelo olho para escolher a barata mirável mais próxima.
	if not parede.is_empty():
		var contato: Vector3 = parede["position"]
		mira = contato
	var alvo := _primeiro_no_trecho(origem, mira, {})
	if alvo != null:
		mira = alvo.global_position
	mao.destino = mira
	mao.voando = true
	mao.retornando = false
	mao.acertos_retorno.clear()
	mao.chinelo.visible = false
	mao.projetil.global_transform = mao.chinelo.global_transform
	# Em frente a uma parede muito próxima a mão pode estar além da colisão.
	var ate_mao := _raio_mundo(origem, mao.projetil.global_position)
	if not ate_mao.is_empty():
		mao.projetil.global_position = origem
	mao.projetil.visible = true
	_som(mao, "voo")

func _primeiro_no_trecho(inicio: Vector3, fim: Vector3, ignorar: Dictionary) -> Node3D:
	var trecho := fim - inicio
	var comprimento2 := trecho.length_squared()
	if comprimento2 < 0.0000001:
		return null
	var primeiro: Node3D
	var melhor := 2.0
	for no in get_tree().get_nodes_in_group("baratas"):
		var alvo := no as Node3D
		if not is_instance_valid(alvo) or alvo.is_queued_for_deletion() or not alvo.is_visible_in_tree() or ignorar.has(alvo.get_instance_id()):
			continue
		var t := clampf((alvo.global_position - inicio).dot(trecho) / comprimento2, 0.0, 1.0)
		var proximo := inicio + trecho * t
		if t >= melhor or proximo.distance_squared_to(alvo.global_position) > ajustes.raio_chinelo * ajustes.raio_chinelo:
			continue
		if _raio_mundo(inicio, alvo.global_position).is_empty():
			melhor = t
			primeiro = alvo
	return primeiro

func _mover_projetil(mao: Mao, delta: float) -> void:
	var inicio := mao.projetil.global_position
	var alvo_final := mao.suporte.global_position if mao.retornando else mao.destino
	var rapidez := ajustes.velocidade_ida
	if mao.retornando:
		rapidez = ajustes.velocidade_volta
		if "pulso_certeiro" in habilidades:
			rapidez /= maxf(0.01, ajustes.fator_tempo_pulso)
	var proximo := inicio.move_toward(alvo_final, rapidez * delta)
	var parede := _raio_mundo(inicio, proximo)
	if not mao.retornando and not parede.is_empty():
		proximo = parede["position"]
	if not mao.retornando or ("ida_e_volta" in habilidades and parede.is_empty()):
		var alvo := _primeiro_no_trecho(inicio, proximo, mao.acertos_retorno)
		if alvo != null:
			mao.acertos_retorno[alvo.get_instance_id()] = true
			var ponto := alvo.global_position
			_afetar(alvo, 1.0)
			_som(mao, "impacto")
			if not mao.retornando:
				mao.projetil.global_position = ponto
				mao.retornando = true
				return
	mao.projetil.global_position = proximo
	mao.projetil.rotate_object_local(Vector3.UP, delta * 24.0)
	if not mao.retornando and (not parede.is_empty() or proximo.is_equal_approx(alvo_final)):
		mao.retornando = true
	elif mao.retornando and proximo.is_equal_approx(alvo_final):
		mao.voando = false
		mao.projetil.visible = false
		mao.chinelo.visible = true
		mao.encaixe = 0.17
		_som(mao, "encaixe")
