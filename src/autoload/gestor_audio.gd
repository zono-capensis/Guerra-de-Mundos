extends Node

## Autoload central de audio RTS: buses Master/Musica/SFX, pool 3D (10 voces), cooldowns y música dinámica.

signal configuracion_audio_cambiada()

const RUTA_CONFIG_AUDIO: String = "user://audio_settings.cfg"
const TAMANO_POOL_3D: int = 10
const TAMANO_POOL_UI: int = 4
const COOLDOWN_EVENTO_DEFECTO: float = 0.11

var volumen_musica: float = 0.65
var volumen_sfx: float = 0.85
var silenciado: bool = false

var _pool_ui: Array[AudioStreamPlayer] = []
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _indice_ui: int = 0
var _indice_3d: int = 0
var _ultimo_disparo_ms: Dictionary = {}
var _musica: MusicaDinamicaRTS = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_configurar_buses()
	_cargar_preferencias()
	_aplicar_volumenes_buses()
	_inicializar_pools()
	_musica = MusicaDinamicaRTS.new()
	_musica.name = "MusicaDinamicaRTS"
	add_child(_musica)
	_conectar_eventos_globales()
	get_tree().node_added.connect(_al_agregar_nodo_arbol)

func _exit_tree() -> void:
	if get_tree() != null and get_tree().node_added.is_connected(_al_agregar_nodo_arbol):
		get_tree().node_added.disconnect(_al_agregar_nodo_arbol)
	for p: AudioStreamPlayer in _pool_ui:
		if is_instance_valid(p): p.stop(); p.stream = null
	for p3: AudioStreamPlayer3D in _pool_3d:
		if is_instance_valid(p3): p3.stop(); p3.stream = null
	BancoSonidosRTS.limpiar_cache()

func reproducir_ui(nombre_sonido: String, cooldown_seg: float = 0.04) -> bool:
	if silenciado or volumen_sfx <= 0.001 or _pool_ui.is_empty(): return false
	if not _permitir_disparo("ui_" + nombre_sonido, cooldown_seg): return false
	var stream: AudioStream = BancoSonidosRTS.obtener_sonido(nombre_sonido)
	if stream == null: return false
	var player: AudioStreamPlayer = _obtener_reproductor_ui()
	player.stream = stream
	player.pitch_scale = randf_range(0.97, 1.03)
	if AudioServer.get_driver_name() != "Dummy": player.play()
	return true

func reproducir_3d(nombre_sonido: String, posicion_mundo: Vector3, cooldown_seg: float = COOLDOWN_EVENTO_DEFECTO) -> bool:
	if silenciado or volumen_sfx <= 0.001 or _pool_3d.is_empty(): return false
	if not _permitir_disparo("3d_" + nombre_sonido, clampf(cooldown_seg, 0.08, 0.15)): return false
	var stream: AudioStream = BancoSonidosRTS.obtener_sonido(nombre_sonido)
	if stream == null: return false
	var player: AudioStreamPlayer3D = _obtener_reproductor_3d()
	player.global_position = posicion_mundo
	player.stream = stream
	player.pitch_scale = randf_range(0.93, 1.07)
	if AudioServer.get_driver_name() != "Dummy": player.play()
	return true

func notificar_combate_activo(_posicion_mundo: Vector3 = Vector3.ZERO) -> void:
	if _musica != null: _musica.notificar_combate()

func restablecer_musica_paz() -> void:
	if _musica != null: _musica.restablecer_calma()

func establecer_volumen_musica(valor: float) -> void: volumen_musica = clampf(valor, 0.0, 1.0); _aplicar_y_guardar()
func establecer_volumen_sfx(valor: float) -> void: volumen_sfx = clampf(valor, 0.0, 1.0); _aplicar_y_guardar()
func establecer_silenciado(activo: bool) -> void: silenciado = activo; _aplicar_y_guardar()
func alternar_silencio() -> bool: establecer_silenciado(not silenciado); return silenciado
func obtener_tamano_pool_3d() -> int: return _pool_3d.size()
func obtener_musica_dinamica() -> MusicaDinamicaRTS: return _musica

func _aplicar_y_guardar() -> void:
	_aplicar_volumenes_buses()
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio", "volumen_musica", volumen_musica)
	cfg.set_value("audio", "volumen_sfx", volumen_sfx)
	cfg.set_value("audio", "silenciado", silenciado)
	cfg.save(RUTA_CONFIG_AUDIO)
	configuracion_audio_cambiada.emit()

func _configurar_buses() -> void:
	for nombre_bus: String in ["Musica", "SFX"]:
		if AudioServer.get_bus_index(nombre_bus) == -1:
			AudioServer.add_bus()
			var idx: int = AudioServer.get_bus_count() - 1
			AudioServer.set_bus_name(idx, nombre_bus)
			AudioServer.set_bus_send(idx, "Master")

func _aplicar_volumenes_buses() -> void:
	var i_m: int = AudioServer.get_bus_index("Master")
	var i_mu: int = AudioServer.get_bus_index("Musica")
	var i_s: int = AudioServer.get_bus_index("SFX")
	if i_m != -1: AudioServer.set_bus_mute(i_m, silenciado)
	if i_mu != -1:
		AudioServer.set_bus_mute(i_mu, silenciado or volumen_musica <= 0.001)
		AudioServer.set_bus_volume_db(i_mu, linear_to_db(maxf(volumen_musica, 0.0001)))
	if i_s != -1:
		AudioServer.set_bus_mute(i_s, silenciado or volumen_sfx <= 0.001)
		AudioServer.set_bus_volume_db(i_s, linear_to_db(maxf(volumen_sfx, 0.0001)))

func _inicializar_pools() -> void:
	for i: int in range(TAMANO_POOL_UI):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.name = "VozUI_%d" % i; p.bus = &"SFX"; p.volume_db = -3.0
		add_child(p); _pool_ui.append(p)
	for j: int in range(TAMANO_POOL_3D):
		var p3: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		p3.name = "Voz3D_%d" % j; p3.bus = &"SFX"
		p3.attenuation_model = AudioStreamPlayer3D.ATTENUATION_LOGARITHMIC
		p3.unit_size = 20.0; p3.max_distance = 135.0; p3.max_db = 2.0
		add_child(p3); _pool_3d.append(p3)

func _obtener_reproductor_ui() -> AudioStreamPlayer:
	for p: AudioStreamPlayer in _pool_ui:
		if not p.playing: return p
	var elegido: AudioStreamPlayer = _pool_ui[_indice_ui % _pool_ui.size()]
	_indice_ui = (_indice_ui + 1) % _pool_ui.size()
	return elegido

func _obtener_reproductor_3d() -> AudioStreamPlayer3D:
	for p: AudioStreamPlayer3D in _pool_3d:
		if not p.playing: return p
	var elegido: AudioStreamPlayer3D = _pool_3d[_indice_3d % _pool_3d.size()]
	_indice_3d = (_indice_3d + 1) % _pool_3d.size()
	return elegido

func _permitir_disparo(clave: String, cooldown_seg: float) -> bool:
	var ahora_ms: int = Time.get_ticks_msec()
	if ahora_ms - int(_ultimo_disparo_ms.get(clave, -100000)) < int(cooldown_seg * 1000.0):
		return false
	_ultimo_disparo_ms[clave] = ahora_ms
	return true

func _conectar_eventos_globales() -> void:
	if EventBus != null:
		EventBus.unidad_seleccionada.connect(func(ent: Node3D) -> void:
			reproducir_ui("ui_seleccion_edificio" if ent is StaticBody3D else "ui_seleccion_unidad", 0.08))
		EventBus.edificio_completado.connect(func(ed: Node3D, _d: DatosEdificio) -> void:
			if is_instance_valid(ed): reproducir_3d("edificio_completado", ed.global_position, 0.12))
		EventBus.entidad_muerta.connect(func(ent: Node3D) -> void:
			if is_instance_valid(ent): reproducir_3d("unidad_muerte", ent.global_position, 0.11))
		EventBus.edad_avanzada.connect(func(_n: int, _nom: String) -> void: reproducir_ui("avance_edad", 0.2))
		EventBus.partida_finalizada.connect(func(vic: bool) -> void:
			restablecer_musica_paz(); reproducir_ui("victoria" if vic else "derrota", 0.2))
		EventBus.modo_construccion_solicitado.connect(func(_d: DatosEdificio) -> void: reproducir_ui("ui_clic", 0.05))
		EventBus.rotar_construccion_solicitada.connect(func() -> void: reproducir_ui("ui_clic", 0.05))
		EventBus.modo_decreto_solicitado.connect(func() -> void: reproducir_ui("ui_clic", 0.05))
	if CommandBus != null:
		CommandBus.orden_mover_emitida.connect(func(o: OrdenMover) -> void:
			if o != null and o.emisor_id == 0: reproducir_ui("ui_orden_mover", 0.08))
		CommandBus.orden_atacar_emitida.connect(func(o: OrdenAtacar) -> void:
			if o != null and o.emisor_id == 0: reproducir_ui("ui_orden_atacar", 0.08))

func _al_agregar_nodo_arbol(nodo: Node) -> void:
	if nodo is Button and not nodo.has_meta("_audio_clic_conectado"):
		nodo.set_meta("_audio_clic_conectado", true)
		(nodo as Button).pressed.connect(func() -> void: reproducir_ui("ui_clic", 0.06))

func _cargar_preferencias() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(RUTA_CONFIG_AUDIO) != OK: return
	volumen_musica = clampf(float(cfg.get_value("audio", "volumen_musica", volumen_musica)), 0.0, 1.0)
	volumen_sfx = clampf(float(cfg.get_value("audio", "volumen_sfx", volumen_sfx)), 0.0, 1.0)
	silenciado = bool(cfg.get_value("audio", "silenciado", silenciado))
