extends Node3D

signal barata_eliminada

const Barata := preload("res://game/mansao/mundo/barata.gd")
const TINTA := preload("res://game/mansao/mundo/tinta.gdshader")
const MARFIM := Color("#efdcad")
const MADEIRA := Color("#603e3a")
const ESCURO := Color("#332e39")
const OURO := Color("#dbac5e")
const VERDE := Color("#567873")
const VINHO := Color("#995455")
const ALTURA := 4.5
const AjustesEnxame := preload("res://game/mansao/mundo/ajustes_enxame.gd")
@export var enxame_config: AjustesEnxame = preload("res://game/mansao/mundo/infestacao.tres")
var solidos := StaticBody3D.new()
var lotes := {}
var materiais := {}
var formas := {}
var porta := StaticBody3D.new()
var passagem_livre := false
var portal := Node3D.new()
var lampada := OmniLight3D.new()
var placa_porta: Label3D
var batida := 0.0
var enxame: Array[Barata] = []
var vivas := 0
var proxima_leva := 0.9
var passo_distante := 0.0
var jogador: Node3D

func _ready() -> void:
	solidos.name = "Arquitetura"
	add_child(solidos)
	formas["bloco"] = BoxMesh.new()
	var esfera := SphereMesh.new()
	esfera.radial_segments = 12
	esfera.rings = 5
	formas["esfera"] = esfera
	var cilindro := CylinderMesh.new()
	cilindro.height = 1.0
	cilindro.radial_segments = 12
	formas["cilindro"] = cilindro
	iluminar()
	erguer_mansao()
	mobiliar()
	fazer_portal()
	agrupar_geometria()
	apresentar_alvos()

func material(cor: Color) -> ShaderMaterial:
	if not materiais.has(cor):
		var tinta := ShaderMaterial.new()
		tinta.shader = TINTA
		tinta.set_shader_parameter("pigmento", cor)
		materiais[cor] = tinta
	return materiais[cor]

func peca(pos: Vector3, tam: Vector3, cor: Color, forma: String = "bloco", giro: float = 0.0) -> void:
	var chave := forma + cor.to_html()
	if not lotes.has(chave):
		lotes[chave] = []
		var malha := formas[forma].duplicate() as PrimitiveMesh
		malha.material = material(cor)
		formas[chave] = malha
	var eixos := Basis(Vector3.UP, giro) * Basis.from_scale(tam)
	lotes[chave].append(Transform3D(eixos, pos))

func agrupar_geometria() -> void:
	for chave in lotes:
		var lista: Array = lotes[chave]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = formas[chave]
		multi.instance_count = lista.size()
		for i in lista.size():
			multi.set_instance_transform(i, lista[i])
		var objeto := MultiMeshInstance3D.new()
		objeto.multimesh = multi
		add_child(objeto)
	lotes.clear()

func caixa(pos: Vector3, tam: Vector3, cor: Color, colide := true) -> void:
	peca(pos,tam,cor)
	if colide:
		colisor(solidos,pos,tam)

func colisor(pai: StaticBody3D, pos: Vector3, tam: Vector3) -> void:
	var colisao := CollisionShape3D.new()
	var caixa_shape := BoxShape3D.new()
	caixa_shape.size = tam
	colisao.shape = caixa_shape
	colisao.position = pos
	pai.add_child(colisao)

func iluminar() -> void:
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color("#657778")
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("#fff0d6")
	ambiente.ambient_light_energy = 0.69
	var mundo := WorldEnvironment.new()
	mundo.environment = ambiente
	add_child(mundo)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-52,-34,0)
	sol.light_color = Color("#ffe0a2")
	sol.light_energy = 1.05
	add_child(sol)

func parede(eixo_x: bool, inicio: float, fim: float, fixa: float, tom: Color) -> void:
	var comprimento := fim-inicio
	var meio := (fim+inicio)*0.5
	var centro := Vector3(meio,0,fixa) if eixo_x else Vector3(fixa,0,meio)
	var base := Vector3(comprimento, ALTURA, 0.18) if eixo_x else Vector3(0.18,ALTURA,comprimento)
	caixa(centro+Vector3.UP*ALTURA*0.5,base,tom)
	for faixa in [[0.52,1.04, 0.03,MADEIRA],[1.06,0.075,0.08,OURO],[0.12,0.18,0.08,ESCURO],[4.32,0.16,0.12,MADEIRA],[4.43,0.075,0.17,OURO]]:
		var extra := float(faixa[2])
		var medida := Vector3(comprimento,float(faixa[1]),0.18+extra) if eixo_x else Vector3(0.18+extra,float(faixa[1]),comprimento)
		peca(centro+Vector3.UP*float(faixa[0]),medida,faixa[3])
	var n := maxi(1,roundi(comprimento / 1.35))
	for i in n:
		var d := inicio + comprimento*(i+0.5)/n
		var p := Vector3(d,0.54,fixa) if eixo_x else Vector3(fixa,0.54,d)
		peca(p,Vector3(0.07,0.89,0.23) if eixo_x else Vector3(0.23,0.89,0.07),OURO.darkened(0.25))

func erguer_mansao() -> void:
	caixa(Vector3(0,-0.12,3),Vector3(24,0.24,14),Color("#c9a77c"))
	caixa(Vector3(0,-0.12,-7),Vector3(8,0.24,6),VERDE)
	caixa(Vector3(0,4.58,3),Vector3(24,0.16,14),Color("#f7e6c7"))
	caixa(Vector3(0,4.58,-7),Vector3(8,0.16,6),Color("#c6afc6"))
	parede(true,-12,12,10,MARFIM)
	parede(false,-4,10,-12,VERDE)
	parede(false,-4,10,12,VINHO.lightened(0.35))
	parede(true,-12,-1.12,-4,VERDE)
	parede(true,1.12,12,-4,VERDE)
	parede(false,-10,-4,-4,Color("#988299"))
	parede(false,-10,-4,4,Color("#988299"))
	parede(true,-4,4,-10,Color("#988299"))
	# Duas passagens unem o saguão e o salão de jantar à galeria.
	parede(true,-12,-1.4,0,MARFIM)
	parede(true,1.4,7.8,0,MARFIM)
	parede(true,10.2,12,0,MARFIM)
	for x in [-5.0,5.0]:
		parede(false,0,3.9,x,VERDE if x < 0 else VINHO.lightened(0.35))
		parede(false,6.1,10,x,VERDE if x < 0 else VINHO.lightened(0.35))
		for z in [3.85,6.15]:
			caixa(Vector3(x,1.63,z),Vector3(0.36,3.26,0.16),MADEIRA)
		caixa(Vector3(x,3.87,5),Vector3(0.28,1.26,2.44),MADEIRA)
		caixa(Vector3(x,3.3,5),Vector3(0.34,0.12,2.44),OURO)
	for x in [0.0,9.0]:
		caixa(Vector3(x,3.91,0),Vector3(2.8,1.18,0.23),MADEIRA)
		caixa(Vector3(x,3.35,0),Vector3(2.8,0.08,0.29),OURO)
	# O vão sobre o batente é fechado para o jogador e vazado para a ninhada.
	caixa(Vector3(0,3.3,-4),Vector3(2.3,0.22,0.24),MADEIRA)
	caixa(Vector3(0,4.25,-4),Vector3(2.3,0.5,0.24),MADEIRA)
	for i in 8:
		peca(Vector3(-0.99+i*0.28,3.71,-4),Vector3(0.04,0.62,0.16),OURO)
	add_child(porta)
	var folha := MeshInstance3D.new()
	var painel := BoxMesh.new()
	painel.size = Vector3(2.24,3.2,0.2)
	painel.material = material(MADEIRA)
	folha.mesh = painel
	porta.position = Vector3(0,1.6,-4)
	porta.add_child(folha)
	colisor(porta,Vector3.ZERO,painel.size)
	placa_porta = legenda("QUARTO INTERDITADO", Vector3(0,2.05,-3.875),0,0.0048)
	for z in [-3.0,-1.0,1.0,3.0,5.0,7.0,9.0]:
		peca(Vector3(0,0.002,z),Vector3(23.8,0.004,0.025),MADEIRA.lightened(0.35))
	tapete(Vector3(0,0,5),Vector2(2.65,8.6),Color("#bc7054"))
	tapete(Vector3(0,0,-2),Vector2(20,1.55),Color("#487a75"))

func tapete(p: Vector3, tamanho: Vector2, cor: Color) -> void:
	peca(p+Vector3.UP*0.012,Vector3(tamanho.x,0.018,tamanho.y),OURO)
	peca(p+Vector3.UP*0.023,Vector3(tamanho.x-0.13,0.012,tamanho.y-0.13),ESCURO)
	peca(p+Vector3.UP*0.032,Vector3(tamanho.x-0.22,0.012,tamanho.y-0.22),cor)

func legenda(valor: String, p: Vector3, yaw: float, escala: float) -> Label3D:
	var l := Label3D.new()
	l.text = valor
	l.font_size = 32
	l.pixel_size = escala
	l.modulate = Color("#ffe3a5")
	l.outline_modulate = ESCURO
	l.outline_size = 5
	l.position = p
	l.rotation.y = yaw
	add_child(l)
	return l

func mesa(p: Vector3, largura: float, fundo: float, h: float) -> void:
	caixa(p+Vector3.UP*h,Vector3(largura,0.16,fundo),MADEIRA)
	for x in [-1.0,1.0]:
		for z in [-1.0,1.0]:
			caixa(p+Vector3(float(x)*(largura/2-0.14),h*0.5,float(z)*(fundo/2-0.14)),Vector3(0.17,h,0.17),ESCURO)

func quadro(x: float, y: float, z: float, largura: float) -> void:
	var p := Vector3(x,y,z)
	peca(p,Vector3(largura,1.43,0.08),ESCURO)
	peca(p+Vector3.BACK*0.05,Vector3(largura-0.08,1.35,0.06),OURO)
	peca(p+Vector3.BACK*0.09,Vector3(largura-0.19,1.22,0.04),Color("#395962"))
	peca(p+Vector3(0.28,0.22,0.13),Vector3(0.38,0.38,0.035),Color("#f3c97f"),"esfera")
	peca(p+Vector3(-0.2,-0.30,0.13),Vector3(largura*0.66,0.40,0.03),VERDE,"esfera")
	peca(p+Vector3(0.2,-0.37,0.16),Vector3(largura*0.60,0.37,0.03),Color("#ba8062"),"esfera")

func lustre(x: float,z: float) -> void:
	peca(Vector3(x,4.2,z),Vector3(0.05,0.6,0.05),OURO)
	peca(Vector3(x,3.82,z),Vector3(0.72,0.12,0.72),OURO,"cilindro")
	for i in 5:
		var a := i*TAU/5
		var p := Vector3(x+cos(a)*0.38,3.91,z+sin(a)*0.38)
		peca(p,Vector3(0.15,0.3,0.15),Color("#fff0b5"),"esfera")

func mobiliar() -> void:
	quadro(-2.9,2.3,0.16,1.90)
	quadro(3.1,2.27,0.16,1.38)
	for x in [-8.0,-5.8,5.8,8.0]:
		quadro(x,2.24,-3.84,1.65)
	for sala in [Vector2(0,4),Vector2(8.5,5),Vector2(-8.5,5)]:
		lustre(sala.x,sala.y)
	for x in [-3.7,0.0,3.7,8.5]:
		janela(x)
	for x in [-4.32,1.82,4.25]:
		aplique(x,0.2)
	# Arsenal: balcão acessível pela face sul, prateleiras de latas esmaltadas.
	mesa(Vector3(-9.5,0,3.2),3.2,1.15,0.98)
	caixa(Vector3(-9.5,0.49,3.2),Vector3(2.85,0.85,0.93),VERDE)
	for altura in [1.2,2.1,3.0]:
		caixa(Vector3(-9,altura,0.48),Vector3(4.65,0.11,0.68),MADEIRA)
		for i in 7:
			var p := Vector3(-10.85+i*0.56,altura+0.25,0.48)
			peca(p,Vector3(0.25,0.38,0.25),VERDE if i%2==0 else VINHO,"cilindro")
			peca(p+Vector3.UP*0.22,Vector3(0.20,0.07,0.20),OURO,"cilindro")
	legenda("ARSENAL",Vector3(-8.9,3.71,0.16),0,0.009)
	legenda("ARSENAL",Vector3(-4.78,3.75,5),PI/2,0.008)
	legenda("SALA DE JANTAR",Vector3(4.78,3.75,5),-PI/2,0.006)
	mesa(Vector3(8.65,0,5),2.65,3.8,1.05)
	peca(Vector3(8.65,1.143,5),Vector3(0.75,0.02,3.64),VINHO)
	for z in [3.7,5.0,6.3]:
		for x in [7.8,9.5]:
			peca(Vector3(x,1.15,z),Vector3(0.47,0.045,0.47),MARFIM,"cilindro")
	for x in [6.8,10.5]:
		for z in [3.85,6.0]:
			mesa(Vector3(x,0,z),0.59,0.62,0.51)
			caixa(Vector3(x+(-0.25 if x < 8 else 0.25),0.86,z),Vector3(0.12,0.62,0.58),VERDE)
	for x in [-3.9,3.9]:
		var p := Vector3(x,0.39,8.7)
		caixa(p,Vector3(0.67,0.78,0.67),OURO)
		peca(p+Vector3.UP*0.66,Vector3(0.98,1.1,0.98),VERDE,"esfera")
		peca(p+Vector3.UP*1.25,Vector3(0.65,0.78,0.65),VERDE.lightened(0.14),"esfera")

func aplique(x: float,z: float) -> void:
	peca(Vector3(x,2.4,z),Vector3(0.22,0.44,0.11),OURO)
	peca(Vector3(x,2.30,z+0.14),Vector3(0.07,0.07,0.3),ESCURO)
	peca(Vector3(x,2.54,z+0.25),Vector3(0.22,0.4,0.22),Color("#ffe7a5"),"esfera")
	peca(Vector3(x,2.32,z+0.25),Vector3(0.24,0.09,0.24),OURO,"cilindro")

func janela(x: float) -> void:
	# Vidros opacos pintados dão profundidade à fachada sem uma segunda cena.
	peca(Vector3(x,2.60,9.82),Vector3(2.22,2.66,0.16),MADEIRA)
	peca(Vector3(x,2.60,9.72),Vector3(2.04,2.46,0.05),Color("#607f93"))
	peca(Vector3(x-0.47,3.26,9.68),Vector3(0.42,0.42,0.03),Color("#ffdf9f"),"esfera")
	for i in 4:
		var px := x-0.74+i*0.47
		peca(Vector3(px,1.82,9.65),Vector3(0.62,0.62+(0.18 if i%2==0 else 0.0),0.1),Color("#38565c"),"esfera")
	for y in [1.76,2.58,3.40]:
		peca(Vector3(x,y,9.56),Vector3(2.1,0.055,0.08),MADEIRA)
	peca(Vector3(x,2.60,9.55),Vector3(0.075,2.50,0.08),MADEIRA)
	peca(Vector3(x,1.28,9.65),Vector3(2.45,0.15,0.45),OURO)
	for lado in [-1.0,1.0]:
		var s := float(lado)
		peca(Vector3(x+s*1.10,2.69,9.56),Vector3(0.30,2.64,0.14),VINHO)
		peca(Vector3(x+s*1.10,2.38,9.46),Vector3(0.31,0.11,0.08),OURO)

func fazer_portal() -> void:
	add_child(portal)
	portal.position = Vector3(0,2.0,-9.65)
	var aro := TorusMesh.new()
	aro.inner_radius = 1.13
	aro.outer_radius = 1.43
	aro.rings = 32
	aro.ring_segments = 8
	var luz := StandardMaterial3D.new()
	luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.albedo_color = Color("#b785ff")
	aro.material = luz
	var moldura := MeshInstance3D.new()
	moldura.mesh = aro
	moldura.rotation.x = PI/2
	portal.add_child(moldura)
	for i in 5:
		var disco := SphereMesh.new()
		disco.radial_segments = 24
		disco.rings = 8
		var tinta: StandardMaterial3D = luz.duplicate()
		tinta.albedo_color = Color("#b88aed").lerp(Color("#2a163a"),float(i+1)/5)
		disco.material = tinta
		var face := MeshInstance3D.new()
		face.mesh = disco
		face.scale = Vector3(2.48-i*0.40,2.48-i*0.40,0.1)
		face.position = Vector3(0.065*sin(i),0.055*cos(i),i*0.04)
		portal.add_child(face)
	add_child(lampada)
	lampada.position = Vector3(0,3.72,-3.6)
	lampada.light_color = Color("#bb7aff")
	lampada.omni_range = 4.7

func abrir_quarto() -> void:
	if passagem_livre:
		return
	passagem_livre = true
	porta.hide()
	porta.collision_layer = 0
	placa_porta.hide()
	proxima_leva = 0.05

func utilizar(pontos: Array[Vector3], normais: Array[Vector3], patrulha: int, rapidez: float) -> void:
	var limite := enxame_config.limite_quarto_aberto if passagem_livre else enxame_config.limite_inicial
	if vivas >= limite:
		return
	var inseto: Barata = null
	for existente in enxame:
		if not existente.viva:
			inseto = existente
			break
	if inseto == null:
		inseto = Barata.new()
		enxame.append(inseto)
		add_child(inseto)
		inseto.abatida.connect(_ao_abater)
	inseto.nascer(pontos,normais,patrulha,rapidez)
	vivas += 1

func _ao_abater() -> void:
	vivas -= 1
	barata_eliminada.emit()

func apresentar_alvos() -> void:
	utilizar([Vector3(0,0.10,4.90),Vector3(0.24,0.10,4.92)], [Vector3.UP,Vector3.UP],0,0.16)
	utilizar([Vector3(-2.75,3.1,0.20),Vector3(-2.08,3.28,0.20)], [Vector3.BACK,Vector3.BACK],0,0.34)
	for i in 5:
		var z := 3.3+i*0.66
		utilizar([Vector3(8.38,0.075,z),Vector3(8.88,0.075,z+0.18)], [Vector3.UP,Vector3.UP],0,0.47)
	for i in 3:
		var x := 2.3+i*2.3
		utilizar([Vector3(x,4.43,-2.3),Vector3(x+1.4,4.43,-1.75)], [Vector3.DOWN,Vector3.DOWN],0,0.64)

func nascer_do_portal() -> void:
	var lateral := randf_range(-0.62,0.62)
	# A casca aparece dentro do portal e sobe pela parede até o teto.
	var p: Array[Vector3] = [
		Vector3(lateral,2,-9.68),Vector3(lateral,3.92,-9.82),
		Vector3(lateral,4.43,-9.82),Vector3(lateral,4.43,-9.45)]
	var n: Array[Vector3] = [Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.DOWN]
	var volta := 0
	if passagem_livre and randf() < 0.68:
		var lado := -1.0 if randf()<0.5 else 1.0
		var borda := lado*3.8
		p.append_array([Vector3(borda-lado*0.22,4.43,-7.5),Vector3(borda,4.32,-7.4),
			Vector3(borda,3.07,-7.4),Vector3(borda,0.22,-6.48),
			Vector3(borda-lado*0.16,0.075,-6.45),Vector3(lateral,0.075,-7.25)])
		var parede_lateral := Vector3.LEFT*lado
		n.append_array([Vector3.DOWN,parede_lateral,parede_lateral,parede_lateral,Vector3.UP,Vector3.UP])
		volta = 4
	else:
		# Desce pela face interna do batente, cruza a grelha e reaparece no corredor.
		p.append_array([Vector3(lateral,4.43,-4.44),Vector3(lateral,4.34,-4.2),
			Vector3(lateral,3.79,-4.2),Vector3(lateral,3.79,-3.79),
			Vector3(1.55+lateral*0.3,3.72,-3.80)])
		n.append_array([Vector3.DOWN,Vector3.FORWARD,Vector3.FORWARD,Vector3.UP,Vector3.BACK])
		var tipo := randi_range(0,3)
		if tipo == 0:
			var destino := randf_range(3.0,9.0)
			p.append_array([Vector3(2.1,4.29,-3.80),Vector3(2.2,4.43,-3.62),
				Vector3(destino,4.43,-2.8),Vector3(destino+0.8,4.43,-1.35)])
			n.append_array([Vector3.BACK,Vector3.DOWN,Vector3.DOWN,Vector3.DOWN])
			volta = 9
		else:
			p.append_array([Vector3(1.85,0.28,-3.80),Vector3(1.8,0.075,-3.57),Vector3(lateral,0.075,-2.0)])
			n.append_array([Vector3.BACK,Vector3.UP,Vector3.UP])
			match tipo:
				1:
					var final_x := randf_range(-3.75,-2.0)
					p.append_array([Vector3(lateral,0.075,1.0),Vector3(final_x,0.075,0.38),
						Vector3(final_x,0.28,0.20),Vector3(final_x,1.32,0.20),Vector3(final_x,2.67,0.38)])
					n.append_array([Vector3.UP,Vector3.UP,Vector3.BACK,Vector3.BACK,Vector3.BACK])
				2:
					var janta := randf_range(7.85,9.35)
					p.append_array([Vector3(janta,0.075,-1.75),Vector3(janta,0.075,2.7),
						Vector3(janta,0.075,4.8),Vector3(janta,0.075,6.1)])
					n.append_array([Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP])
				3:
					var deslocamento := randf_range(-0.45,0.45)
					p.append_array([Vector3(lateral,0.075,1.3),Vector3(lateral+1.35,0.075,3.5),
						Vector3(-1.7,0.075,5+deslocamento),Vector3(-6.8,0.075,5+deslocamento)])
					n.append_array([Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP])
			volta = 12
	utilizar(p,n,volta,randf_range(0.92,1.58))

func _physics_process(delta: float) -> void:
	if not is_instance_valid(jogador):
		jogador = get_tree().get_first_node_in_group("jogador") as Node3D
	var origem: Vector3 = jogador.global_position if is_instance_valid(jogador) else $Inicio.global_position
	passo_distante += delta
	for inseto in enxame:
		if not inseto.viva:
			continue
		if inseto.position.distance_squared_to(origem) <= 81.0:
			inseto.avancar(delta, origem)
		elif passo_distante >= 0.09:
			inseto.avancar(passo_distante, origem)
	if passo_distante >= 0.09:
		passo_distante = 0.0
	proxima_leva -= delta
	if proxima_leva <= 0.0:
		var limite := enxame_config.limite_quarto_aberto if passagem_livre else enxame_config.limite_inicial
		var quantidade := enxame_config.tamanho_leva_quarto_aberto if passagem_livre else enxame_config.tamanho_leva_inicial
		for i in mini(quantidade,limite-vivas):
			nascer_do_portal()
		proxima_leva = enxame_config.intervalo_quarto_aberto if passagem_livre else enxame_config.intervalo_inicial
		batida = 1.0
	batida = move_toward(batida,0.0,delta*1.4)
	portal.scale = Vector3.ONE * (1.0+batida*0.055)
	lampada.light_energy = 0.8+batida*1.5
