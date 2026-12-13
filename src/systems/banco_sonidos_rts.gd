class_name BancoSonidosRTS
extends RefCounted

## Cargador y sintetizador cacheado de efectos 22050 Hz / 16-bit con envolvente ADSR limpia.

const FRECUENCIA_MUESTREO: int = 22050
const CARPETA_SFX: String = "res://assets/audio/sfx/"
const CARPETA_MUSICA: String = "res://assets/audio/music/"

static var _cache: Dictionary = {}


static func obtener_sonido(nombre_evento: String) -> AudioStream:
	if _cache.has(nombre_evento):
		return _cache[nombre_evento] as AudioStream
	var cargado: AudioStream = _cargar_archivo_externo(nombre_evento)
	if cargado != null:
		_cache[nombre_evento] = cargado
		return cargado
	var sintetizado: AudioStreamWAV = _sintetizar_evento(nombre_evento)
	_cache[nombre_evento] = sintetizado
	return sintetizado


static func limpiar_cache() -> void:
	_cache.clear()


static func _cargar_archivo_externo(nombre: String) -> AudioStream:
	for carpeta: String in [CARPETA_SFX, CARPETA_MUSICA]:
		for ext: String in [".ogg", ".wav"]:
			var ruta: String = "%s%s%s" % [carpeta, nombre, ext]
			if ResourceLoader.exists(ruta):
				var recurso: Resource = load(ruta)
				if recurso is AudioStream:
					return recurso as AudioStream
	return null


static func _sintetizar_evento(nombre: String) -> AudioStreamWAV:
	match nombre:
		"ui_clic": return _gen_barrido(0.065, 620.0, 310.0, 0.22, 0, 0.42, 0.003, 0.03, 0.15, 0.025)
		"ui_seleccion_unidad": return _gen_acorde(0.14, PackedFloat32Array([523.25, 659.25]), 0.035, 0.36, 0.25)
		"ui_seleccion_edificio": return _gen_acorde(0.22, PackedFloat32Array([164.81, 246.94, 329.63]), 0.0, 0.42, 0.30)
		"ui_orden_mover": return _gen_acorde(0.13, PackedFloat32Array([440.0, 587.33]), 0.03, 0.34, 0.20)
		"ui_orden_atacar": return _gen_acorde(0.17, PackedFloat32Array([329.63, 493.88, 659.25]), 0.025, 0.40, 0.55)
		"ui_error_recursos": return _gen_barrido(0.22, 165.0, 118.0, 0.05, 2, 0.44, 0.008, 0.06, 0.45, 0.07)
		"avance_edad": return _gen_acorde(0.76, PackedFloat32Array([293.66, 369.99, 440.0, 587.33]), 0.075, 0.46, 0.50)
		"victoria": return _gen_acorde(0.88, PackedFloat32Array([261.63, 329.63, 392.0, 523.25, 659.25]), 0.08, 0.48, 0.45)
		"derrota": return _gen_acorde(0.80, PackedFloat32Array([293.66, 261.63, 220.0, 146.83]), 0.11, 0.46, 0.38)
		"talar_madera": return _gen_barrido(0.11, 270.0, 108.0, 0.36, 1, 0.52, 0.003, 0.04, 0.14, 0.04)
		"picar_oro": return _gen_metalico(0.18, PackedFloat32Array([1940.0, 2810.0, 3690.0]), 0.0, 0.18, 0.42)
		"recolectar_comida": return _gen_barrido(0.12, 340.0, 195.0, 0.42, 0, 0.32, 0.008, 0.04, 0.20, 0.04)
		"construir_martillo": return _gen_metalico(0.13, PackedFloat32Array([220.0, 580.0, 960.0]), 0.0, 0.32, 0.48)
		"edificio_completado": return _gen_acorde(0.42, PackedFloat32Array([261.63, 329.63, 392.0, 523.25]), 0.035, 0.45, 0.35)
		"comercio_oro": return _gen_metalico(0.28, PackedFloat32Array([2280.0, 2940.0, 3520.0]), 0.065, 0.06, 0.40)
		"espada_choque": return _gen_metalico(0.17, PackedFloat32Array([1480.0, 2190.0, 3140.0]), 0.0, 0.38, 0.46)
		"flecha_disparo": return _gen_barrido(0.14, 1380.0, 410.0, 0.52, 0, 0.38, 0.004, 0.05, 0.18, 0.05)
		"catapulta_lanzamiento": return _gen_barrido(0.30, 185.0, 62.0, 0.36, 1, 0.56, 0.015, 0.09, 0.32, 0.10)
		"impacto_edificio": return _gen_barrido(0.36, 120.0, 38.0, 0.58, 2, 0.60, 0.004, 0.12, 0.28, 0.14)
		"rugido_mitico": return _gen_barrido(0.44, 142.0, 74.0, 0.34, 2, 0.58, 0.035, 0.12, 0.55, 0.14)
		"unidad_muerte": return _gen_barrido(0.25, 295.0, 92.0, 0.22, 1, 0.44, 0.008, 0.08, 0.26, 0.09)
		_: return _gen_barrido(0.08, 480.0, 320.0, 0.10, 0, 0.34, 0.005, 0.03, 0.20, 0.03)


static func _gen_barrido(
	dur: float, f_ini: float, f_fin: float, mezcla_ruido: float, forma: int,
	amp: float, a: float, d: float, s: float, r: float
) -> AudioStreamWAV:
	var n: int = maxi(int(dur * float(FRECUENCIA_MUESTREO)), 64)
	var muestras: PackedFloat32Array = PackedFloat32Array()
	muestras.resize(n)
	var fase: float = 0.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(int(f_ini * 10.0) + int(f_fin * 100.0) + forma)
	for i: int in range(n):
		var t: float = float(i) / float(FRECUENCIA_MUESTREO)
		fase += TAU * lerpf(f_ini, f_fin, float(i) / float(n)) / float(FRECUENCIA_MUESTREO)
		var onda: float = _evaluar_forma(fase, forma)
		var env: float = _env_adsr(t, dur, a, d, s, r)
		muestras[i] = clampf(((1.0 - mezcla_ruido) * onda + mezcla_ruido * rng.randf_range(-1.0, 1.0)) * env * amp, -0.98, 0.98)
	return _empacar_wav(muestras)


static func _gen_acorde(dur: float, notas: PackedFloat32Array, escalon: float, amp: float, brillo: float) -> AudioStreamWAV:
	var n: int = maxi(int(dur * float(FRECUENCIA_MUESTREO)), 64)
	var muestras: PackedFloat32Array = PackedFloat32Array()
	muestras.resize(n)
	var inv_notas: float = 1.0 / maxf(float(notas.size()), 1.0)
	for i: int in range(n):
		var t: float = float(i) / float(FRECUENCIA_MUESTREO)
		var suma: float = 0.0
		for k: int in range(notas.size()):
			var t_n: float = t - float(k) * escalon
			if t_n < 0.0: continue
			var dur_n: float = maxf(dur - float(k) * escalon, 0.05)
			var f: float = notas[k]
			var env: float = _env_adsr(t_n, dur_n, 0.012, 0.08, 0.55, minf(0.18, dur_n * 0.45))
			suma += (sin(TAU * f * t_n) + brillo * 0.42 * sin(TAU * f * 2.0 * t_n) + brillo * 0.16 * sin(TAU * f * 3.0 * t_n)) * env
		muestras[i] = clampf(suma * inv_notas * amp * 1.35, -0.98, 0.98)
	return _empacar_wav(muestras)


static func _gen_metalico(dur: float, parciales: PackedFloat32Array, escalon: float, mezcla_ruido: float, amp: float) -> AudioStreamWAV:
	var n: int = maxi(int(dur * float(FRECUENCIA_MUESTREO)), 64)
	var muestras: PackedFloat32Array = PackedFloat32Array()
	muestras.resize(n)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(int(parciales[0]) + n)
	var inv_p: float = 1.0 / maxf(float(parciales.size()), 1.0)
	for i: int in range(n):
		var t: float = float(i) / float(FRECUENCIA_MUESTREO)
		var suma: float = 0.0
		for k: int in range(parciales.size()):
			var t_p: float = t - float(k) * escalon
			if t_p < 0.0: continue
			suma += sin(TAU * parciales[k] * t_p) * exp(-t_p * (14.0 + float(k) * 4.0)) * clampf(t_p / 0.004, 0.0, 1.0)
		var ruido: float = rng.randf_range(-1.0, 1.0) * exp(-t * 28.0)
		var cola: float = _env_adsr(t, dur, 0.002, 0.03, 0.85, 0.04)
		muestras[i] = clampf(((1.0 - mezcla_ruido) * suma * inv_p * 1.6 + mezcla_ruido * ruido) * cola * amp, -0.98, 0.98)
	return _empacar_wav(muestras)


static func _evaluar_forma(fase: float, forma: int) -> float:
	if forma == 1:
		return 2.0 * absf(2.0 * (fase / TAU - floor(fase / TAU + 0.5))) - 1.0
	if forma == 2:
		return tanh(sin(fase) * 2.2 + 0.45 * sin(fase * 2.0))
	return sin(fase)


static func _env_adsr(t: float, dur: float, a: float, d: float, s: float, r: float) -> float:
	if t < 0.0 or t > dur: return 0.0
	var base: float = s
	if t < a: base = t / maxf(a, 0.001)
	elif t < a + d: base = lerpf(1.0, s, (t - a) / maxf(d, 0.001))
	var t_rel: float = dur - t
	if t_rel < r: base *= clampf(t_rel / maxf(r, 0.001), 0.0, 1.0)
	return clampf(base, 0.0, 1.0)


static func _empacar_wav(muestras: PackedFloat32Array) -> AudioStreamWAV:
	var n: int = muestras.size()
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(n * 2)
	for i: int in range(n):
		bytes.encode_s16(i * 2, clampi(int(round(muestras[i] * 32767.0)), -32768, 32767))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = FRECUENCIA_MUESTREO
	wav.stereo = false
	wav.data = bytes
	return wav
