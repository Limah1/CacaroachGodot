extends RefCounted

const BORRACHA := Color("#26384a")
const PETROLEO := Color("#17666a")
const MENTA := Color("#74e1bf")
const OURO := Color("#ffc55b")
const PAPEL := Color("#f2ddaa")
const METAL := Color("#708d92")
const PELE := Color("#be795e")
const MANGA := Color("#33495c")

static var materiais := {}

static func material(cor: Color) -> StandardMaterial3D:
	if not materiais.has(cor):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = cor
		mat.roughness = 0.91
		mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		mat.emission_enabled = true
		mat.emission = cor
		mat.emission_energy_multiplier = 0.26
		materiais[cor] = mat
	return materiais[cor] as StandardMaterial3D

static func peca(pai: Node3D, forma: Mesh, pos: Vector3, tamanho: Vector3, cor: Color) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.mesh = forma
	no.material_override = material(cor)
	no.position = pos
	no.scale = tamanho
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(no)
	return no

static func caixa(pai: Node3D, pos: Vector3, tamanho: Vector3, cor: Color) -> MeshInstance3D:
	return peca(pai, BoxMesh.new(), pos, tamanho, cor)

static func elipse(pai: Node3D, pos: Vector3, tamanho: Vector3, cor: Color) -> MeshInstance3D:
	var forma := SphereMesh.new()
	forma.radial_segments = 12
	forma.rings = 6
	return peca(pai, forma, pos, tamanho, cor)

static func cilindro(pai: Node3D, pos: Vector3, raio: float, altura: float, cor: Color, raio_topo := -1.0) -> MeshInstance3D:
	var forma := CylinderMesh.new()
	forma.bottom_radius = raio
	forma.top_radius = raio if raio_topo < 0.0 else raio_topo
	forma.height = altura
	forma.radial_segments = 16
	forma.rings = 0
	return peca(pai, forma, pos, Vector3.ONE, cor)

static func tira(pai: Node3D, inicio: Vector3, fim: Vector3, largura: float, espessura: float, cor: Color) -> void:
	var tira_no := caixa(pai, (inicio + fim) * 0.5, Vector3(largura, espessura, inicio.distance_to(fim)), cor)
	tira_no.basis = Basis.looking_at((fim - inicio).normalized(), Vector3.UP) * Basis.from_scale(tira_no.scale)

# A forma é modelada em torno do calcanhar, onde os dedos seguram o chinelo.
static func sola(pai: Node3D, altura: float, espessura: float, fator: float, cor: Color) -> void:
	var contorno := PackedVector2Array()
	for i in 24:
		var angulo := TAU * float(i) / 24.0
		var longitudinal := cos(angulo)
		var largura := 0.064 + 0.012 * longitudinal - 0.009 * exp(-pow((longitudinal + 0.30) / 0.30, 2.0))
		contorno.append(Vector2(sin(angulo) * largura, -0.105 - longitudinal * 0.165) * fator)
	var malha := SurfaceTool.new()
	malha.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in contorno.size():
		var a := contorno[i]
		var b := contorno[(i + 1) % contorno.size()]
		var topo_a := Vector3(a.x, altura, a.y)
		var topo_b := Vector3(b.x, altura, b.y)
		var base_a := topo_a - Vector3.UP * espessura
		var base_b := topo_b - Vector3.UP * espessura
		var centro := Vector3(0, altura, -0.105 * fator)
		for vertice: Vector3 in [centro, topo_a, topo_b, centro - Vector3.UP * espessura, base_b, base_a, topo_b, topo_a, base_a, topo_b, base_a, base_b]:
			malha.add_vertex(vertice)
	malha.generate_normals()
	peca(pai, malha.commit(), Vector3.ZERO, Vector3.ONE, cor)

static func chinelo(pai: Node3D) -> Node3D:
	var no := Node3D.new()
	pai.add_child(no)
	sola(no, -0.004, 0.021, 1.0, BORRACHA)
	sola(no, 0.002, 0.006, 1.0, OURO)
	sola(no, 0.009, 0.007, 0.99, PETROLEO)
	for i in 3:
		var z := 0.003 - i * 0.012
		caixa(no, Vector3(0, 0.010, z), Vector3(0.046, 0.002, 0.003), MENTA)
	var bico := Vector3(0, 0.021, -0.197)
	for lado: float in [-1.0, 1.0]:
		var junta := Vector3(lado * 0.031, 0.047, -0.151)
		tira(no, bico, junta, 0.017, 0.009, OURO)
		tira(no, junta, Vector3(lado * 0.058, 0.012, -0.091), 0.021, 0.010, OURO)
	return no

static func spray(pai: Node3D) -> Node3D:
	var no := Node3D.new()
	pai.add_child(no)
	cilindro(no, Vector3(0, 0.030, 0), 0.040, 0.164, PAPEL)
	cilindro(no, Vector3(0, 0.047, 0), 0.041, 0.059, PETROLEO)
	cilindro(no, Vector3(0, 0.080, 0), 0.0412, 0.009, OURO)
	cilindro(no, Vector3(0, -0.054, 0), 0.041, 0.009, METAL)
	cilindro(no, Vector3(0, 0.117, 0), 0.040, 0.014, METAL, 0.025)
	cilindro(no, Vector3(0, 0.133, 0), 0.020, 0.019, MENTA)
	caixa(no, Vector3(0, 0.134, -0.019), Vector3(0.014, 0.010, 0.008), BORRACHA)
	# Emblema no rótulo, voltado para o jogador.
	var diamante := caixa(no, Vector3(0, 0.048, 0.041), Vector3(0.022, 0.022, 0.002), PAPEL)
	diamante.rotation.z = PI / 4.0
	elipse(no, Vector3(0, 0.048, 0.044), Vector3(0.008, 0.014, 0.003), PETROLEO)
	return no

static func mao(pai: Node3D, lado: float) -> Node3D:
	var no := Node3D.new()
	pai.add_child(no)
	var manga := elipse(no, Vector3(lado * 0.028, -0.072, 0.098), Vector3(0.118, 0.135, 0.27), MANGA)
	manga.rotation.x = -0.4
	elipse(no, Vector3(0, -0.043, 0.028), Vector3(0.088, 0.084, 0.092), PELE)
	for i in 3:
		var dedo := elipse(no, Vector3(-lado * 0.023, -0.026 - 0.015 * i, 0.010), Vector3(0.071, 0.019, 0.043), PELE)
		dedo.rotation.z = lado * 0.14
	var polegar := elipse(no, Vector3(lado * 0.024, -0.002, 0.013), Vector3(0.028, 0.034, 0.065), PELE)
	polegar.rotation.y = -lado * 0.4
	return no

static func nevoa(pai: Node3D) -> CPUParticles3D:
	var efeito := CPUParticles3D.new()
	efeito.emitting = false
	efeito.amount = 62
	efeito.lifetime = 0.31
	efeito.local_coords = false
	efeito.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	efeito.direction = Vector3.FORWARD
	efeito.spread = 12.0
	efeito.gravity = Vector3.ZERO
	efeito.initial_velocity_min = 8.2
	efeito.initial_velocity_max = 9.7
	efeito.scale_amount_min = 0.45
	efeito.scale_amount_max = 1.35
	var gradiente := Gradient.new()
	gradiente.colors = PackedColorArray([Color(0.65, 1.0, 0.86, 0.60), Color(0.85, 1.0, 0.82, 0.0)])
	efeito.color_ramp = gradiente
	var forma := SphereMesh.new()
	forma.radius = 0.034
	forma.height = 0.068
	forma.radial_segments = 5
	forma.rings = 2
	var tinta := StandardMaterial3D.new()
	tinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tinta.vertex_color_use_as_albedo = true
	tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	forma.material = tinta
	efeito.mesh = forma
	pai.add_child(efeito)
	return efeito
