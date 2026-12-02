extends Resource

@export_range(1, 1000) var moedas_por_abate := 5
@export_range(1, 10000) var abates_para_abrir := 120
@export_range(0.1, 60.0, 0.1) var segundos_por_lata := 8.0
@export_range(0.1, 60.0, 0.1) var segundos_lata_economica := 12.0
@export var precos: Dictionary[String, int] = {
	"sola_larga": 30, "pulso_certeiro": 40, "ida_e_volta": 90,
	"primeiro_spray": 50, "bico_leque": 60, "lata_economica": 75,
	"segundo_chinelo": 100, "segundo_spray": 110,
}

const RAMOS := ["Chinelo", "Spray", "Duas mãos"]
const HABILIDADES := {
	"sola_larga": ["Sola larga", 0, "", "O arco da chinelada passa de 45° para 65°."],
	"pulso_certeiro": ["Pulso certeiro", 0, "", "O arremesso alcança 12 m e o tempo de volta cai 20%."],
	"ida_e_volta": ["Ida e volta", 0, "pulso_certeiro", "O chinelo também acerta baratas no caminho de volta."],
	"primeiro_spray": ["Primeiro spray", 1, "", "Uma lata reutilizável. O jato em cone alcança 3 m."],
	"bico_leque": ["Bico leque", 1, "primeiro_spray", "Amplia a abertura do jato de 30° para 50°."],
	"lata_economica": ["Lata econômica", 1, "primeiro_spray", ""],
	"segundo_chinelo": ["Segundo chinelo", 2, "pulso_certeiro", "Equipe um chinelo em cada mão e alterne os arremessos."],
	"segundo_spray": ["Segundo spray", 2, "primeiro_spray", "Equipe duas latas, cada uma com sua própria reserva."],
}
