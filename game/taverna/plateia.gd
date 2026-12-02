extends Node3D

const Modelo = preload("res://game/taverna/modelo_3d.gd")
const TIPOS := [5, 2, 6, 7, 5, 7, 6, 2, 7]
const ESCALAS := [0.59, 0.73, 0.53, 0.63, 0.57, 0.58, 0.57, 0.72, 0.62]
const PRIMEIRA_PALMA := 0.44
const INTERVALO_PALMAS := 0.23
const ATRASO_PALMAS := 0.035

class Braco:
	var ombro: Vector3
	var manga: MeshInstance3D
	var antebraco: MeshInstance3D
	var mao: MeshInstance3D

	func posar(cotovelo: Vector3, palma: Vector3, giro: Vector3) -> void:
		mao.position = palma
		mao.rotation = giro
		_segmento(manga, ombro, cotovelo, 0.32)
		_segmento(antebraco, cotovelo, palma, 0.22)

	func _segmento(peca: MeshInstance3D, inicio: Vector3, fim: Vector3, largura: float) -> void:
		var eixo := fim - inicio
		var alcance := eixo.length()
		if alcance < 0.001:
			return
		var acima := Vector3.RIGHT if absf(eixo.y / alcance) > 0.98 else Vector3.UP
		var orientacao := Basis.looking_at(eixo, acima)
		peca.transform = Transform3D(
			orientacao.scaled_local(Vector3(largura, largura, alcance + largura * 0.35)),
			(inicio + fim) * 0.5
		)

var lugares: Array[Marker3D] = []
@onready var camera: Camera3D = $"../Camera"
enum Reacao { LEVE, FORTE, ADERECO, BRINDE, INCENTIVO }

var pessoas: Array[Modelo] = []
var bracos_direitos: Array[Braco] = []
var bracos_esquerdos: Array[Braco] = []
var canecas: Array[Node3D] = []
var brindando := false
var tempo := 0.0
var desde_impacto := 2.0
var desde_critico := 2.0
var desde_espanto := 2.0
var lado_critico := 1.0
var som_palmas := AudioStreamPlayer.new()
var intensidade := 0.0
var direcao := 1.0
var reacao := Reacao.LEVE
var rodada := 0
var passagem: Tween
var duracao_incentivo := 0.0
var gritos := AudioStreamPlayer.new()

func _ready() -> void:
	for i in TIPOS.size():
		var tipo: int = TIPOS[i]
		var pessoa := Modelo.new()
		pessoa.montar(tipo, true)
		var lugar := get_child(i) as Marker3D
		lugares.append(lugar)
		pessoa.position = lugar.position
		pessoa.scale = Vector3.ONE * ESCALAS[i]
		var piso := (0.026 - pessoa.position.y) / pessoa.scale.y
		var altura_perna := -1.94 - piso
		for lado in [-1, 1]:
			Modelo.peca(pessoa, Modelo.BLOCO, Vector3(lado * 0.33, piso + altura_perna * 0.5, 0), Vector3(0.46, altura_perna, 0.52), Modelo.ROUPAS[tipo].darkened(0.26))
			Modelo.peca(pessoa, Modelo.BLOCO, Vector3(lado * 0.33, piso + 0.12, 0.12), Vector3(0.51, 0.24, 0.73), Color("#332722"))
		add_child(pessoa)
		var para_camera := camera.global_position - pessoa.global_position
		pessoa.rotation.y = atan2(para_camera.x, para_camera.z)
		pessoas.append(pessoa)
		bracos_direitos.append(_montar_braco(pessoa, tipo, 1.0))
		bracos_esquerdos.append(_montar_braco(pessoa, tipo, -1.0))
		canecas.append(Modelo.caneca(pessoa, Color("#633a25")))
	som_palmas.stream = _criar_som_palmas()
	som_palmas.volume_db = -15.0
	add_child(som_palmas)
	# yay.mp3, zut50 (CC0): https://freesound.org/people/zut50/sounds/162395/
	gritos.stream = preload("res://game/taverna/arte/torcida.mp3")
	gritos.volume_db = -2.0
	add_child(gritos)
	hide()

func _montar_braco(pessoa: Modelo, tipo: int, lado: float) -> Braco:
	var braco := Braco.new()
	var largura_ombro := 0.91 if tipo in [2, 7] else 0.75
	braco.ombro = Vector3(lado * largura_ombro, -0.88, 0.18)
	var roupa: Color = Modelo.ROUPAS[tipo]
	var pele: Color = Modelo.PELES[tipo]
	braco.manga = Modelo.peca(pessoa, Modelo.BLOCO, Vector3.ZERO, Vector3.ONE, roupa)
	braco.antebraco = Modelo.peca(pessoa, Modelo.BLOCO, Vector3.ZERO, Vector3.ONE, pele.darkened(0.05))
	braco.mao = Modelo.peca(pessoa, Modelo.BLOCO, Vector3.ZERO, Vector3(0.26, 0.31, 0.22), pele)
	return braco

func entrar() -> void:
	if passagem:
		passagem.kill()
	for i in pessoas.size():
		pessoas[i].position = lugares[i].position
		var para_camera := camera.global_position - pessoas[i].global_position
		pessoas[i].rotation.y = atan2(para_camera.x, para_camera.z)
	desde_impacto = 2.0
	desde_critico = 2.0
	desde_espanto = 2.0
	brindando = false
	som_palmas.stop()
	reacao = Reacao.LEVE
	gritos.stop()
	_atualizar_poses()
	show()

func abrir_passagem(origem: Vector3, destino: Vector3) -> void:
	if not visible:
		return
	if passagem:
		passagem.kill()
	var inicio := Vector2(origem.x, origem.z)
	var fim := Vector2(destino.x, destino.z)
	var transversal := (fim - inicio).orthogonal().normalized()
	passagem = null
	for pessoa in pessoas:
		var pos := Vector2(pessoa.position.x, pessoa.position.z)
		var perto := Geometry2D.get_closest_point_to_segment(pos, inicio, fim)
		var desvio := pos - perto
		var distancia := desvio.length()
		if distancia >= 1.05:
			continue
		var lado := desvio / distancia if distancia > 0.01 else transversal
		var livre := perto + lado * 1.05
		livre = livre.clamp(Vector2(-4.8, -3.7), Vector2(4.8, 3.7))
		if passagem == null:
			passagem = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
		passagem.tween_property(pessoa, "position:x", livre.x, 0.34)
		passagem.tween_property(pessoa, "position:z", livre.y, 0.34)
		var para_jogador := origem - Vector3(livre.x, pessoa.position.y, livre.y)
		var giro := atan2(para_jogador.x, para_jogador.z)
		passagem.tween_property(pessoa, "rotation:y", pessoa.rotation.y + angle_difference(pessoa.rotation.y, giro), 0.34)

func reagir(forca: float, final: bool, jogador_bateu: bool,
		brinde := false, desprendeu := false, critico := false) -> void:
	brindando = brinde
	desde_impacto = 0.0
	rodada += 1
	intensidade = lerpf(0.12, 1.0, clampf(forca, 0.0, 1.0))
	direcao = 1.0 if jogador_bateu else -1.0
	if critico:
		lado_critico = direcao
		desde_espanto = 0.0
		desde_critico = minf(desde_critico, PRIMEIRA_PALMA) if desde_critico < 1.13 else 0.0
		som_palmas.play(desde_critico)
	reacao = Reacao.LEVE
	if brinde:
		reacao = Reacao.BRINDE
	elif desprendeu:
		reacao = Reacao.ADERECO
	elif forca >= 0.48 or final:
		reacao = Reacao.FORTE

func incentivar(duracao: float) -> void:
	if not visible:
		return
	reacao = Reacao.INCENTIVO
	desde_impacto = 0.0
	duracao_incentivo = duracao
	intensidade = 1.0
	rodada += 1
	gritos.pitch_scale = gritos.stream.get_length() / duracao
	gritos.play()

func _process(delta: float) -> void:
	if not visible:
		return
	tempo += delta
	desde_impacto += delta
	desde_critico += delta
	desde_espanto += delta
	if desde_impacto >= 1.35:
		brindando = false
	if reacao == Reacao.INCENTIVO and desde_impacto >= duracao_incentivo:
		reacao = Reacao.LEVE
	_atualizar_poses(delta)

func _atualizar_poses(delta := 0.0) -> void:
	var incentivando := reacao == Reacao.INCENTIVO
	var duracao := 1.17 if reacao == Reacao.BRINDE else 0.58
	var passagem_livre := passagem == null or not passagem.is_running()
	for i in pessoas.size():
		var pessoa := pessoas[i]
		var origem := lugares[i].position
		var atraso_gesto := i * 0.047
		var duracao_gesto := maxf(0.01, duracao_incentivo - atraso_gesto) if incentivando else duracao
		var fase := clampf((desde_impacto - atraso_gesto) / duracao_gesto, 0.0, 1.0)
		var pulso := sin(PI * fase) * intensidade
		var variante := (rodada + i) % 2
		var atraso := (i % 4) * ATRASO_PALMAS
		var tempo_palmas := desde_critico - atraso
		var tempo_espanto := desde_espanto - atraso
		var espanto := smoothstep(0.0, 0.10, tempo_espanto) * (1.0 - smoothstep(0.34, 0.88, tempo_espanto))
		var guardar := smoothstep(0.015, 0.29, tempo_palmas) * (1.0 - smoothstep(1.12, 1.40, tempo_palmas))
		var aplaudir := smoothstep(0.25, 0.41, tempo_palmas) * (1.0 - smoothstep(0.98, 1.16, tempo_palmas))
		var gole := smoothstep(0.65, 0.97, sin(tempo * 0.92 + i * 1.8))
		gole *= (1.0 - pulso) * (1.0 - guardar) * (1.0 - espanto)
		var giro := 0.018 * sin(tempo * 1.5 + i) - lado_critico * 0.26 * espanto
		if incentivando and passagem_livre:
			var para_jogador := camera.global_position - pessoa.global_position
			var alvo := atan2(para_jogador.x, para_jogador.z)
			pessoa.rotation.y = lerp_angle(pessoa.rotation.y, alvo, 1.0 - exp(-8.0 * delta))
		var foco := pessoa.cabeca.to_local(camera.global_position)
		var olhar := Vector2(-lado_critico * 0.42 * espanto, clampf(foco.y / maxf(0.5, foco.length()), -1.0, 1.0))
		var abertura := 0.10
		var levantar := 0.0
		var balanco := 0.0
		var salto := 0.24 if reacao == Reacao.BRINDE else 0.05
		match reacao:
			Reacao.LEVE:
				giro += direcao * pulso * (0.20 if variante == 0 else -0.12)
				abertura += pulso * 0.7
			Reacao.FORTE:
				giro -= direcao * pulso * 0.24
				levantar = pulso * 0.25 if variante == 0 else 0.0
				abertura += pulso * 0.8
			Reacao.ADERECO:
				olhar += Vector2(0.50, 0.90) * pulso
				giro += direcao * pulso * 0.13
				abertura += pulso * (1.0 if variante == 0 else 0.35)
			Reacao.BRINDE:
				levantar = pulso * (1.40 + sin(fase * TAU * 2.0 + i) * 0.16)
				giro += pulso * (0.14 if variante == 0 else -0.14)
				abertura += pulso
			Reacao.INCENTIVO:
				var aceno := sin(fase * TAU * 2.0 + i)
				levantar = pulso * (1.35 + aceno * (0.23 if variante == 0 else 0.42))
				balanco = pulso * aceno * 0.32
				giro += pulso * aceno * 0.17
				abertura += pulso * (0.72 + aceno * 0.27)
				salto += maxf(0.0, aceno) * 0.15
		pessoa.position.y = origem.y + pulso * salto + espanto * 0.09
		pessoa.rotation.z = giro
		pessoa.cabeca.rotation = Vector3(-olhar.y * 0.24 + gole * 0.24 - espanto * 0.27,
				gole * 0.12 - lado_critico * espanto * 0.18, espanto * lado_critico * 0.10)
		abertura = maxf(abertura, 0.10 + espanto * 1.12 + aplaudir * 0.24)
		pessoa.expressao(olhar, pulso * 0.22 - espanto * 0.37, abertura, 1.0 + espanto * 0.34 - gole * 0.30)
		_posar_bracos(i, gole, levantar, balanco, guardar, aplaudir, tempo_palmas)

func _posar_bracos(i: int, gole: float, levantar: float, balanco: float, guardar: float,
		aplaudir: float, tempo_palmas: float) -> void:
	var pessoa := pessoas[i]
	var boca := pessoa.cabeca.transform * (pessoa.boca.position + Vector3(0, -0.055, 0.057))
	var inclinacao := Basis(Vector3.RIGHT, -0.72)
	var borda := Vector3(0, 0.26, -0.215)
	var beber := Transform3D(inclinacao, boca - inclinacao * borda)
	var giro_caneca := Basis.from_euler(Vector3(-levantar * 0.21, balanco, balanco * 0.35))
	var copo := Transform3D(giro_caneca, Vector3(0.48 + balanco * 0.33, -1.10 + levantar, 0.80))
	var cinto := Transform3D(Basis.from_euler(Vector3(0, PI, -0.12)), Vector3(1.06, -1.45, 0.34))
	copo = copo.interpolate_with(beber, gole).interpolate_with(cinto, guardar)
	canecas[i].transform = copo

	var direito := bracos_direitos[i]
	var esquerdo := bracos_esquerdos[i]
	var mao_direita := copo * Vector3(0.34, 0, 0)
	var mao_esquerda := Vector3(esquerdo.ombro.x - 0.11, -1.57, 0.33)
	var cotovelo_direito := Vector3(direito.ombro.x + 0.19, -1.26 + maxf(0.0, mao_direita.y + 1.10) * 0.43, 0.43)
	var cotovelo_esquerdo := Vector3(esquerdo.ombro.x - 0.12, -1.23, 0.28)
	var ciclo := (tempo_palmas - PRIMEIRA_PALMA) * TAU / INTERVALO_PALMAS
	var batida := pow(0.5 + cos(ciclo) * 0.5, 2.0)
	var largura := lerpf(0.48, 0.105, batida)
	var peito := Vector3(0, -0.68 + 0.045 * cos(ciclo), 0.86)
	direito.posar(cotovelo_direito.lerp(Vector3(0.64, -1.17, 0.52), aplaudir),
			mao_direita.lerp(peito + Vector3.RIGHT * largura, aplaudir),
			Vector3(-0.48 * gole * (1.0 - aplaudir), -PI * 0.50 * aplaudir, -0.11))
	esquerdo.posar(cotovelo_esquerdo.lerp(Vector3(-0.64, -1.17, 0.52), aplaudir),
			mao_esquerda.lerp(peito - Vector3.RIGHT * largura, aplaudir),
			Vector3(0, PI * 0.50 * aplaudir, 0.11))

func _criar_som_palmas() -> AudioStreamWAV:
	var taxa := 22050
	var mixagem := PackedFloat32Array()
	mixagem.resize(roundi(taxa * 1.13))
	var ruido := RandomNumberGenerator.new()
	ruido.seed = 184
	for grupo in 4:
		for palma in 3:
			var inicio := roundi((PRIMEIRA_PALMA + palma * INTERVALO_PALMAS + grupo * ATRASO_PALMAS) * taxa)
			var anterior := 0.0
			for i in 950:
				var segundo := float(i) / taxa
				var amostra := ruido.randf_range(-1.0, 1.0)
				var estalo := (amostra - anterior * 0.55) * exp(-segundo * 128.0)
				var corpo := sin(TAU * (215.0 + grupo * 23.0) * segundo) * exp(-segundo * 77.0)
				mixagem[inicio + i] += (estalo * 0.64 + corpo * 0.36) * (0.28 - grupo * 0.035)
				anterior = amostra
	var bytes := PackedByteArray()
	bytes.resize(mixagem.size() * 2)
	for i in mixagem.size():
		bytes.encode_s16(i * 2, roundi(clampf(mixagem[i], -1.0, 1.0) * 32767.0))
	var audio := AudioStreamWAV.new()
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate = taxa
	audio.data = bytes
	return audio
