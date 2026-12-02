extends RefCounted

const ORC := 2
const RIVAIS := ["Ladrão de capuz", "Cavaleiro de elmo frouxo", "Orc cobrador de pedágio"]
const Equilibrio = preload("res://game/taverna/equilibrio_duelo.gd")
const EQUILIBRIO_PADRAO = preload("res://game/taverna/equilibrio_duelo.tres")
const MELHORIAS := ["Óleo de palma", "Resina de ogro", "Bolsa encantada"]
const PRECO := [10, 25, 20]
const BONUS_OLEO := 4
const BONUS_RESINA := 6
const BONUS_BOLSA := 5

var arquivo := "user://taverna_progresso.cfg"
var equilibrio: Equilibrio = EQUILIBRIO_PADRAO
var moedas := 0
var vencidos := 0
var enfrentou_orc := false
var adquirido: Array[bool] = [false, false, false]

func carregar() -> void:
	var dados := ConfigFile.new()
	if arquivo.is_empty() or dados.load(arquivo) != OK:
		return
	moedas = maxi(0, int(dados.get_value("campanha", "moedas", 0)))
	vencidos = clampi(int(dados.get_value("campanha", "vencidos", 0)), 0, RIVAIS.size())
	enfrentou_orc = dados.get_value("campanha", "enfrentou_orc", vencidos > ORC) == true
	for i in MELHORIAS.size():
		adquirido[i] = dados.get_value("alquimia", str(i), false) == true

func salvar() -> Error:
	if arquivo.is_empty():
		return OK
	var dados := ConfigFile.new()
	dados.set_value("campanha", "moedas", moedas)
	dados.set_value("campanha", "vencidos", vencidos)
	dados.set_value("campanha", "enfrentou_orc", enfrentou_orc)
	for i in adquirido.size():
		dados.set_value("alquimia", str(i), adquirido[i])
	var erro := dados.save(arquivo + ".tmp")
	if erro != OK:
		return erro
	return DirAccess.rename_absolute(arquivo + ".tmp", arquivo)

func premio(rival: int) -> int:
	return equilibrio.desafiante(rival).premio + (BONUS_BOLSA if adquirido[2] else 0)

func dano_base() -> int:
	var base: int = equilibrio.dano_base_jogador
	if adquirido[1]:
		return base + BONUS_OLEO + BONUS_RESINA
	return base + BONUS_OLEO if adquirido[0] else base

func efeito(i: int) -> String:
	var base: int = equilibrio.dano_base_jogador
	match i:
		0:
			return "Dano base   %d → %d" % [base, base + BONUS_OLEO]
		1:
			return "Dano base   %d → %d" % [base + BONUS_OLEO, base + BONUS_OLEO + BONUS_RESINA]
		_:
			return "Moedas extras por vitória   0 → %d" % BONUS_BOLSA

func vencer(rival: int) -> void:
	moedas += premio(rival)
	vencidos = maxi(vencidos, rival + 1)

func impedimento(i: int) -> String:
	if adquirido[i]:
		return "Já adquirido"
	if i > 0 and not adquirido[0]:
		return "Requer Óleo de palma"
	if moedas < PRECO[i]:
		return "Faltam %d moedas" % (PRECO[i] - moedas)
	return ""

func comprar(i: int) -> bool:
	if not impedimento(i).is_empty():
		return false
	moedas -= PRECO[i]
	adquirido[i] = true
	return true
