extends Resource

const Desafiante = preload("res://game/taverna/atributos_desafiante.gd")

@export_group("Jogador")
@export_range(1, 9999, 1, "suffix:HP") var vida_jogador := 40
@export_range(1, 9999, 1) var dano_base_jogador := 10
@export_range(0, 100, 0.1, "suffix:%") var chance_critico_jogador := 15.0
@export_range(1, 10, 0.05, "suffix:×") var multiplicador_critico_jogador := 1.5

@export_group("Desafiantes")
@export var ladrao: Desafiante
@export var cavaleiro: Desafiante
@export var orc: Desafiante

func desafiante(i: int) -> Desafiante:
	var atributos: Desafiante = [ladrao, cavaleiro, orc][i]
	if atributos != null:
		return atributos
	var padrao := Desafiante.new()
	padrao.vida = [50, 90, 160][i]
	padrao.premio = [10, 20, 35][i]
	return padrao
