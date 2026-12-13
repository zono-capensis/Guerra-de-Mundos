class_name MusicaDinamicaRTS
extends Node

## Banda sonora modal épica (paz / combate) con crossfade suave en bus "Musica".

const FRECUENCIA_MUSICA: int = 11025
const DURACION_PAZ: float = 8.0
const DURACION_COMBATE: float = 6.0
const TIEMPO_CALMA_COMBATE: float = 9.0
const DB_SILENCIO: float = -48.0
const DB_ACTIVO_PAZ: float = -7.0
const DB_ACTIVO_COMBATE: float = -5.5

static var _stream_paz: AudioStream = null
static var _stream_combate: AudioStream = null

var _player_paz: AudioStreamPlayer = null
var _player_combate: AudioStreamPlayer = null
var _mezcla_combate: float = 0.0
var _temporizador_combate: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _stream_paz == null:
		_stream_paz = _cargar_o_sintetizar("tema_paz", false)
	if _stream_combate == null:
		_stream_combate = _cargar_o_sintetizar("tema_combate", true)
	_player_paz = _crear_reproductor("MusicaPaz", _stream_paz)
	_player_combate = _crear_reproductor("MusicaCombate", _stream_combate)
	_actualizar_mezcla_db()
	if AudioServer.get_driver_name() != "Dummy":
		_player_paz.play()
		_player_combate.play()


func _exit_tree() -> void:
	for p: AudioStreamPlayer in [_player_paz, _player_combate]:
		if p != null and is_instance_valid(p):
			p.stop()
			p.stream = null
	_stream_paz = null
	_stream_combate = null


func _process(delta: float) -> void:
	if _temporizador_combate > 0.0:
		_temporizador_combate = maxf(_temporizador_combate - delta, 0.0)
	var objetivo: float = 1.0 if _temporizador_combate > 0.0 else 0.0
	var vel: float = 0.90 if objetivo > _mezcla_combate else 0.36
	var nueva: float = move_toward(_mezcla_combate, objetivo, delta * vel)
	if not is_equal_approx(nueva, _mezcla_combate):
		_mezcla_combate = nueva
		_actualizar_mezcla_db()


func notificar_combate() -> void: _temporizador_combate = TIEMPO_CALMA_COMBATE
func restablecer_calma() -> void: _temporizador_combate = 0.0
func obtener_mezcla_combate() -> float: return _mezcla_combate
func esta_en_combate() -> bool: return _temporizador_combate > 0.0 or _mezcla_combate > 0.15


func _crear_reproductor(nombre: String, stream: AudioStream) -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.name = nombre
	p.bus = &"Musica"
	p.stream = stream
	p.volume_db = DB_SILENCIO
	add_child(p)
	return p


func _actualizar_mezcla_db() -> void:
	if _player_paz != null:
		_player_paz.volume_db = DB_ACTIVO_PAZ + linear_to_db(clampf(1.0 - _mezcla_combate * 0.92, 0.001, 1.0))
	if _player_combate != null:
		_player_combate.volume_db = DB_SILENCIO if _mezcla_combate <= 0.01 else (DB_ACTIVO_COMBATE + linear_to_db(clampf(_mezcla_combate, 0.0005, 1.0)))


func _cargar_o_sintetizar(nombre: String, es_combate: bool) -> AudioStream:
	for ext: String in [".ogg", ".wav"]:
		var ruta: String = "res://assets/audio/music/%s%s" % [nombre, ext]
		if ResourceLoader.exists(ruta):
			var res: Resource = load(ruta)
			if res is AudioStream:
				return res as AudioStream
	return _sintetizar_combate() if es_combate else _sintetizar_paz()


func _sintetizar_paz() -> AudioStreamWAV:
	var n: int = int(DURACION_PAZ * float(FRECUENCIA_MUSICA))
	var arpegio: PackedFloat32Array = PackedFloat32Array([293.66, 349.23, 440.0, 523.25, 440.0, 392.0, 329.63, 349.23])
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(n * 2)
	for i: int in range(n):
		var t: float = float(i) / float(FRECUENCIA_MUSICA)
		var f_nota: float = arpegio[int(floor(t)) % arpegio.size()]
		var t_nota: float = fmod(t, 1.0)
		var lira: float = (sin(TAU * f_nota * t_nota) + 0.32 * sin(TAU * f_nota * 2.0 * t_nota)) * exp(-t_nota * 3.1) * clampf(t_nota / 0.02, 0.0, 1.0)
		var bordon: float = 0.55 * sin(TAU * 73.42 * t) + 0.35 * sin(TAU * 110.0 * t) + 0.20 * sin(TAU * 146.83 * t)
		var muestra: float = clampf((bordon * 0.24 * (0.72 + 0.28 * sin(TAU * t / DURACION_PAZ)) + lira * 0.28) * _env_bucle(i, n), -0.92, 0.92)
		bytes.encode_s16(i * 2, int(round(muestra * 32767.0)))
	return _construir_wav_bucle(bytes, n)


func _sintetizar_combate() -> AudioStreamWAV:
	var n: int = int(DURACION_COMBATE * float(FRECUENCIA_MUSICA))
	var bajos: PackedFloat32Array = PackedFloat32Array([146.83, 174.61, 164.81, 130.81])
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(n * 2)
	for i: int in range(n):
		var t: float = float(i) / float(FRECUENCIA_MUSICA)
		var pulso: float = fmod(t, 0.375)
		var es_fuerte: bool = fmod(t, 0.75) < 0.375
		var tambor: float = sin(TAU * maxf((92.0 if es_fuerte else 124.0) - pulso * 90.0, 42.0) * pulso) * exp(-pulso * (13.0 if es_fuerte else 18.0)) * (0.52 if es_fuerte else 0.30)
		var f_base: float = bajos[int(floor(t / 1.5)) % bajos.size()]
		var metal: float = tanh((sin(TAU * f_base * t) + 0.7 * sin(TAU * f_base * 1.5 * t) + 0.4 * sin(TAU * f_base * 2.0 * t)) * 1.25)
		var muestra: float = clampf((tambor + metal * 0.26 * (0.55 + 0.45 * exp(-fmod(t, 0.75) * 3.5))) * _env_bucle(i, n), -0.94, 0.94)
		bytes.encode_s16(i * 2, int(round(muestra * 32767.0)))
	return _construir_wav_bucle(bytes, n)


func _env_bucle(i: int, total: int) -> float:
	if i < 240: return float(i) / 240.0
	if i > total - 240: return float(total - i) / 240.0
	return 1.0


func _construir_wav_bucle(bytes: PackedByteArray, total_muestras: int) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = FRECUENCIA_MUSICA
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total_muestras
	wav.data = bytes
	return wav
