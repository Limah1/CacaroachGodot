extends Node3D

signal acertou(dano: int, forca: float)

@export var dano_base := 10

const REPOUSO := Vector3(2.0, -0.12, 1.6)
const BOCHECHA := Vector2(-1.8, 0.4)
const RAIOS := Vector2(0.72, 0.8)
const JANELA := 0.080
const VELOCIDADE_MAXIMA := 2.0
const RECUO_MINIMO := 0.04
const RECUO_COMPLETO := 0.15

var alvo := BOCHECHA
var repouso := REPOUSO
var plano := Transform3D.IDENTITY
var contato: Node3D
var raios_contato := RAIOS
const PROFUNDIDADE_VISUAL := 0.95

func configurar_plano(camera: Camera3D, descanso: Vector3, alvo_3d: Node3D, para_direita: bool) -> void:
	var eixos := camera.global_transform.basis.orthonormalized()
	# No plano do gesto, avançar sempre reduz X. Só o jogador vai à direita na tela.
	if para_direita:
		eixos.x = -eixos.x
	plano = Transform3D(eixos, alvo_3d.global_position)
	global_rotation = camera.global_rotation
	contato = alvo_3d
	repouso.z = 0
	var local := _no_plano(camera.unproject_position(descanso), camera)
	repouso = Vector3(local.x, local.y, 0)
	alvo = Vector2.ZERO
	raios_contato = Vector2(0.34, 0.34)
	modelo.scale = Vector3.ONE * 0.56
	if not automatico:
		modelo.scale = Vector3.ONE * 0.27
		_posicionar_modelo(camera)

func _posicionar_modelo(camera: Camera3D) -> void:
	modelo.global_position = camera.project_position(
		camera.unproject_position(global_position), PROFUNDIDADE_VISUAL
	)

func _coordenada() -> Vector2:
	var ponto := plano.affine_inverse() * global_position
	return Vector2(ponto.x, ponto.y)
var automatico := false
var agarrada := false
var golpe_registrado := false
var recuo_maximo := 0.0
var bonus_do_golpe := 0
var deslocamento := Vector2.ZERO
var historico: Array[Vector2] = []
var inicio_us: int
var moveu_neste_quadro := false
var retorno: Tween
var modelo := Node3D.new()
const PALMA := preload("res://game/taverna/arte/duelo_gotico/palma.glb")
const GIRO_REPOUSO := Vector3(0, -14, 22)
const GIRO_PERFIL := Vector3(0, 64, -4)
var giro_alvo := GIRO_PERFIL
const PONTOS_DEDOS := [Vector2(-0.48, 0.46), Vector2(-0.29, 0.73), Vector2(-0.03, 0.82), Vector2(0.24, 0.76), Vector2(0.48, 0.61)]
const RAIOS_DEDOS := [Vector2(0.45, 0.15), Vector2(0.15, 0.54), Vector2(0.16, 0.56), Vector2(0.15, 0.49), Vector2(0.13, 0.37)]

func _ready() -> void:
	add_child(modelo)
	var palma := PALMA.instantiate() as Node3D
	palma.position = Vector3(0.04, -0.205, 0)
	palma.scale = Vector3(1.12, 0.76, 0.88)
	modelo.add_child(palma)
	for malha: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		for superficie in malha.mesh.get_surface_count():
			var original := malha.get_active_material(superficie) as StandardMaterial3D
			if original == null:
				continue
			var material := original.duplicate() as StandardMaterial3D
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			material.roughness = 0.88
			if not automatico:
				material.no_depth_test = true
				material.emission_enabled = true
				material.emission = Color.BLACK
				material.emission_texture = material.albedo_texture
				material.emission_energy_multiplier = 0.24
				malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			malha.set_surface_override_material(superficie, material)
	reiniciar()

func reiniciar() -> void:
	if retorno:
		retorno.kill()
	agarrada = false
	historico.clear()
	global_position = plano * repouso
	modelo.rotation_degrees = GIRO_REPOUSO
	var camera := get_viewport().get_camera_3d()
	if is_instance_valid(contato) and not automatico and camera:
		_posicionar_modelo(camera)

func _sobre_palma(local: Vector3) -> bool:
	var ponto := Vector2(local.x, local.y)
	if ((ponto - Vector2(0, 0.03)) / Vector2(0.69, 0.685)).length_squared() <= 1.0:
		return true
	for i in PONTOS_DEDOS.size():
		if ((ponto - PONTOS_DEDOS[i]) / RAIOS_DEDOS[i]).length_squared() <= 1.0:
			return true
	return false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and agarrada and not automatico:
		reiniciar()


func _no_plano(ponto: Vector2, camera: Camera3D) -> Vector2:
	var inverso := plano.affine_inverse()
	var origem := inverso * camera.project_ray_origin(ponto)
	var raio := inverso.basis * camera.project_ray_normal(ponto)
	var local := origem + raio * ((repouso.z - origem.z) / raio.z)
	return Vector2(local.x, local.y)


func _unhandled_input(event: InputEvent) -> void:
	if automatico or not is_visible_in_tree() or agarrada or (retorno and retorno.is_running()):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var camera := get_viewport().get_camera_3d()
		if not camera:
			return
		var cursor := _no_plano(event.position, camera)
		var local := modelo.to_local(camera.project_position(event.position, PROFUNDIDADE_VISUAL))
		if not _sobre_palma(local):
			return
		deslocamento = _coordenada() - cursor
		_iniciar_gesto()
		get_viewport().set_input_as_handled()


func _iniciar_gesto() -> void:
	agarrada = true
	golpe_registrado = false
	recuo_maximo = 0.0
	bonus_do_golpe = 0
	inicio_us = Time.get_ticks_usec()
	moveu_neste_quadro = false
	historico.assign([Vector2(0, _coordenada().x)])
	giro_alvo = GIRO_PERFIL

func golpear_sozinho(no_golpe: Callable) -> void:
	_iniciar_gesto()
	var largura := _largura(get_viewport().get_camera_3d())
	var preparo := Vector2(repouso.x + largura * 0.03, repouso.y + 0.25)
	var duracao := maxf(0.04, (preparo.x - alvo.x) / (largura * VELOCIDADE_MAXIMA * 1.25))
	var gesto := create_tween()
	gesto.tween_method(_amostrar.bind(Vector2(repouso.x, repouso.y), preparo, 0.0, 0.34, largura), 0.0, 1.0, 0.34).set_trans(Tween.TRANS_SINE)
	gesto.tween_callback(no_golpe)
	gesto.tween_method(_amostrar.bind(preparo, alvo, 0.34, duracao, largura), 0.0, 1.0, duracao)


func _amostrar(peso: float, origem: Vector2, destino: Vector2, inicio: float, duracao: float, largura: float) -> void:
	if agarrada:
		_mover(origem.lerp(destino, peso), inicio + peso * duracao, largura)

func _input(event: InputEvent) -> void:
	if automatico or not agarrada:
		return
	if event is InputEventMouseMotion:
		_arrastar(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		voltar()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if is_visible_in_tree() and is_instance_valid(contato) and not automatico and camera:
		_posicionar_modelo(camera)
	if not agarrada:
		return
	modelo.rotation_degrees = modelo.rotation_degrees.lerp(giro_alvo, 1.0 - exp(-24.0 * delta))
	# Enquanto o cursor descansa, manter a janela ancorada na palma parada.
	if not automatico and not moveu_neste_quadro:
		var agora := (Time.get_ticks_usec() - inicio_us) / 1000000.0
		historico.append(Vector2(agora, _coordenada().x))
		while historico.size() > 2 and historico[1].x <= agora - JANELA:
			historico.pop_front()
		giro_alvo = giro_alvo.lerp(GIRO_PERFIL, 1.0 - exp(-8.0 * delta))
	moveu_neste_quadro = false


func _arrastar(cursor: Vector2) -> void:
	moveu_neste_quadro = true
	var camera := get_viewport().get_camera_3d()
	if not camera:
		reiniciar()
		return
	_mover(_no_plano(cursor, camera) + deslocamento, (Time.get_ticks_usec() - inicio_us) / 1000000.0, _largura(camera))

func _largura(camera: Camera3D) -> float:
	var largura_px := get_viewport().get_visible_rect().size.x
	return absf(_no_plano(Vector2(largura_px, 0), camera).x - _no_plano(Vector2.ZERO, camera).x)

func _mover(ate: Vector2, tempo: float, largura: float) -> void:
	var de := _coordenada()
	var anterior := historico.back() as Vector2
	var fracao := -1.0 if golpe_registrado else _cruzamento(de, ate)
	var destino := de.lerp(ate, fracao) if fracao >= 0 else ate
	var instante := lerpf(anterior.x, tempo, fracao) if fracao >= 0 else tempo
	historico.append(Vector2(instante, destino.x))

	var forca := _forca(instante, destino.x, largura)
	recuo_maximo = maxf(recuo_maximo, (destino.x - repouso.x) / largura)
	global_position = plano * Vector3(destino.x, destino.y, repouso.z)
	var velocidade_x := (ate.x - de.x) / (largura * maxf(0.001, tempo - anterior.x))
	var sentido := clampf(velocidade_x / VELOCIDADE_MAXIMA, -1.0, 1.0)
	giro_alvo = Vector3(-5.0 * absf(sentido), 64.0 - 38.0 * absf(sentido), -34.0 * sentido)
	if fracao >= 0:
		golpe_registrado = true
		var preparo := clampf(inverse_lerp(RECUO_MINIMO, RECUO_COMPLETO, recuo_maximo), 0, 1)
		var dano_direto := roundi(dano_base * (1.0 + forca))
		bonus_do_golpe = roundi(dano_direto * 0.5 * preparo)
		historico.append(Vector2(tempo, ate.x))
		acertou.emit(dano_direto + bonus_do_golpe, forca)


func _cruzamento(de: Vector2, ate: Vector2) -> float:
	if ate.x >= de.x:
		return -1
	var centro := alvo
	if is_instance_valid(contato):
		var local := plano.affine_inverse() * contato.global_position
		centro = Vector2(local.x, local.y)
	var inicio := (de - centro) / raios_contato
	var passo := (ate - de) / raios_contato
	var c := inicio.length_squared() - 1.0
	if c < 0:
		return 0.0
	var a := passo.length_squared()
	var b := inicio.dot(passo)
	var discriminante := b * b - a * c
	if discriminante < 0:
		return -1
	var t := (-b - sqrt(discriminante)) / a
	return t if t >= 0 and t <= 1 else -1.0


func _forca(tempo: float, x: float, largura: float) -> float:
	var corte := tempo - JANELA
	while historico.size() > 2 and historico[1].x <= corte:
		historico.pop_front()
	var primeiro := historico[0]
	var segundo := historico[1]
	var peso := clampf((corte - primeiro.x) / maxf(0.000001, segundo.x - primeiro.x), 0, 1)
	var inicio_x := lerpf(primeiro.y, segundo.y, peso)
	return clampf((inicio_x - x) / (largura * JANELA * VELOCIDADE_MAXIMA), 0, 1)


func finalizar_golpe() -> void:
	agarrada = false
	if retorno:
		retorno.kill()
	retorno = create_tween()
	var fim_do_arco := plano * Vector3(alvo.x - 0.22, alvo.y - 0.18, repouso.z)
	retorno.tween_property(self, "global_position", fim_do_arco, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	retorno.tween_property(self, "global_position", plano * repouso, 0.17).set_trans(Tween.TRANS_SINE)
	retorno.parallel().tween_property(modelo, "rotation_degrees", GIRO_REPOUSO, 0.17)

func voltar() -> void:
	agarrada = false
	if retorno:
		retorno.kill()
	retorno = create_tween()
	retorno.tween_property(self, "global_position", plano * repouso, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	retorno.parallel().tween_property(modelo, "rotation_degrees", GIRO_REPOUSO, 0.25)
