extends Node3D

const Modelo = preload("res://game/taverna/modelo_3d.gd")
@onready var lugar_rival: Marker3D = $"../PosicoesDuelo/Desafiante"
var ponto_bochecha: Marker3D

var rival: Modelo
var reacao: Tween
var tempo := 0.5
var nocaute := false
var revide := false
var pose_ataque: Tween
var mao_ataque: Node3D
var manga: MeshInstance3D
var antebraco: MeshInstance3D
var lado_ataque := 1.0
var pose_golpe := 0.0
var voo_adereco: Tween
var suporte_adereco: Node3D

@onready var mao: Node3D = $"../Mao"
@onready var camera: Camera3D = $"../Camera"

func _ready() -> void:
	configurar_rival(0)
	manga = Modelo.peca(self, Modelo.BLOCO, Vector3.ZERO, Vector3.ONE, Color("#733935"))
	antebraco = Modelo.peca(self, Modelo.BLOCO, Vector3.ZERO, Vector3.ONE, Color("#bb805c"))
	recolher_braco()

func mostrar_rival(ativo: bool) -> void:
	rival.visible = ativo

func configurar_rival(id: int) -> void:
	if reacao:
		reacao.kill()
	if is_instance_valid(rival):
		_repor_adereco()
		rival.hide()
		rival.queue_free()
	rival = Modelo.new()
	rival.montar(id)
	rival.position = lugar_rival.position
	rival.scale = Vector3.ONE * 0.68
	add_child(rival)
	suporte_adereco = rival.adereco.get_parent() as Node3D if rival.adereco else null
	_virar_rival()
	ponto_bochecha = Marker3D.new()
	ponto_bochecha.name = "ContatoBochecha"
	ponto_bochecha.position = rival.bochecha.position + Vector3(0, 0, 0.12)
	rival.cabeca.add_child(ponto_bochecha)

func reiniciar() -> void:
	if reacao:
		reacao.kill()
	nocaute = false
	revide = false
	rival.position = lugar_rival.position
	_virar_rival()
	rival.cabeca.rotation = Vector3.ZERO
	rival.cabeca.scale = Vector3.ONE
	rival.bochecha.scale.z = 0.25
	_repor_adereco()
	rival.expressao(Vector2.ZERO, 0, 0, 1)
	rival.repousar_bandido()

func _virar_rival() -> void:
	var direcao := camera.global_position - rival.global_position
	rival.rotation = Vector3(0, atan2(direcao.x, direcao.z), 0)

func _repor_adereco() -> void:
	if voo_adereco:
		voo_adereco.kill()
	var adereco := rival.adereco
	if adereco == null:
		return
	if adereco.get_parent() != suporte_adereco:
		adereco.reparent(suporte_adereco, false)
	adereco.transform = Transform3D.IDENTITY
	adereco.show()

func reagir(forca: float, final: bool, tipo: int, arremesso: bool) -> bool:
	nocaute = final
	revide = false
	var adereco := rival.adereco
	var desprendeu := false
	if adereco != null and adereco.get_parent() == suporte_adereco:
		desprendeu = forca >= (0.78 if tipo == 0 else 0.66)
		if desprendeu:
			adereco.reparent(self, true)
			var origem := adereco.position
			var alcance := 0.72 + forca * 0.78
			voo_adereco = create_tween().set_parallel(true)
			voo_adereco.tween_property(adereco, "position:x", origem.x + alcance, 0.75)
			voo_adereco.tween_property(adereco, "position:z", origem.z - 0.65, 0.75)
			voo_adereco.tween_property(adereco, "position:y", origem.y + 0.58 + forca * 0.56, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			voo_adereco.tween_property(adereco, "position:y", -3.0, 0.49).set_delay(0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			voo_adereco.tween_property(adereco, "rotation", Vector3(-1.2, 1.8, 3.6 * forca), 0.75)
			voo_adereco.chain().tween_callback(adereco.hide)
	var inclinacao := 0.09 + forca * (0.42 if tipo == 1 else 0.25)
	rival.cabeca.rotation = Vector3(0.08, -0.16 - forca * 0.48, inclinacao)
	rival.cabeca.scale.x = 0.98 - forca * 0.16
	if rival.bochecha:
		rival.bochecha.scale.z = 0.19 - forca * 0.09
	rival.rotation.z = 0.05 + forca * 0.14
	var olhos_abertos := 0.85 if tipo == 1 and desprendeu else maxf(0.15, 0.64 - forca)
	rival.expressao(Vector2(0.3, 0.24) if desprendeu else Vector2.ZERO, -0.6 if desprendeu else 0.8, 0.48 + forca * 0.52, olhos_abertos)
	rival.animar_impacto_bandido(final)
	reacao = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var pausa := forca * 0.045
	if not arremesso:
		reacao.tween_property(rival, "rotation:z", 0.42 if final else 0.0, 0.33).set_delay(pausa)
	reacao.tween_property(rival.cabeca, "rotation", Vector3(0.25, -0.24, 0.25) if final else Vector3.ZERO, 0.33).set_delay(pausa)
	reacao.tween_property(rival.cabeca, "scale:x", 1.0, 0.24).set_delay(pausa)
	if rival.bochecha:
		reacao.tween_property(rival.bochecha, "scale:z", 0.25, 0.22).set_delay(pausa)
	if adereco != null and adereco.get_parent() == suporte_adereco:
		adereco.rotation.z = 0.10 + forca * 0.24
		reacao.tween_property(adereco, "rotation:z", 0.0, 0.30).set_delay(pausa)
	if arremesso:
		var alcance := lerpf(4.3, 6.2, forca)
		reacao.tween_property(rival, "position:x", lugar_rival.position.x + alcance, 0.72).set_delay(pausa).set_trans(Tween.TRANS_LINEAR)
		reacao.tween_property(rival, "position:z", lugar_rival.position.z - 2.5, 0.72).set_delay(pausa)
		reacao.tween_property(rival, "position:y", 1.6 + forca * 0.65, 0.29).set_delay(pausa)
		reacao.tween_property(rival, "rotation:z", 2.0 + forca, 0.72).set_delay(pausa)
		reacao.tween_property(rival, "position:y", -3.25, 0.43).set_delay(0.29 + pausa).set_ease(Tween.EASE_IN)
		reacao.chain().tween_callback(rival.hide)
	elif final:
		reacao.tween_property(rival, "position:y", lugar_rival.position.y - 0.85, 0.38).set_delay(pausa)
		reacao.chain().tween_callback(rival.expressao.bind(Vector2.ZERO, 0.0, 0.38, 0.06))
	return desprendeu

func preparar_golpe(mao_do_rival: Node3D, lado: float, tipo: int) -> void:
	mao_ataque = mao_do_rival
	lado_ataque = lado
	(manga.material_override as StandardMaterial3D).albedo_color = Modelo.ROUPAS[tipo]
	(antebraco.material_override as StandardMaterial3D).albedo_color = Modelo.PELES[tipo]
	revide = true
	pose_golpe = 0.0
	_atualizar_braco()
	manga.show()
	antebraco.show()
	pose_ataque = create_tween().set_trans(Tween.TRANS_SINE)
	pose_ataque.tween_property(self, "pose_golpe", -1.0, 0.34)

func animar_golpe() -> void:
	if pose_ataque:
		pose_ataque.kill()
	pose_ataque = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pose_ataque.tween_property(self, "pose_golpe", 1.0, 0.12)

func recolher_braco() -> void:
	revide = false
	if pose_ataque:
		pose_ataque.kill()
	manga.hide()
	antebraco.hide()

func _segmento(peca: MeshInstance3D, a: Vector3, b: Vector3, largura: float) -> void:
	peca.global_position = (a + b) * 0.5
	var eixo := b - a
	if eixo.length_squared() > 0.0001:
		peca.look_at(b, Vector3.UP if absf(eixo.normalized().y) < 0.98 else Vector3.RIGHT)
		peca.scale = Vector3(largura, largura, eixo.length() + largura * 0.25)

func _atualizar_braco() -> void:
	var ombro := rival.to_global(Vector3(lado_ataque * 0.74, -0.7, 0.08))
	var punho := mao_ataque.global_position
	var dobra := 0.12 + maxf(0.0, -pose_golpe) * 0.28
	var cotovelo := ombro.lerp(punho, 0.47) + camera.global_basis.x * lado_ataque * dobra - Vector3.UP * dobra
	_segmento(manga, ombro, cotovelo, 0.24)
	_segmento(antebraco, cotovelo, punho, 0.18)

func _process(delta: float) -> void:
	tempo += delta
	var piscar := 0.10 if fmod(tempo, 3.7) < 0.09 else 1.0
	if not rival.visible or nocaute or (reacao and reacao.is_running()):
		return
	var arrastando: bool = mao.visible and mao.agarrada
	var distancia := rival.global_basis.inverse() * (mao.global_position - rival.global_position)
	var foco := mao.global_position if arrastando else camera.global_position
	var direcao := rival.cabeca.to_local(foco)
	var olhar := Vector2(clampf(direcao.x / 3.0, -1, 1), clampf(direcao.y, -1, 1))
	var perigo := clampf(1.0 - absf(distancia.x) / 5.0, 0, 1) if arrastando else 0.0
	var pose := pose_golpe * lado_ataque * 0.29 if revide else -0.04 - perigo * 0.08
	rival.rotation.z = lerpf(rival.rotation.z, pose, 1.0 - exp(-24.0 * delta))
	rival.position.y = lugar_rival.position.y + sin(tempo * 1.6) * 0.02
	rival.expressao(olhar, 0.26 + perigo * 0.5, 0.65 if revide else 0.06, piscar)
	if revide:
		_atualizar_braco()

