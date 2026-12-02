extends Node3D

const ROUPAS := [Color("#683333"), Color("#783638"), Color("#58452c"), Color("#594239"), Color("#3a5250"), Color("#51462e"), Color("#682f25"), Color("#554438")]
const PELES := [Color("#bd8b65"), Color("#c99e73"), Color("#788095"), Color("#ab7655"), Color("#c39c6c"), Color("#84914d"), Color("#af633e"), Color("#b38366")]
const ESCURO := Color("#34202a")
const METAL := Color("#ce9d52")
const BLOCO := preload("res://game/taverna/bloco_voxel.tres")
const BANDIDO := preload("res://game/taverna/arte/bandido/bandido.glb")
const EXPRESSOES_BANDIDO := {
	&"neutral": preload("res://game/taverna/arte/bandido/neutral.png"),
	&"angry": preload("res://game/taverna/arte/bandido/angry.png"),
	&"hit": preload("res://game/taverna/arte/bandido/hit.png"),
	&"stunned": preload("res://game/taverna/arte/bandido/stunned.png")
}

var cabeca: Node3D
var adereco: Node3D
var olhos: Array[MeshInstance3D] = []
var pupilas: Array[MeshInstance3D] = []
var sobrancelhas: Array[MeshInstance3D] = []
var boca: MeshInstance3D
var bochecha: MeshInstance3D
var dentes: MeshInstance3D
var expressao_atual: StringName
var pele_bandido: StandardMaterial3D
var animacoes_bandido: AnimationPlayer

static func peca(pai: Node3D, forma: Mesh, pos: Vector3, tamanho: Vector3, cor: Color) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.roughness = 0.85
	no.mesh = forma
	no.material_override = material
	no.position = pos
	no.scale = tamanho
	pai.add_child(no)
	return no

static func caneca(pai: Node3D, cor: Color) -> Node3D:
	var copo := Node3D.new()
	pai.add_child(copo)
	peca(copo, BLOCO, Vector3.ZERO, Vector3(0.43, 0.50, 0.39), cor)
	for i in 4:
		peca(copo, BLOCO, Vector3(-0.16 + i * 0.105, 0, 0.198), Vector3(0.092, 0.39, 0.028), cor.lightened(0.05 + (i % 3) * 0.047))
	for altura in [-0.21, 0.23]:
		peca(copo, BLOCO, Vector3(0, altura, 0), Vector3(0.48, 0.07, 0.44), METAL)
	for i in 3:
		peca(copo, BLOCO, Vector3((i - 1) * 0.12, 0.27 + (i % 2) * 0.035, 0), Vector3(0.14, 0.07, 0.32), Color("#edcf9c"))
	peca(copo, BLOCO, Vector3(0.35, 0, 0), Vector3(0.08, 0.27, 0.10), cor)
	for altura in [-0.12, 0.12]:
		peca(copo, BLOCO, Vector3(0.27, altura, 0), Vector3(0.17, 0.07, 0.10), cor)
	return copo

func montar(tipo: int, bracos_animados := false) -> void:
	if tipo == 0:
		_montar_bandido()
		return
	cabeca = Node3D.new()
	var roupa: Color = ROUPAS[tipo]
	var pele: Color = PELES[tipo]
	if tipo == 1:
		_montar_cavaleiro(roupa, pele)
		return
	var proporcao := 1.0
	match tipo:
		2, 7: proporcao = 1.16
		4, 5, 6: proporcao = 0.90
	peca(self, BLOCO, Vector3(0, -1.16, 0), Vector3(1.40 * proporcao, 1.67, 0.85), roupa)
	peca(self, BLOCO, Vector3(0, -0.84, 0.03), Vector3(1.68 * proporcao, 0.79, 0.93), roupa)
	for lado in [-1, 1]:
		var x := float(lado)
		var ombro := roupa.lightened(0.09)
		peca(self, BLOCO, Vector3(x * 0.79 * proporcao, -0.83, 0.05), Vector3(0.56 * proporcao, 0.48, 0.80), ombro)
		if not bracos_animados:
			peca(self, BLOCO, Vector3(x * 0.89 * proporcao, -1.21, 0.08), Vector3(0.41, 0.71, 0.64), roupa)
			peca(self, BLOCO, Vector3(x * 0.89 * proporcao, -1.58, 0.16), Vector3(0.30, 0.31, 0.40), pele)
		peca(self, BLOCO, Vector3(x * 0.37, -0.76, 0.50), Vector3(0.10, 0.10, 0.07), METAL)
	peca(self, BLOCO, Vector3(0, -0.53, 0.10), Vector3(0.71, 0.28, 0.59), roupa.darkened(0.29))
	var cinto := peca(self, BoxMesh.new(), Vector3(0, -1.45, 0.34), Vector3(1.40, 0.21, 0.25), ESCURO)
	cinto.rotation.z = -0.09
	peca(self, BoxMesh.new(), Vector3(0.16, -1.47, 0.47), Vector3(0.25, 0.24, 0.08), METAL)
	add_child(cabeca)
	cabeca.position.y = 0.38
	peca(cabeca, BLOCO, Vector3(0, 0.08, 0.13), Vector3(1.24, 1.04, 0.91), pele)
	peca(cabeca, BLOCO, Vector3(0, -0.46, 0.20), Vector3(0.95, 0.36, 0.80), pele.darkened(0.08))
	peca(cabeca, BLOCO, Vector3(0, 0.58, 0.08), Vector3(1.03, 0.22, 0.82), Color("#4a2f26"))
	for lado in [-1, 1]:
		var x := float(lado)
		var orelha := peca(cabeca, BLOCO, Vector3(x * 0.67, -0.03, 0.23), Vector3(0.22, 0.35, 0.27), pele.darkened(0.12))
		if tipo in [2, 5]:
			orelha.scale.x = 0.52
			orelha.rotation.z = x * 0.38
		olhos.append(peca(cabeca, BLOCO, Vector3(x * 0.26, 0.14, 0.616), Vector3(0.30, 0.24, 0.15), Color("#fff0d0")))
		pupilas.append(peca(cabeca, BLOCO, Vector3(x * 0.26, 0.14, 0.717), Vector3(0.11, 0.16, 0.07), ESCURO))
		sobrancelhas.append(peca(cabeca, BLOCO, Vector3(x * 0.26, 0.36, 0.61), Vector3(0.37, 0.09, 0.10), ESCURO))
	peca(cabeca, BLOCO, Vector3(0, -0.02, 0.67), Vector3(0.29, 0.32, 0.32), pele.lightened(0.08))
	boca = peca(cabeca, BLOCO, Vector3(0, -0.33, 0.63), Vector3(0.38, 0.09, 0.10), ESCURO)
	bochecha = peca(cabeca, BLOCO, Vector3(0.43, -0.12, 0.48), Vector3(0.36, 0.31, 0.25), pele.lightened(0.04))
	match tipo:
		2:
			for lado in [-1, 1]:
				var x := float(lado)
				peca(cabeca, BLOCO, Vector3(x * 0.38, -0.31, 0.59), Vector3(0.37, 0.33, 0.37), pele.darkened(0.13))
				peca(cabeca, BLOCO, Vector3(x * 0.30, -0.28, 0.81), Vector3(0.13, 0.26, 0.14), Color("#d4bb87"))
				peca(cabeca, BLOCO, Vector3(x * 0.28, -0.106, 0.81), Vector3(0.078, 0.10, 0.10), Color("#f5daa4"))
				for i in 3:
					peca(self, BLOCO, Vector3(x * (0.38 + i * 0.22), -0.69 - i * 0.08, 0.41), Vector3(0.29, 0.21, 0.26), roupa.darkened(i * 0.10))
			peca(cabeca, BLOCO, Vector3(0, -0.55, 0.53), Vector3(0.89, 0.22, 0.36), pele.darkened(0.18))
			peca(cabeca, BLOCO, Vector3(0.78, -0.18, 0.25), Vector3(0.13, 0.30, 0.15), METAL.darkened(0.24))
		3:
			peca(self, BLOCO, Vector3(0, -1.30, 0.47), Vector3(0.83, 1.27, 0.15), Color("#bb956d"))
			for lado in [-1, 1]:
				var x := float(lado)
				peca(self, BLOCO, Vector3(x * 0.32, -0.78, 0.53), Vector3(0.12, 0.41, 0.10), Color("#76523b"))
				peca(self, BLOCO, Vector3(x * 0.32, -0.94, 0.61), Vector3(0.13, 0.11, 0.05), METAL.darkened(0.20))
				peca(cabeca, BLOCO, Vector3(x * 0.18, -0.23, 0.72), Vector3(0.32, 0.11, 0.12), Color("#694539"))
				peca(cabeca, BLOCO, Vector3(x * 0.36, -0.30, 0.66), Vector3(0.13, 0.18, 0.14), Color("#795946"))
				peca(cabeca, BLOCO, Vector3(x * 0.52, 0.32, 0.29), Vector3(0.23, 0.42, 0.64), Color("#6f5a51"))
			peca(self, BLOCO, Vector3(0.23, -1.57, 0.58), Vector3(0.30, 0.26, 0.11), Color("#92704e"))
			peca(self, BLOCO, Vector3(0.23, -1.44, 0.65), Vector3(0.32, 0.05, 0.04), Color("#d5ad7c"))
		4:
			peca(cabeca, BLOCO, Vector3(0, 0.60, 0.15), Vector3(1.80, 0.14, 1.23), roupa)
			for i in 4:
				peca(cabeca, BLOCO, Vector3(i * 0.10, 0.75 + i * 0.17, 0.06 - i * 0.06), Vector3(1.17 - i * 0.23, 0.19, 0.89 - i * 0.16), roupa.darkened(0.23 - i * 0.04))
			peca(cabeca, BLOCO, Vector3(0.035, 0.75, 0.49), Vector3(1.09, 0.12, 0.13), Color("#7d5236"))
			peca(cabeca, BLOCO, Vector3(-0.32, 0.75, 0.58), Vector3(0.17, 0.15, 0.06), METAL)
			for i in 4:
				peca(cabeca, BLOCO, Vector3(i * 0.028, -0.49 - i * 0.16, 0.52), Vector3(0.87 - i * 0.16, 0.22, 0.37 - i * 0.03), Color("#c7bba1").darkened(i * 0.055))
			for lado in [-1, 1]:
				var x := float(lado)
				peca(cabeca, BLOCO, Vector3(x * 0.22, -0.24, 0.70), Vector3(0.33, 0.11, 0.15), Color("#d8c8a9"))
				peca(self, BLOCO, Vector3(x * 0.33, -0.88, 0.53), Vector3(0.11, 0.48, 0.13), METAL.darkened(0.37))
			for i in 3:
				var x := -0.44 + i * 0.23
				var liquido := Color("#78ab74").lerp(Color("#b4774c"), i * 0.5)
				peca(self, BLOCO, Vector3(x, -1.16, 0.61), Vector3(0.16, 0.26, 0.18), liquido)
				peca(self, BLOCO, Vector3(x, -0.99, 0.61), Vector3(0.095, 0.12, 0.09), Color("#92653c"))
		5:
			for lado in [-1, 1]:
				var x := float(lado)
				var ponta := peca(cabeca, BLOCO, Vector3(x * 0.97, 0.12, 0.22), Vector3(0.29, 0.13, 0.18), pele.lightened(0.11))
				ponta.rotation.z = x * 0.42
			peca(cabeca, BLOCO, Vector3(0, -0.055, 0.79), Vector3(0.24, 0.16, 0.23), pele.lightened(0.13))
			peca(cabeca, BLOCO, Vector3(-0.23, -0.33, 0.70), Vector3(0.08, 0.12, 0.065), Color("#e1c794"))
			peca(self, BLOCO, Vector3(0, -0.72, 0.51), Vector3(0.70, 0.20, 0.17), Color("#87744b"))
		6:
			boca.position = Vector3(0, -0.33, 1.123)
			peca(cabeca, BLOCO, Vector3(0, -0.13, 0.81), Vector3(0.75, 0.19, 0.63), pele)
			peca(cabeca, BLOCO, Vector3(0, -0.35, 0.83), Vector3(0.61, 0.14, 0.57), pele.darkened(0.18))
			for lado in [-1, 1]:
				var x := float(lado)
				peca(cabeca, BLOCO, Vector3(x * 0.19, -0.075, 1.12), Vector3(0.11, 0.07, 0.04), pele.darkened(0.49))
				peca(cabeca, BLOCO, Vector3(x * 0.28, -0.25, 0.97), Vector3(0.09, 0.12, 0.09), Color("#dbc191"))
				var chifre := peca(cabeca, BLOCO, Vector3(x * 0.49, 0.72, 0.02), Vector3(0.18, 0.35, 0.21), Color("#b5a171"))
				chifre.rotation.z = -x * 0.37
				peca(cabeca, BLOCO, Vector3(x * 0.54, 0.91, 0.025), Vector3(0.105, 0.16, 0.14), Color("#dac89a"))
			peca(cabeca, BLOCO, Vector3(0, 0.69, -0.12), Vector3(0.25, 0.24, 0.49), pele.darkened(0.35))
		7:
			boca.position.z = 0.795
			var ruivo := Color("#8e4b2e")
			for i in 4:
				peca(cabeca, BLOCO, Vector3(0, -0.47 - i * 0.16, 0.56), Vector3(1.04 - i * 0.15, 0.23, 0.43 - i * 0.04), ruivo.darkened(i * 0.065))
			for lado in [-1, 1]:
				var x := float(lado)
				peca(cabeca, BLOCO, Vector3(x * 0.19, -0.22, 0.71), Vector3(0.36, 0.14, 0.19), ruivo.lightened(0.13))
				peca(cabeca, BLOCO, Vector3(x * 0.51, 0.13, 0.12), Vector3(0.33, 0.90, 0.72), ruivo.darkened(0.19))
				for i in 3:
					peca(cabeca, BLOCO, Vector3(x * (0.25 + i * 0.037), -0.53 - i * 0.16, 0.73), Vector3(0.18, 0.20, 0.18), ruivo.lightened((i % 2) * 0.12))
				peca(cabeca, BLOCO, Vector3(x * 0.32, -0.98, 0.72), Vector3(0.18, 0.095, 0.14), METAL)

func _montar_bandido() -> void:
	var busto := BANDIDO.instantiate() as Node3D
	add_child(busto)
	cabeca = busto.find_child("PivoCabeca", true, false) as Node3D
	adereco = busto.find_child("Capuz", true, false) as Node3D
	var rosto := busto.find_child("Rosto", true, false) as MeshInstance3D
	animacoes_bandido = busto.find_child("AnimationPlayer", true, false) as AnimationPlayer
	for malha: MeshInstance3D in busto.find_children("*", "MeshInstance3D", true, false):
		for superficie in malha.mesh.get_surface_count():
			var original := malha.get_active_material(superficie) as StandardMaterial3D
			var material := original.duplicate() as StandardMaterial3D
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			malha.set_surface_override_material(superficie, material)
			if malha == rosto and superficie == 0:
				pele_bandido = material
	# A bochecha continua servindo de referência para a área de contato do tapa.
	bochecha = MeshInstance3D.new()
	bochecha.position = Vector3(0.43, -0.12, 0.48)
	cabeca.add_child(bochecha)
	set_expression(&"neutral")

func set_expression(estado: StringName) -> void:
	if pele_bandido == null or estado == expressao_atual:
		return
	var textura := EXPRESSOES_BANDIDO.get(estado) as Texture2D
	if textura:
		pele_bandido.albedo_texture = textura
		expressao_atual = estado

func repousar_bandido() -> void:
	if animacoes_bandido:
		animacoes_bandido.clear_queue()
		animacoes_bandido.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
		animacoes_bandido.play(&"idle")

func animar_impacto_bandido(final: bool) -> void:
	if animacoes_bandido:
		animacoes_bandido.clear_queue()
		animacoes_bandido.play(&"slap_reaction", 0.03)
		if not final:
			animacoes_bandido.queue(&"recover")
			animacoes_bandido.queue(&"idle")
		set_expression(&"hit")

func _montar_cavaleiro(tecido: Color, pele: Color) -> void:
	var ferro := Color("#575260")
	var sombra := Color("#302d38")
	var borda := Color("#918388")
	var barba := Color("#513226")
	peca(self, BLOCO, Vector3(0, -1.51, 0.10), Vector3(2.01, 1.29, 1.04), tecido.darkened(0.30))
	peca(self, BLOCO, Vector3(0, -0.96, 0.12), Vector3(2.40, 0.77, 1.19), tecido)
	for linha in 4:
		for coluna in 6:
			var x := (coluna - 2.5) * 0.28 + (linha % 2) * 0.11
			var tom := tecido.lightened(float((coluna * 3 + linha) % 4) * 0.044)
			var costura := peca(self, BLOCO, Vector3(x, -0.86 - linha * 0.25, 0.72), Vector3(0.17, 0.17, 0.065), tom)
			costura.rotation.z = PI * 0.25
	peca(self, BLOCO, Vector3(0, -1.99, 0.69), Vector3(1.97, 0.19, 0.19), Color("#38251d"))
	peca(self, BLOCO, Vector3(0, -1.98, 0.81), Vector3(0.35, 0.25, 0.09), METAL.darkened(0.15))
	peca(self, BLOCO, Vector3(0, -1.98, 0.87), Vector3(0.22, 0.13, 0.045), Color("#38251d"))
	peca(self, BLOCO, Vector3(0, -0.57, 0.28), Vector3(1.28, 0.26, 1.17), sombra)
	peca(self, BLOCO, Vector3(0, -0.46, 0.26), Vector3(0.97, 0.11, 1.06), borda)
	peca(self, BLOCO, Vector3(-0.33, -1.20, 0.77), Vector3(0.44, 0.51, 0.11), METAL.darkened(0.20))
	peca(self, BLOCO, Vector3(-0.33, -1.19, 0.84), Vector3(0.34, 0.40, 0.06), tecido.darkened(0.33))
	peca(self, BLOCO, Vector3(-0.33, -1.19, 0.89), Vector3(0.11, 0.28, 0.05), METAL)
	peca(self, BLOCO, Vector3(-0.33, -1.14, 0.89), Vector3(0.25, 0.095, 0.05), METAL)
	for lado in [-1.0, 1.0]:
		var x := float(lado)
		for i in 3:
			var placa := peca(self, BLOCO, Vector3(x * (1.00 + i * 0.14), -0.78 - i * 0.14, 0.24), Vector3(0.79, 0.29, 1.14 - i * 0.08), ferro.lerp(borda, 0.3 - i * 0.10))
			placa.rotation.z = -x * 0.25
			peca(placa, BLOCO, Vector3(0, -0.30, 0.49), Vector3(0.95, 0.22, 0.065), borda)
		peca(self, BLOCO, Vector3(x * 1.30, -1.35, 0.36), Vector3(0.59, 0.73, 0.76), tecido.darkened(0.16))
		var manopla := peca(self, BLOCO, Vector3(x * 1.20, -1.72, 0.79), Vector3(0.62, 0.42, 0.75), ferro)
		manopla.rotation.z = -x * 0.17
		peca(self, BLOCO, Vector3(x * 1.20, -1.78, 1.05), Vector3(0.57, 0.31, 0.15), borda)
		for dedo in 4:
			peca(self, BLOCO, Vector3(x * 1.20 + (dedo - 1.5) * 0.125, -1.97, 1.17), Vector3(0.12, 0.25, 0.35), pele.darkened(dedo * 0.035))
		peca(self, BLOCO, Vector3(x * 0.91, -0.86, 0.84), Vector3(0.15, 0.13, 0.10), METAL)

	add_child(cabeca)
	cabeca.position = Vector3(0, 0.34, 0.20)
	peca(cabeca, BLOCO, Vector3(0, -0.44, 0), Vector3(0.76, 0.68, 0.77), pele.darkened(0.22))
	peca(cabeca, BLOCO, Vector3(0, 0.10, 0.10), Vector3(1.27, 1.08, 0.94), pele)
	peca(cabeca, BLOCO, Vector3(0, 0.67, 0.04), Vector3(1.04, 0.22, 0.82), pele.lightened(0.13))
	peca(cabeca, BLOCO, Vector3(0, -0.47, 0.25), Vector3(0.99, 0.36, 0.83), pele.darkened(0.12))
	peca(cabeca, BLOCO, Vector3(0, -0.63, 0.19), Vector3(0.72, 0.11, 0.59), barba.lightened(0.13))
	for lado in [-1, 1]:
		var x := float(lado)
		peca(cabeca, BLOCO, Vector3(x * 0.67, 0.04, 0.19), Vector3(0.24, 0.35, 0.24), pele.lightened(0.09))
		peca(cabeca, BLOCO, Vector3(x * 0.69, 0.02, 0.31), Vector3(0.11, 0.21, 0.055), pele.darkened(0.29))
		peca(cabeca, BLOCO, Vector3(x * 0.26, 0.13, 0.592), Vector3(0.39, 0.30, 0.08), pele.darkened(0.28))
		olhos.append(peca(cabeca, BLOCO, Vector3(x * 0.26, 0.14, 0.632), Vector3(0.28, 0.24, 0.10), Color("#f4deba")))
		pupilas.append(peca(cabeca, BLOCO, Vector3(x * 0.26, 0.14, 0.693), Vector3(0.11, 0.16, 0.05), ESCURO))
		sobrancelhas.append(peca(cabeca, BLOCO, Vector3(x * 0.26, 0.36, 0.635), Vector3(0.40, 0.13, 0.13), barba))
		for i in 3:
			peca(cabeca, BLOCO, Vector3(x * (0.14 + i * 0.12), -0.197 - i * 0.025, 0.75 - i * 0.032), Vector3(0.18, 0.12, 0.15), barba.lightened(0.04 * i))
	bochecha = peca(cabeca, BLOCO, Vector3(0.45, -0.11, 0.56), Vector3(0.36, 0.27, 0.25), pele.lightened(0.09))
	peca(cabeca, BLOCO, Vector3(-0.45, -0.11, 0.56), Vector3(0.36, 0.27, 0.25), pele.lightened(0.08))
	peca(cabeca, BLOCO, Vector3(0, 0.08, 0.71), Vector3(0.21, 0.27, 0.24), pele.lightened(0.12))
	peca(cabeca, BLOCO, Vector3(0, -0.075, 0.78), Vector3(0.33, 0.15, 0.32), pele.lightened(0.06))
	boca = peca(cabeca, BLOCO, Vector3(0, -0.37, 0.66), Vector3(0.51, 0.105, 0.125), Color("#321e20"))
	dentes = peca(cabeca, BLOCO, Vector3(0, -0.34, 0.728), Vector3(0.37, 0.05, 0.04), Color("#ecd3a8"))
	_montar_elmo(ferro, borda, tecido)

func _montar_elmo(ferro: Color, borda: Color, tecido: Color) -> void:
	adereco = Node3D.new()
	cabeca.add_child(adereco)
	for i in 3:
		peca(adereco, BLOCO, Vector3(0, 0.70 + i * 0.13, 0.04), Vector3(1.65 - i * 0.25, 0.15, 1.37 - i * 0.21), ferro.lerp(borda, 0.15 * i))
	peca(adereco, BLOCO, Vector3(0, 0.39, -0.56), Vector3(1.54, 0.61, 0.20), ferro.darkened(0.22))
	peca(adereco, BLOCO, Vector3(0, 0.54, 0.69), Vector3(1.52, 0.13, 0.17), borda)
	peca(adereco, BLOCO, Vector3(0, 0.42, 0.73), Vector3(1.47, 0.09, 0.10), METAL.darkened(0.19))
	for lado in [-1, 1]:
		peca(adereco, BLOCO, Vector3(lado * 0.72, 0.31, 0.10), Vector3(0.24, 0.70, 1.30), ferro)
		peca(adereco, BLOCO, Vector3(lado * 0.64, 0.08, 0.66), Vector3(0.22, 0.48, 0.19), borda)
		peca(adereco, BLOCO, Vector3(lado * 0.65, 0.31, 0.78), Vector3(0.12, 0.12, 0.08), METAL)
		peca(adereco, BLOCO, Vector3(lado * 0.49, 0.32, 0.69), Vector3(0.10, 0.21, 0.13), ferro)
		peca(adereco, BLOCO, Vector3(lado * 0.36, 0.49, 0.79), Vector3(0.065, 0.065, 0.045), METAL)
	for i in 7:
		var z := 0.39 - i * 0.145
		var y := 1.04 + sin(float(i) / 6.0 * PI) * 0.24 - i * 0.014
		peca(adereco, BLOCO, Vector3(0, y, z), Vector3(0.29 - i * 0.014, 0.24, 0.20), tecido.lightened((i % 3) * 0.07))

func expressao(olhar: Vector2, tensao: float, abertura: float, apertar: float) -> void:
	if pele_bandido:
		if abertura >= 0.3 and apertar < 0.2:
			set_expression(&"stunned")
		elif tensao > 0.30 or abertura > 0.50:
			set_expression(&"angry")
		else:
			set_expression(&"neutral")
		return
	for i in 2:
		var lado := float(i * 2 - 1)
		olhos[i].scale.y = 0.24 * apertar
		pupilas[i].scale.y = 0.16 * apertar
		pupilas[i].position.x = lado * 0.26 + olhar.x * 0.067
		pupilas[i].position.y = 0.14 + olhar.y * 0.047
		sobrancelhas[i].rotation.z = lado * tensao * 0.55
		sobrancelhas[i].position.y = 0.36 + abertura * 0.05
	boca.scale.y = 0.075 + abertura * 0.22
	if dentes:
		dentes.position.y = boca.position.y + boca.scale.y * 0.34
		dentes.visible = abertura > 0.14

