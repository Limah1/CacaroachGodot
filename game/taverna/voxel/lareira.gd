extends Node3D

@onready var luz: OmniLight3D = $LuzDoFogo
@onready var energia_inicial := luz.light_energy

var chamas: Array[MeshInstance3D] = []
var alturas: Array[float] = []
var bases: Array[float] = []
var tempo := 0.0

func _ready() -> void:
	for chama: MeshInstance3D in $Chamas.get_children():
		chamas.append(chama)
		alturas.append(chama.scale.y)
		bases.append(chama.position.y - chama.scale.y * 0.5)

func _process(delta: float) -> void:
	tempo += delta
	for i in chamas.size():
		var chama := chamas[i]
		var oscilacao := sin(tempo * (7.0 + i * 0.28) + i * 1.8)
		var folego := sin(tempo * 3.2 + i * 0.84)
		var altura := alturas[i] * (1.0 + 0.27 * oscilacao + 0.14 * folego)
		chama.scale.y = altura
		chama.position.y = bases[i] + altura * 0.5
		chama.rotation.z = 0.17 * folego
	luz.light_energy = energia_inicial * (1.0 + 0.12 * sin(tempo * 7.3) + 0.07 * sin(tempo * 13.1))
