extends RefCounted

# Efeitos curtos, sintetizados uma vez. O som de névoa usa um loop contínuo.
static var banco := {}

static func obter(tipo: String) -> AudioStreamWAV:
	if banco.has(tipo):
		return banco[tipo] as AudioStreamWAV
	const TAXA := 22050
	var duracao := 0.12
	match tipo:
		"voo": duracao = 0.21
		"impacto": duracao = 0.14
		"spray": duracao = 0.47
	var amostras := int(duracao * TAXA)
	var pcm := PackedByteArray()
	pcm.resize(amostras * 2)
	var gerador := RandomNumberGenerator.new()
	gerador.seed = 486
	var suave := 0.0
	var anterior := 0.0
	for i in amostras:
		var t := float(i) / TAXA
		var frac := float(i) / amostras
		var ruido := gerador.randf_range(-1.0, 1.0)
		suave = lerpf(suave, ruido, 0.22)
		var amostra: float
		match tipo:
			"impacto":
				amostra = ruido * exp(-t * 99.0) * 0.72 + sin(TAU * (163.0 * t - 310.0 * t * t)) * exp(-t * 36.0) * 0.53
			"baque":
				amostra = suave * exp(-t * 45.0) * 0.55 + sin(TAU * 88.0 * t) * exp(-t * 48.0) * 0.48
			"voo":
				amostra = (suave * 0.90 + sin(TAU * (650.0 * t - 790.0 * t * t)) * 0.10) * sin(PI * frac)
			"encaixe":
				amostra = suave * exp(-t * 75.0) + sin(TAU * 465.0 * t) * exp(-t * 65.0) * 0.22
			"spray":
				amostra = (ruido - anterior) * 0.16 + suave * 0.18
			_:
				amostra = suave * sin(PI * frac) * 0.65
		anterior = ruido
		pcm.encode_s16(i * 2, int(clampf(amostra, -1.0, 1.0) * 27000.0))
	var som := AudioStreamWAV.new()
	som.format = AudioStreamWAV.FORMAT_16_BITS
	som.mix_rate = TAXA
	som.data = pcm
	if tipo == "spray":
		som.loop_mode = AudioStreamWAV.LOOP_FORWARD
		som.loop_end = amostras
	banco[tipo] = som
	return som
