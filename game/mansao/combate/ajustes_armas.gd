extends Resource

@export_group("Chinelada")
@export var alcance_golpe := 2.0
@export_range(1.0, 175.0) var arco_golpe := 45.0
@export_range(1.0, 175.0) var arco_sola_larga := 65.0
@export var intervalo_golpe := 0.34

@export_group("Arremesso")
@export var alcance_voo := 9.0
@export var alcance_pulso := 12.0
@export var velocidade_ida := 17.0
@export var velocidade_volta := 20.0
@export var fator_tempo_pulso := 0.8
@export var raio_chinelo := 0.13

@export_group("Spray")
@export var alcance_jato := 3.0
@export_range(1.0, 175.0) var abertura_jato := 30.0
@export_range(1.0, 175.0) var abertura_leque := 50.0
@export var tempo_para_abate := 0.35
