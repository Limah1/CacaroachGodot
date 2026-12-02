class_name CampaignProgress
extends RefCounted

const VERSION := 1
const SAVE_PATH := "user://campaign.json"
const KINDS := ["damage", "speed", "balls"]
const LIMITS := {"damage": 9000000000000000, "speed": 10, "balls": 19}

var coins: int = 0
var upgrades := {"damage": 0, "speed": 0, "balls": 0}
var phase: int = 0
var remaining: Dictionary = {}
var destroyed: int = 0
var earned: int = 0
var elapsed: float = 0.0

func damage() -> int:
	return 1 + upgrades.damage

func speed() -> float:
	return 300.0 + 30.0 * upgrades.speed

func ball_count() -> int:
	return 1 + upgrades.balls

func cost(kind: String) -> int:
	var base := {"damage": 10.0, "speed": 15.0, "balls": 50.0}
	var growth := {"damage": 1.5, "speed": 1.6, "balls": 2.0}
	if kind not in KINDS or upgrades[kind] >= LIMITS[kind]:
		return -1
	# shortcut: cap costs at the exact JSON integer range; revisit for a big-number economy.
	return int(ceil(minf(base[kind] * pow(growth[kind], upgrades[kind]), 9e15)))

func buy(kind: String) -> bool:
	var price := cost(kind)
	if price < 0 or coins < price:
		return false
	coins -= price
	upgrades[kind] += 1
	return true

func start_level(level: LevelData) -> void:
	remaining.clear()
	for i in level.blocks.size():
		remaining[str(i)] = level.blocks[i].health

func hit(index: int, amount: int, level: LevelData) -> bool:
	var key := str(index)
	if not remaining.has(key) or amount <= 0:
		return false
	remaining[key] = maxi(0, int(remaining[key]) - amount)
	if remaining[key] > 0:
		return false
	remaining.erase(key)
	var reward := level.blocks[index].reward
	coins += reward
	earned += reward
	destroyed += 1
	return true

func advance(campaign: CampaignData) -> void:
	if not remaining.is_empty() or phase >= campaign.levels.size():
		return
	phase += 1
	if phase < campaign.levels.size():
		start_level(campaign.levels[phase])

static func layout_id(campaign: CampaignData) -> String:
	var parts: Array = []
	for level in campaign.levels:
		var cells: Array = []
		for block in level.blocks:
			cells.append([block.cell.x, block.cell.y, block.health, block.reward])
		parts.append(cells)
	return JSON.stringify(parts).sha256_text()

func snapshot(campaign: CampaignData) -> Dictionary:
	return {"version": VERSION, "layout": layout_id(campaign), "coins": coins,
		"upgrades": upgrades.duplicate(), "phase": phase, "remaining": remaining.duplicate(),
		"destroyed": destroyed, "earned": earned, "elapsed": elapsed}

static func whole(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floor(float(value)) and value >= low and value <= high

func restore(value: Variant, campaign: CampaignData) -> String:
	if not value is Dictionary:
		return "Arquivo de progresso ilegível."
	if value.get("version") != VERSION or value.get("layout") != layout_id(campaign):
		return "O save pertence a outra versão da campanha."
	for field in ["coins", "destroyed", "earned"]:
		if not whole(value.get(field), 0, 9000000000000000):
			return "Estatísticas inválidas no save."
	if not whole(value.get("phase"), 0, campaign.levels.size()):
		return "Fase inválida no save."
	var saved_upgrades: Variant = value.get("upgrades")
	if not saved_upgrades is Dictionary:
		return "Upgrades ausentes."
	for kind in KINDS:
		if not whole(saved_upgrades.get(kind), 0, LIMITS[kind]):
			return "Upgrade inválido."
	var saved_remaining: Variant = value.get("remaining")
	if not saved_remaining is Dictionary:
		return "Blocos ausentes no save."
	var saved_phase := int(value.phase)
	if saved_phase == campaign.levels.size() and not saved_remaining.is_empty():
		return "Campanha concluída com blocos restantes."
	for key in saved_remaining:
		if not key is String or not key.is_valid_int():
			return "Identificador de bloco inválido."
		var index := int(key)
		if saved_phase >= campaign.levels.size() or index < 0 or index >= campaign.levels[saved_phase].blocks.size() or str(index) != key:
			return "Bloco desconhecido no save."
		if not whole(saved_remaining[key], 1, campaign.levels[saved_phase].blocks[index].health):
			return "Vida inválida no save."
	var seconds: Variant = value.get("elapsed")
	if not (seconds is float or seconds is int) or not is_finite(float(seconds)) or seconds < 0:
		return "Tempo inválido no save."
	coins = int(value.coins)
	phase = saved_phase
	remaining.clear()
	for key in saved_remaining:
		remaining[key] = int(saved_remaining[key])
	for kind in KINDS:
		upgrades[kind] = int(saved_upgrades[kind])
	destroyed = int(value.destroyed)
	earned = int(value.earned)
	elapsed = float(seconds)
	return ""

func save_to(campaign: CampaignData, path: String = SAVE_PATH) -> Error:
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(snapshot(campaign)))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		return error
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))
