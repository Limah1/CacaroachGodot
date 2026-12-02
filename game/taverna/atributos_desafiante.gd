extends Resource

@export_range(1, 9999, 1, "suffix:HP") var vida := 50
@export_range(1, 9999, 1) var dano_base := 6
@export_range(0, 100, 0.1, "suffix:%") var chance_critico := 15.0
@export_range(1, 10, 0.05, "suffix:×") var multiplicador_critico := 1.5
@export_range(0, 99999, 1, "suffix:moedas") var premio := 10
