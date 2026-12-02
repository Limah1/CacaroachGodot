extends Area3D

signal abatida

const TINTA := preload("res://game/mansao/mundo/tinta.gdshader")
static var modelo: ArrayMesh
var trilha: Array[Vector3]
var normais: Array[Vector3]
var trecho := 0
var avanco := 0.0
var sentido := 1
var inicio_patrulha := 0
var velocidade := 0.6
var espera := 0.0
var viva := false
var vida := 1.0
var casco: MeshInstance3D
var fase := 0.0
var assustada := false

func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	var shape := CollisionShape3D.new()
	var bola := SphereShape3D.new()
	bola.radius = 0.17
	shape.shape = bola
	add_child(shape)
	if modelo == null:
		modelo = construir_modelo()
	casco = MeshInstance3D.new()
	casco.mesh = modelo
	add_child(casco)
	fase = randf() * TAU

func nascer(pontos: Array[Vector3], apoios: Array[Vector3], patrulha: int, rapidez: float) -> void:
	trilha = pontos
	normais = apoios
	inicio_patrulha = patrulha
	trecho = 0
	sentido = 1
	avanco = 0.0
	velocidade = rapidez
	espera = 0.0
	assustada = false
	vida = 1.0
	viva = true
	visible = true
	collision_layer = 2
	add_to_group("baratas")
	posicionar()

func avancar(delta: float, jogador_pos: Vector3) -> void:
	var perigo := global_position.distance_squared_to(jogador_pos) < 2.8
	if perigo and not assustada and velocidade > 0.4:
		espera = 0.0
	assustada = perigo
	if espera > 0.0:
		espera -= delta
		return
	var distancia := trilha[trecho].distance_to(trilha[trecho + sentido])
	avanco += velocidade * (1.65 if perigo else 1.0) * delta / maxf(distancia, 0.001)
	if avanco >= 1.0:
		trecho += sentido
		avanco = 0.0
		if trecho == trilha.size() - 1:
			sentido = -1
		elif trecho == inicio_patrulha and sentido < 0:
			sentido = 1
		if trecho >= inicio_patrulha and not perigo and randf() < 0.42:
			espera = randf_range(0.3, 1.6)
	posicionar()
	fase += delta * 23.0
	casco.rotation.y = 0.045 * sin(fase)

func posicionar() -> void:
	var alvo := trecho + sentido
	position = trilha[trecho].lerp(trilha[alvo], avanco)
	var cima := normais[trecho].lerp(normais[alvo], smoothstep(0.0, 1.0, avanco)).normalized()
	var movimento := trilha[trecho].direction_to(trilha[alvo])
	var frente := movimento.slide(cima)
	if frente.length_squared() < 0.001:
		frente = Vector3.RIGHT.slide(cima)
	if frente.length_squared() < 0.001:
		frente = Vector3.BACK.slide(cima)
	basis = Basis.looking_at(frente.normalized(), cima)

func atingir(dano: float) -> void:
	if not viva or dano <= 0.0:
		return
	vida -= dano
	if vida > 0.00001:
		return
	viva = false
	hide()
	collision_layer = 0
	remove_from_group("baratas")
	abatida.emit()

static func elipsoide(st: SurfaceTool, centro: Vector3, raio: Vector3, cor: Color) -> void:
	var forma := SphereMesh.new()
	forma.radial_segments = 8
	forma.rings = 3
	var arrays := forma.get_mesh_arrays()
	var posicoes: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normais_mesh: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in indices:
		st.set_color(cor)
		st.set_normal((normais_mesh[i] / raio).normalized())
		st.add_vertex(centro + posicoes[i] * raio * 2.0)

static func haste(st: SurfaceTool, a: Vector3, b: Vector3, largura: float) -> void:
	var lado := (b-a).normalized().cross(Vector3.UP) * largura
	var alto := Vector3.UP * largura
	for ponto in [a+lado,b+lado,b+alto,a+lado,b+alto,a+alto,a+alto,b+alto,b-lado,a+alto,b-lado,a-lado]:
		st.set_color(Color("361d23"))
		st.set_normal(Vector3.UP)
		st.add_vertex(ponto)

static func construir_modelo() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	elipsoide(st, Vector3(0,-0.054,0.012), Vector3(0.125,0.003,0.203), Color("382e30"))
	elipsoide(st, Vector3.ZERO, Vector3(0.105,0.059,0.19), Color("45232b"))
	for lado in [-1.0, 1.0]:
		var s := float(lado)
		elipsoide(st, Vector3(0.044*s,0.038,0.012), Vector3(0.05,0.029,0.148), Color("ad5936"))
		elipsoide(st, Vector3(0.054*s,0.036,-0.148), Vector3(0.019,0.018,0.024), Color("ffe08a"))
		haste(st,Vector3(0.04*s,0.04,-0.15),Vector3(0.1*s,0.07,-0.24),0.011)
		haste(st,Vector3(0.1*s,0.07,-0.24),Vector3(0.16*s,0.04,-0.30),0.008)
		for j in 3:
			var z := -0.10 + j*0.085
			haste(st,Vector3(0.08*s,0,z),Vector3(0.145*s,0.008,z-0.035),0.012)
			haste(st,Vector3(0.145*s,0.008,z-0.035),Vector3(0.195*s,-0.025,z+0.035),0.009)
	var tint := ShaderMaterial.new()
	tint.shader = TINTA
	st.set_material(tint)
	return st.commit()
