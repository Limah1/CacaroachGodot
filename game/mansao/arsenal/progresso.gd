extends RefCounted

const Economia = preload("res://game/mansao/arsenal/economia.gd")
const PREFIXO := "user://mansao_chinelada_"
const ITENS := {
	"chinelo_1": "Chinelo", "chinelo_2": "Segundo chinelo",
	"spray_1": "Spray", "spray_2": "Segundo spray",
}
const REQUISITOS_ITEM := {
	"chinelo_1": "", "chinelo_2": "segundo_chinelo",
	"spray_1": "primeiro_spray", "spray_2": "segundo_spray",
}

var regras: Economia
var moedas := 0
var abates := 0
var quarto_aberto := false
var melhorias: Array = []
var maos: Array = ["", "chinelo_1"]
var reservas: Array = [0.0, 0.0]
var pendente := false
var aviso := ""
var _revisao := 0
var _slot_atual := -1
var _proteger_arquivos := false

func _init(config: Economia) -> void:
	regras = config

func capacidade() -> float:
	return regras.segundos_lata_economica if "lata_economica" in melhorias else regras.segundos_por_lata

func possui(item: String) -> bool:
	return ITENS.has(item) and (REQUISITOS_ITEM[item] == "" or REQUISITOS_ITEM[item] in melhorias)

func tipos_equipados() -> Array:
	var tipos: Array = []
	for item: String in maos:
		tipos.append(item.get_slice("_", 0))
	return tipos

func cargas_equipadas() -> Array:
	var cargas: Array = []
	for item: String in maos:
		cargas.append(reservas[indice_lata(item)] if item.begins_with("spray_") else 0.0)
	return cargas

func indice_lata(item: String) -> int:
	return 1 if item == "spray_2" else 0

func pode_comprar(id: String) -> bool:
	if not Economia.HABILIDADES.has(id) or id in melhorias or not regras.precos.has(id):
		return false
	var requisito: String = Economia.HABILIDADES[id][2]
	return (requisito.is_empty() or requisito in melhorias) and moedas >= regras.precos[id]

func comprar(id: String) -> bool:
	if not pode_comprar(id):
		return false
	moedas -= regras.precos[id]
	melhorias.append(id)
	if id == "lata_economica":
		reabastecer()
	for item: String in REQUISITOS_ITEM:
		if REQUISITOS_ITEM[item] == id:
			if item.begins_with("spray_"):
				reservas[indice_lata(item)] = capacidade()
			var livre := maos.find("")
			if livre >= 0:
				maos[livre] = item
	pendente = true
	return true

func equipar(mao: int, item: String) -> bool:
	if mao not in [0, 1] or (item != "" and not possui(item)):
		return false
	if item == maos[mao] or (item == "" and maos[1 - mao] == ""):
		return false
	if item != "" and maos[1 - mao] == item:
		maos[1 - mao] = maos[mao]
	maos[mao] = item
	pendente = true
	return true

func reabastecer() -> void:
	for i: int in range(2):
		if possui("spray_%d" % (i + 1)):
			reservas[i] = capacidade()
			pendente = true

func registrar_carga(mao: int, segundos: float) -> void:
	if mao not in [0, 1] or not is_finite(segundos):
		return
	var item: String = maos[mao]
	if item.begins_with("spray_"):
		var i := indice_lata(item)
		var restante := clampf(segundos, 0.0, reservas[i])
		if restante != reservas[i]:
			reservas[i] = restante
			pendente = true

func abater() -> void:
	abates += 1
	moedas += regras.moedas_por_abate
	quarto_aberto = quarto_aberto or abates >= regras.abates_para_abrir
	pendente = true

# Alternate snapshots so a failed write never replaces the last valid revision.
func gravar() -> void:
	if not pendente or _proteger_arquivos:
		return
	var proximo := 1 if _slot_atual == 0 else 0
	var destino := PREFIXO + str(proximo) + ".json"
	var temporario := destino + ".tmp"
	var dados := {
		"versao": 1, "revisao": _revisao + 1, "moedas": moedas, "abates": abates,
		"quarto_aberto": quarto_aberto, "melhorias": melhorias, "maos": maos, "reservas": reservas,
	}
	var arquivo := FileAccess.open(temporario, FileAccess.WRITE)
	if arquivo == null:
		aviso = "Falha ao salvar o progresso."
		return
	var escrito := arquivo.store_string(JSON.stringify(dados))
	arquivo.flush()
	var erro := arquivo.get_error()
	arquivo.close()
	if not escrito or erro != OK or DirAccess.rename_absolute(temporario, destino) != OK:
		aviso = "Falha ao salvar o progresso."
		return
	_revisao += 1
	_slot_atual = proximo
	pendente = false
	aviso = ""

func carregar() -> void:
	var encontrou_arquivo := false
	for slot: int in range(2):
		var caminho := PREFIXO + str(slot) + ".json"
		if not FileAccess.file_exists(caminho):
			continue
		encontrou_arquivo = true
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(caminho)) != OK or not json.data is Dictionary:
			continue
		var dados: Dictionary = json.data
		if not _valido(dados) or int(dados.revisao) <= _revisao:
			continue
		_slot_atual = slot
		_revisao = int(dados.revisao)
		moedas = int(dados.moedas)
		abates = int(dados.abates)
		melhorias = dados.melhorias.duplicate()
		maos = dados.maos.duplicate()
		reservas = [clampf(dados.reservas[0], 0.0, capacidade()), clampf(dados.reservas[1], 0.0, capacidade())]
		quarto_aberto = dados.quarto_aberto or abates >= regras.abates_para_abrir
	if encontrou_arquivo and _slot_atual < 0:
		_proteger_arquivos = true
		aviso = "Save ilegível. Progresso desta sessão apenas."

func _inteiro(valor: Variant) -> bool:
	if typeof(valor) not in [TYPE_INT, TYPE_FLOAT]:
		return false
	var n := float(valor)
	return is_finite(n) and n >= 0.0 and n <= 9007199254740990.0 and n == floor(n)

func _valido(d: Dictionary) -> bool:
	for campo: String in ["versao", "revisao", "moedas", "abates"]:
		if not _inteiro(d.get(campo)):
			return false
	if d.versao != 1 or d.revisao < 1 or typeof(d.get("quarto_aberto")) != TYPE_BOOL:
		return false
	for campo: String in ["melhorias", "maos", "reservas"]:
		if not d.get(campo) is Array:
			return false
	if d.maos.size() != 2 or d.reservas.size() != 2 or d.maos[0] == d.maos[1]:
		return false
	var vistos: Array = []
	for id: Variant in d.melhorias:
		if typeof(id) != TYPE_STRING or not Economia.HABILIDADES.has(id) or id in vistos:
			return false
		var requisito: String = Economia.HABILIDADES[id][2]
		if requisito != "" and requisito not in d.melhorias:
			return false
		vistos.append(id)
	for item: Variant in d.maos:
		if item == "":
			continue
		if typeof(item) != TYPE_STRING or not ITENS.has(item):
			return false
		if REQUISITOS_ITEM[item] != "" and REQUISITOS_ITEM[item] not in d.melhorias:
			return false
	for carga: Variant in d.reservas:
		if typeof(carga) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(carga)) or float(carga) < 0:
			return false
	return true
