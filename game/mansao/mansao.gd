extends Node3D

const DISTANCIA_BANCADA := 2.5

@onready var mundo = $Mundo
@onready var jogador = $Jogador
@onready var arsenal = $Arsenal
@onready var bancada: Marker3D = $Mundo/Bancada
@onready var pausa: CanvasLayer = $Pausa
@onready var continuar: Button = %Continuar
var perto_da_bancada := false


func _ready() -> void:
	get_window().title = "Mansão da Chinelada"
	jogador.global_transform = $Mundo/Inicio.global_transform
	jogador.mirar_inicio(jogador.to_global(Vector3(0.0, 0.25, -1.65)))
	mundo.barata_eliminada.connect(arsenal.registrar_abate)
	jogador.carga_alterada.connect(arsenal.registrar_carga)
	jogador.acertou.connect(arsenal.confirmar_acerto)
	arsenal.equipamento_alterado.connect(jogador.configurar)
	arsenal.quarto_liberado.connect(mundo.abrir_quarto)
	arsenal.bancada_alterada.connect(_ao_alternar_bancada)
	continuar.pressed.connect(_retomar)
	get_window().focus_exited.connect(_ao_perder_foco)
	arsenal.sincronizar()
	_aplicar_estado()


func _physics_process(_delta: float) -> void:
	if get_tree().paused:
		return
	var perto := _alcanca_bancada()
	if perto != perto_da_bancada:
		perto_da_bancada = perto
		arsenal.definir_perto_da_bancada(perto)


func _alcanca_bancada() -> bool:
	var origem: Vector3 = jogador.global_position + Vector3.UP * 1.3
	if origem.distance_squared_to(bancada.global_position) > DISTANCIA_BANCADA * DISTANCIA_BANCADA:
		return false
	var consulta := PhysicsRayQueryParameters3D.create(origem, bancada.global_position, 1)
	consulta.exclude = [jogador.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(consulta).is_empty()


func _input(evento: InputEvent) -> void:
	if not is_node_ready() or evento.is_echo():
		return
	if evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if arsenal.bancada_aberta:
			arsenal.fechar_bancada()
		elif pausa.visible:
			_retomar()
		else:
			_pausar()
	elif evento.is_action_pressed("mansao_interagir") and not pausa.visible:
		if perto_da_bancada or arsenal.bancada_aberta:
			get_viewport().set_input_as_handled()
			arsenal.alternar_bancada()


func _ao_perder_foco() -> void:
	if is_node_ready() and not arsenal.bancada_aberta:
		_pausar()


func _pausar() -> void:
	pausa.show()
	_aplicar_estado()
	continuar.grab_focus()


func _retomar() -> void:
	pausa.hide()
	_aplicar_estado()


func _ao_alternar_bancada(_aberta: bool) -> void:
	_aplicar_estado()


func _aplicar_estado() -> void:
	var bloqueado: bool = pausa.visible or arsenal.bancada_aberta
	get_tree().paused = bloqueado
	arsenal.visible = not pausa.visible
	jogador.definir_controle(not bloqueado)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if bloqueado else Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_inside_tree():
		get_tree().paused = false
