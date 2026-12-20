extends SceneTree

# Gera os efeitos sonoros retrô (8-bit) do jogo em res://Audio/sfx/.
# Rodar pelo terminal, na pasta do projeto:
#   godot --headless --path . --script res://tools/gerar_sfx.gd
# Para trocar um som por um definitivo, basta substituir o .wav com o mesmo nome.

const RATE = 22050
const OUT_DIR = "res://Audio/sfx/"

var rng = RandomNumberGenerator.new()

func _initialize():
	rng.seed = 2024
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))

	for i in 3: save("sword_swing_%d" % (i + 1), sword_swing(i), 0.7)
	for i in 2: save("sword_hit_%d" % (i + 1), sword_hit(i), 0.85)
	save("player_hurt", player_hurt(), 0.8)
	save("player_death", player_death(), 0.85)
	for i in 3: save("goblin_death_%d" % (i + 1), goblin_death(i), 0.6)
	save("sheep_death", sheep_death(), 0.6)
	save("dynamite_fuse", dynamite_fuse(), 0.35)
	for i in 2: save("explosion_%d" % (i + 1), explosion(i), 0.95)
	for i in 2: save("house_hit_%d" % (i + 1), house_hit(i), 0.7)
	save("house_destroyed", house_destroyed(), 0.9)
	save("house_repaired", house_repaired(), 0.55)
	save("ritual_cast", ritual_cast(), 0.7)
	save("gold_pickup", gold_pickup(), 0.45)
	save("meat_pickup", meat_pickup(), 0.55)
	save("ui_click", ui_click(), 0.4)
	save("ui_confirm", ui_confirm(), 0.5)
	save("shield_up", shield_up(), 0.55)
	save("shield_hit", shield_hit(), 0.5)
	save("shield_break", shield_break(), 0.7)
	for i in 2: save("bow_shot_%d" % (i + 1), bow_shot(i), 0.55)
	save("arrow_rain", arrow_rain(), 0.6)
	save("chest_open", chest_open(), 0.65)
	save("item_equip", item_equip(), 0.5)
	save("dodge", dodge(), 0.5)
	save("invader_alert", invader_alert(), 0.8)
	save("invader_charge", invader_charge(), 0.7)
	save("invader_death", invader_death(), 0.9)
	save("boss_alert", boss_alert(), 0.85)
	save("boss_slam", boss_slam(), 0.9)
	save("boss_call", boss_call(), 0.75)
	save("boss_death", boss_death(), 0.95)
	save("crow_peck", crow_peck(), 0.5)
	save("robot_build", robot_build(), 0.6)
	save("robot_shot", robot_shot(), 0.45)
	save("angel_call", angel_call(), 0.6)
	save("angel_hit", angel_hit(), 0.45)
	save("smoke_bomb", smoke_bomb(), 0.6)
	save("oil_splash", oil_splash(), 0.55)
	save("oil_ignite", oil_ignite(), 0.65)
	save("seed_pickup", seed_pickup(), 0.5)
	save("plant", plant(), 0.55)
	save("harvest", harvest(), 0.55)
	save("cook", cook(), 0.5)
	save("eat", eat(), 0.55)
	quit()

#region SÍNTESE BÁSICA
func n_samples(seconds: float) -> int:
	return int(seconds * RATE)

func buffer(seconds: float) -> PackedFloat32Array:
	var b = PackedFloat32Array()
	b.resize(n_samples(seconds))
	return b

# Oscilador com frequência variando de f0 a f1 (curva exponencial)
func tone(seconds: float, f0: float, f1: float, wave: String, vibrato_hz := 0.0, vibrato_depth := 0.0, duty := 0.5) -> PackedFloat32Array:
	var b = buffer(seconds)
	var phase = 0.0
	var count = b.size()
	for i in count:
		var t = float(i) / count
		var f = f0 * pow(f1 / f0, t)
		if vibrato_hz > 0.0:
			f *= 1.0 + vibrato_depth * sin(TAU * vibrato_hz * i / RATE)
		phase = fmod(phase + f / RATE, 1.0)
		match wave:
			"square": b[i] = 1.0 if phase < duty else -1.0
			"saw": b[i] = phase * 2.0 - 1.0
			"triangle": b[i] = 4.0 * absf(phase - 0.5) - 1.0
			_: b[i] = sin(TAU * phase)
	return b

func noise(seconds: float) -> PackedFloat32Array:
	var b = buffer(seconds)
	for i in b.size():
		b[i] = rng.randf_range(-1.0, 1.0)
	return b

# Passa-baixa de um polo com corte variando de c0 a c1 (Hz)
func lowpass(b: PackedFloat32Array, c0: float, c1: float) -> PackedFloat32Array:
	var y = 0.0
	var count = b.size()
	for i in count:
		var cutoff = lerp(c0, c1, float(i) / count)
		var a = 1.0 - exp(-TAU * cutoff / RATE)
		y += a * (b[i] - y)
		b[i] = y
	return b

func highpass(b: PackedFloat32Array, cutoff: float) -> PackedFloat32Array:
	var low = lowpass(b.duplicate(), cutoff, cutoff)
	for i in b.size():
		b[i] -= low[i]
	return b

# Envelope: ataque linear e decaimento exponencial
func envelope(b: PackedFloat32Array, attack: float, decay_curve := 3.0) -> PackedFloat32Array:
	var count = b.size()
	var attack_n = max(1, n_samples(attack))
	for i in count:
		var g = 1.0
		if i < attack_n:
			g = float(i) / attack_n
		else:
			g = pow(1.0 - float(i - attack_n) / max(1, count - attack_n), decay_curve)
		b[i] *= g
	return b

func gain(b: PackedFloat32Array, g: float) -> PackedFloat32Array:
	for i in b.size():
		b[i] *= g
	return b

# Soma b em a a partir de "offset" segundos
func mix(a: PackedFloat32Array, b: PackedFloat32Array, offset := 0.0) -> PackedFloat32Array:
	var start = n_samples(offset)
	if a.size() < start + b.size():
		a.resize(start + b.size())
	for i in b.size():
		a[start + i] += b[i]
	return a

func concat(parts: Array) -> PackedFloat32Array:
	var out = PackedFloat32Array()
	for p in parts:
		out.append_array(p)
	return out

# Normaliza o pico, aplica fade curto nas pontas e salva em 16 bits
func save(file_name: String, b: PackedFloat32Array, peak: float):
	var max_abs = 0.0
	for v in b:
		max_abs = max(max_abs, absf(v))
	var scale = peak / max_abs if max_abs > 0.0 else 1.0
	var fade = n_samples(0.004)
	var data = PackedByteArray()
	data.resize(b.size() * 2)
	for i in b.size():
		var v = b[i] * scale
		if i < fade: v *= float(i) / fade
		if i > b.size() - fade: v *= float(b.size() - i) / fade
		data.encode_s16(i * 2, int(clamp(v, -1.0, 1.0) * 32767.0))
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	var path = ProjectSettings.globalize_path(OUT_DIR + file_name + ".wav")
	var err = wav.save_to_wav(path)
	print("%s %s (%.2fs)" % ["salvo" if err == OK else "ERRO", file_name, float(b.size()) / RATE])
#endregion

#region EFEITOS
func sword_swing(v: int) -> PackedFloat32Array:
	# Whoosh: ruído com filtro que abre e fecha
	var d = 0.17 + v * 0.03
	var b = noise(d)
	var count = b.size()
	var y = 0.0
	for i in count:
		var t = float(i) / count
		var cutoff = 300.0 + 3800.0 * sin(PI * t) * (0.8 + 0.15 * v)
		var a = 1.0 - exp(-TAU * cutoff / RATE)
		y += a * (b[i] - y)
		b[i] = y * sin(PI * t)
	return highpass(b, 250.0)

func sword_hit(v: int) -> PackedFloat32Array:
	# Estalo + baque grave
	var crack = envelope(highpass(noise(0.06), 1200.0), 0.001, 2.0)
	var thump = envelope(tone(0.14, 190.0 - v * 25.0, 55.0, "square", 0, 0, 0.35), 0.002, 2.5)
	return mix(gain(crack, 0.9), gain(thump, 0.7))

func player_hurt() -> PackedFloat32Array:
	var t = envelope(tone(0.22, 420.0, 140.0, "square", 30.0, 0.05), 0.003, 1.5)
	var n = envelope(lowpass(noise(0.08), 3000.0, 800.0), 0.001, 2.0)
	return mix(t, gain(n, 0.4))

func player_death() -> PackedFloat32Array:
	# Arpejo descendente + queda
	var notes = [440.0, 370.0, 311.0, 262.0, 196.0, 131.0]
	var parts = []
	for f in notes:
		parts.append(envelope(tone(0.11, f, f * 0.97, "square"), 0.002, 1.2))
	var b = concat(parts)
	var fall = envelope(lowpass(noise(0.35), 1500.0, 200.0), 0.005, 2.0)
	return mix(b, gain(fall, 0.5), 0.5)

func goblin_death(v: int) -> PackedFloat32Array:
	# Guincho agudo descendente com vibrato
	var start = [950.0, 1150.0, 820.0][v]
	return envelope(tone(0.26, start, start * 0.3, "square", 22.0 + v * 4.0, 0.08, 0.3), 0.003, 1.8)

func sheep_death() -> PackedFloat32Array:
	# "Béé": dente-de-serra com vibrato forte, filtrado
	var b = tone(0.45, 320.0, 260.0, "saw", 9.0, 0.12)
	b = lowpass(b, 1800.0, 900.0)
	return envelope(b, 0.03, 1.4)

func dynamite_fuse() -> PackedFloat32Array:
	# Chiado com estalinhos
	var b = highpass(noise(0.5), 3000.0)
	for i in b.size():
		if rng.randf() < 0.004:
			b[i] *= 6.0
	return envelope(b, 0.02, 0.8)

func explosion(v: int) -> PackedFloat32Array:
	var d = 0.7 + v * 0.15
	var n = envelope(lowpass(noise(d), 5000.0, 150.0), 0.002, 2.2)
	var boom = envelope(tone(d * 0.7, 90.0 - v * 15.0, 35.0, "sine"), 0.002, 1.8)
	return mix(n, gain(boom, 0.9))

func house_hit(v: int) -> PackedFloat32Array:
	# Batida em madeira
	var knock = envelope(tone(0.12, 240.0 - v * 40.0, 120.0, "triangle"), 0.001, 3.0)
	var click = envelope(lowpass(noise(0.03), 4000.0, 1500.0), 0.001, 2.0)
	return mix(knock, gain(click, 0.6))

func house_destroyed() -> PackedFloat32Array:
	# Várias tábuas quebrando + estrondo
	var b = envelope(lowpass(noise(1.0), 2500.0, 120.0), 0.01, 1.6)
	for k in 6:
		var crack = envelope(tone(0.1, rng.randf_range(160, 320), 80.0, "triangle"), 0.001, 3.0)
		b = mix(b, gain(crack, 0.8), k * 0.11 + rng.randf_range(0, 0.05))
	return b

func house_repaired() -> PackedFloat32Array:
	# Martelada + arpejo ascendente
	var hammer = envelope(tone(0.06, 900.0, 600.0, "square", 0, 0, 0.25), 0.001, 3.0)
	var notes = [523.0, 659.0, 784.0, 1047.0]
	var parts = []
	for f in notes:
		parts.append(envelope(tone(0.08, f, f, "square", 0, 0, 0.25), 0.002, 0.8))
	return mix(hammer, concat(parts), 0.08)

func ritual_cast() -> PackedFloat32Array:
	# Arpejo brilhante com "coral" (vozes levemente desafinadas)
	var b = buffer(0.95)
	var notes = [523.0, 659.0, 784.0, 1047.0, 1319.0]
	for k in notes.size():
		var f = notes[k]
		var voice = tone(0.6, f, f, "sine", 6.0, 0.006)
		voice = mix(voice, gain(tone(0.6, f * 1.006, f * 1.006, "triangle"), 0.5))
		b = mix(b, envelope(voice, 0.04, 1.5), k * 0.07)
	var shimmer = envelope(highpass(noise(0.9), 6000.0), 0.2, 1.5)
	return mix(b, gain(shimmer, 0.15))

func gold_pickup() -> PackedFloat32Array:
	# Moeda clássica: duas notas
	var a = envelope(tone(0.05, 988.0, 988.0, "square"), 0.001, 0.3)
	var b = envelope(tone(0.18, 1319.0, 1319.0, "square"), 0.001, 1.8)
	return concat([a, b])

func meat_pickup() -> PackedFloat32Array:
	var crunch = envelope(lowpass(noise(0.07), 3500.0, 1200.0), 0.001, 2.0)
	var heal = envelope(tone(0.22, 400.0, 900.0, "triangle", 12.0, 0.03), 0.01, 1.2)
	return mix(crunch, heal, 0.05)

func ui_click() -> PackedFloat32Array:
	return envelope(tone(0.035, 1300.0, 1100.0, "square", 0, 0, 0.25), 0.001, 2.0)

func shield_up() -> PackedFloat32Array:
	# Escudo ativado: brilho subindo com acorde
	var b = buffer(0.6)
	for k in 3:
		var f = [440.0, 554.0, 659.0][k]
		b = mix(b, envelope(tone(0.5, f, f * 2.0, "triangle", 7.0, 0.01), 0.02, 1.4), k * 0.05)
	var shimmer = envelope(highpass(noise(0.6), 5000.0), 0.15, 1.2)
	return mix(b, gain(shimmer, 0.2))

func shield_hit() -> PackedFloat32Array:
	# Escudo absorveu um golpe: "plim" de vidro
	var ping = envelope(tone(0.25, 1600.0, 1450.0, "sine"), 0.001, 2.5)
	var ping2 = envelope(tone(0.25, 2410.0, 2300.0, "sine"), 0.001, 3.0)
	return mix(ping, gain(ping2, 0.5))

func shield_break() -> PackedFloat32Array:
	# Escudo quebrou: vidro estilhaçando
	var b = envelope(highpass(noise(0.5), 2500.0), 0.001, 2.0)
	for k in 5:
		var f = rng.randf_range(1800.0, 3400.0)
		b = mix(b, gain(envelope(tone(0.12, f, f * 0.9, "sine"), 0.001, 3.0), 0.6), k * 0.04)
	return b

func bow_shot(v: int) -> PackedFloat32Array:
	# Corda do arco vibrando + flecha cortando o ar
	var corda = envelope(tone(0.12, 330.0 + v * 40.0, 150.0, "triangle", 45.0, 0.06), 0.001, 2.5)
	var vento = envelope(highpass(lowpass(noise(0.16), 5000.0, 1500.0), 700.0), 0.01, 2.0)
	return mix(corda, gain(vento, 0.8), 0.02)

func arrow_rain() -> PackedFloat32Array:
	# Várias flechas assobiando para baixo, em sequência
	var b = buffer(0.1)
	for k in 14:
		var vento = envelope(highpass(lowpass(noise(0.2), 6000.0, 900.0), 600.0), 0.04, 1.8)
		b = mix(b, gain(vento, rng.randf_range(0.4, 1.0)), k * 0.07)
		var baque = envelope(tone(0.05, 170.0, 80.0, "triangle"), 0.001, 2.0)
		b = mix(b, gain(baque, 0.5), k * 0.07 + 0.18)
	return b

func chest_open() -> PackedFloat32Array:
	# Trava soltando, dobradiça rangendo e brilho do tesouro
	var trava = envelope(lowpass(noise(0.06), 3000.0, 900.0), 0.001, 2.5)
	var rangido = envelope(tone(0.3, 180.0, 320.0, "square", 24.0, 0.08), 0.05, 1.2)
	var b = mix(trava, gain(lowpass(rangido, 1200.0, 1600.0), 0.4), 0.05)
	for k in 4:
		var f = [659.0, 831.0, 988.0, 1319.0][k]
		b = mix(b, gain(envelope(tone(0.4, f, f, "triangle"), 0.005, 2.0), 0.7), 0.3 + k * 0.07)
	return b

func item_equip() -> PackedFloat32Array:
	# Metal encaixando + duas notas de conquista
	var metal = envelope(highpass(noise(0.08), 3000.0), 0.001, 3.0)
	var b = mix(metal, envelope(tone(0.14, 784.0, 784.0, "triangle"), 0.003, 1.2), 0.03)
	return mix(b, envelope(tone(0.35, 1175.0, 1175.0, "triangle", 6.0, 0.01), 0.003, 1.6), 0.14)

func dodge() -> PackedFloat32Array:
	# Sopro curto do corpo girando e o toque no chão
	var sopro = envelope(highpass(lowpass(noise(0.24), 900.0, 3800.0), 350.0), 0.06, 1.6)
	return mix(sopro, gain(envelope(tone(0.07, 150.0, 70.0, "triangle"), 0.001, 2.0), 0.6), 0.2)

func invader_alert() -> PackedFloat32Array:
	# Trompa grave de guerra, dois toques
	var b = buffer(0.1)
	for k in 2:
		var dura = 0.45 + k * 0.45
		var trompa = mix(tone(dura, 82.0, 78.0, "square", 5.0, 0.02), gain(tone(dura, 123.0, 117.0, "triangle"), 0.8))
		b = mix(b, envelope(lowpass(trompa, 1400.0, 600.0), 0.05, 1.0), k * 0.5)
	return b

func invader_charge() -> PackedFloat32Array:
	# Rosnado subindo enquanto toma impulso
	var rosnado = envelope(lowpass(tone(0.7, 70.0, 190.0, "square", 28.0, 0.12), 700.0, 2200.0), 0.12, 0.7)
	return mix(rosnado, gain(envelope(lowpass(noise(0.7), 300.0, 1600.0), 0.3, 0.8), 0.4))

func invader_death() -> PackedFloat32Array:
	# Urro descendo e o corpo pesado caindo
	var urro = envelope(lowpass(tone(0.8, 240.0, 48.0, "square", 18.0, 0.1), 2400.0, 400.0), 0.01, 1.2)
	var queda = mix(envelope(tone(0.35, 90.0, 35.0, "triangle"), 0.001, 1.8), gain(envelope(lowpass(noise(0.3), 900.0, 150.0), 0.001, 2.0), 0.7))
	return mix(urro, queda, 0.6)

func boss_alert() -> PackedFloat32Array:
	# Tambores e trompas em três notas que sobem
	var b = buffer(0.1)
	var notas = [73.0, 87.0, 110.0]
	for k in 3:
		var dura = 0.4 if k < 2 else 1.1
		var trompa = mix(tone(dura, notas[k], notas[k] * 0.98, "square", 5.0, 0.02), gain(tone(dura, notas[k] * 1.5, notas[k] * 1.48, "square"), 0.6))
		b = mix(b, envelope(lowpass(trompa, 1800.0, 600.0), 0.03, 1.0), k * 0.4)
		b = mix(b, gain(envelope(tone(0.3, 110.0, 40.0, "triangle"), 0.001, 2.0), 1.2), k * 0.4)
	return b

func boss_slam() -> PackedFloat32Array:
	# Pancada no chão com estilhaços
	var baque = envelope(tone(0.5, 130.0, 28.0, "triangle"), 0.001, 1.6)
	return mix(baque, gain(envelope(lowpass(noise(0.45), 3200.0, 150.0), 0.001, 1.8), 0.8))

func boss_call() -> PackedFloat32Array:
	# Urro que sobe e desce
	var sobe = envelope(lowpass(tone(0.35, 90.0, 210.0, "square", 24.0, 0.1), 900.0, 2400.0), 0.05, 0.5)
	var desce = envelope(lowpass(tone(0.55, 210.0, 85.0, "square", 20.0, 0.12), 2400.0, 500.0), 0.01, 1.1)
	return mix(sobe, desce, 0.3)

func boss_death() -> PackedFloat32Array:
	# Urro longo, a queda e um acorde de vitória
	var b = envelope(lowpass(tone(1.0, 260.0, 40.0, "square", 16.0, 0.12), 2600.0, 350.0), 0.01, 1.0)
	b = mix(b, boss_slam(), 0.8)
	var acorde = [262.0, 330.0, 392.0, 523.0]
	for k in 4:
		b = mix(b, gain(envelope(tone(0.7 - k * 0.08, acorde[k], acorde[k], "square"), 0.005, 1.4), 0.3), 1.2 + k * 0.09)
	return b

func crow_peck() -> PackedFloat32Array:
	# Grasnado metálico curto e a bicada
	var grasnado = envelope(lowpass(tone(0.12, 720.0, 430.0, "square", 60.0, 0.12), 3200.0, 1800.0), 0.004, 1.2)
	return mix(grasnado, gain(envelope(tone(0.05, 1900.0, 900.0, "triangle"), 0.001, 2.0), 0.8), 0.07)

func robot_build() -> PackedFloat32Array:
	# Catraca apertando parafusos e o bipe de ligado
	var b = buffer(0.1)
	for k in 5:
		b = mix(b, envelope(highpass(noise(0.04), 1500.0), 0.001, 2.0), k * 0.07)
		b = mix(b, gain(envelope(tone(0.05, 320.0 + k * 50.0, 240.0, "square"), 0.001, 2.0), 0.5), k * 0.07)
	b = mix(b, gain(envelope(tone(0.09, 880.0, 880.0, "square"), 0.002, 0.8), 0.6), 0.42)
	return mix(b, gain(envelope(tone(0.2, 1320.0, 1320.0, "square"), 0.002, 1.4), 0.6), 0.52)

func robot_shot() -> PackedFloat32Array:
	return mix(envelope(tone(0.12, 980.0, 260.0, "square"), 0.001, 1.8), gain(envelope(highpass(noise(0.05), 1200.0), 0.001, 2.0), 0.4))

func seed_pickup() -> PackedFloat32Array:
	# Chacoalhar de sementes e duas notas curtas
	var b = gain(envelope(highpass(noise(0.12), 2500.0), 0.005, 2.5), 0.5)
	b = mix(b, envelope(tone(0.1, 880.0, 880.0, "triangle"), 0.002, 2.0), 0.02)
	return mix(b, envelope(tone(0.14, 1318.0, 1318.0, "triangle"), 0.002, 2.0), 0.09)

func plant() -> PackedFloat32Array:
	# Terra fofa e um toque de semente
	var b = envelope(lowpass(noise(0.22), 900.0, 300.0), 0.01, 2.5)
	return mix(b, gain(envelope(tone(0.12, 660.0, 520.0, "sine"), 0.002, 2.0), 0.6), 0.12)

func harvest() -> PackedFloat32Array:
	# Folhas arrancadas e notas subindo
	var b = gain(envelope(highpass(noise(0.18), 1500.0), 0.01, 2.0), 0.6)
	var notas = [523.0, 659.0, 784.0]
	for k in 3:
		b = mix(b, gain(envelope(tone(0.2, notas[k], notas[k], "triangle"), 0.002, 2.2), 0.7), 0.08 + k * 0.07)
	return b

func cook() -> PackedFloat32Array:
	# Panela borbulhando
	var b = gain(envelope(lowpass(noise(0.7), 600.0, 400.0), 0.1, 1.5), 0.35)
	for k in 7:
		var f = rng.randf_range(300.0, 700.0)
		b = mix(b, gain(envelope(tone(0.06, f, f * 1.8, "sine"), 0.002, 2.0), 0.6), 0.05 + k * 0.08)
	return b

func eat() -> PackedFloat32Array:
	# Duas mordidas e um "hmm" contente
	var b = envelope(lowpass(noise(0.08), 2200.0, 800.0), 0.002, 2.5)
	b = mix(b, envelope(lowpass(noise(0.08), 2000.0, 700.0), 0.002, 2.5), 0.16)
	return mix(b, gain(envelope(tone(0.3, 392.0, 523.0, "sine", 6.0, 0.01), 0.03, 1.5), 0.7), 0.32)

func angel_call() -> PackedFloat32Array:
	# Harpa subindo com eco de coro
	var b = buffer(0.1)
	var notas = [523.0, 659.0, 784.0, 1047.0, 1319.0]
	for k in 5:
		b = mix(b, gain(envelope(tone(0.45, notas[k], notas[k], "triangle", 6.0, 0.006), 0.003, 1.8), 0.7), k * 0.07)
	return mix(b, gain(envelope(tone(0.8, 523.0, 523.0, "sine", 5.0, 0.01), 0.2, 1.2), 0.5), 0.2)

func angel_hit() -> PackedFloat32Array:
	return mix(envelope(tone(0.16, 1568.0, 1568.0, "triangle"), 0.001, 2.0), gain(envelope(highpass(noise(0.05), 1500.0), 0.001, 2.0), 0.5))

func smoke_bomb() -> PackedFloat32Array:
	# Estouro abafado e o chiado da fumaça
	return mix(envelope(tone(0.15, 180.0, 60.0, "triangle"), 0.001, 1.6), gain(envelope(lowpass(noise(0.9), 3500.0, 500.0), 0.02, 1.8), 0.7), 0.03)

func oil_splash() -> PackedFloat32Array:
	# Vidro quebrando e o líquido
	var vidro = gain(envelope(highpass(noise(0.08), 2500.0), 0.001, 2.0), 0.8)
	return mix(vidro, envelope(lowpass(noise(0.3), 1400.0, 300.0), 0.01, 1.6), 0.04)

func oil_ignite() -> PackedFloat32Array:
	# O sopro do fogo acendendo
	return mix(envelope(lowpass(noise(0.7), 400.0, 2600.0), 0.15, 1.6), gain(envelope(tone(0.5, 70.0, 130.0, "triangle"), 0.08, 1.4), 0.6))

func ui_confirm() -> PackedFloat32Array:
	var a = envelope(tone(0.07, 660.0, 660.0, "square"), 0.002, 0.6)
	var b = envelope(tone(0.16, 990.0, 990.0, "square"), 0.002, 1.5)
	return concat([a, b])
#endregion
