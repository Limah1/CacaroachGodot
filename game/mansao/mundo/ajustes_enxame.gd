extends Resource

@export_group("Infestação inicial")
@export_range(1, 100) var limite_inicial := 22
@export_range(1, 20) var tamanho_leva_inicial := 2
@export_range(0.1, 10.0, 0.05, "suffix:s") var intervalo_inicial := 1.55

@export_group("Quarto aberto")
@export_range(1, 100) var limite_quarto_aberto := 40
@export_range(1, 20) var tamanho_leva_quarto_aberto := 4
@export_range(0.1, 10.0, 0.05, "suffix:s") var intervalo_quarto_aberto := 2.1
