class_name MenuPrincipal
extends Control

## Pantalla inicial con Diorama 3D de KayKit, selector de bioma, Modo QA y sala flexible de 5 jugadores.

const MAPAS: Array[Dictionary] = [
	{"nombre": "Pradera", "ruta": "res://levels/mapa_prueba.tscn", "descripcion": "Pradera verde 260x260 m con 4 Asentamientos Neutrales y recursos abundantes."},
	{"nombre": "Paso Nevado", "ruta": "res://levels/mapa_paso_montana.tscn", "descripcion": "Tierras nórdicas nevadas con cordillera central, pasos helados y 4 Asentamientos."},
	{"nombre": "Oasis del Desierto", "ruta": "res://levels/mapa_valle_rio.tscn", "descripcion": "Desierto dorado con río oasis turquesa, dos puentes y 4 Asentamientos."},
]

@onready var _panel_titulo: PanelContainer = $PanelTituloIzq as PanelContainer
@onready var _panel_lan: PanelContainer = $PanelLanIzq as PanelContainer
@onready var _label_titulo_lan: Label = $PanelLanIzq/MargenLan/VBoxLan/TituloLan as Label
@onready var _panel_audio: PanelContainer = $PanelAudioIzq as PanelContainer
@onready var _label_titulo_audio: Label = $PanelAudioIzq/MargenAudio/VBoxAudio/TituloAudio as Label
@onready var _label_titulo: Label = $PanelTituloIzq/MargenTitulo/VBoxTitulo/Titulo as Label
@onready var _label_subtitulo: Label = $PanelTituloIzq/MargenTitulo/VBoxTitulo/Subtitulo as Label
@onready var _label_leyenda: Label = $PanelTituloIzq/MargenTitulo/VBoxTitulo/ResumenLeyenda as Label
@onready var _panel_config: PanelContainer = $PanelConfig as PanelContainer
@onready var _cont_mapas: HBoxContainer = $PanelConfig/MargenConfig/VBoxConfig/BotonesMapa as HBoxContainer
@onready var _label_desc_mapa: Label = $PanelConfig/MargenConfig/VBoxConfig/DescripcionMapa as Label
@onready var _panel_ranuras: PanelRanurasJugadores = $PanelConfig/MargenConfig/VBoxConfig/PanelRanuras as PanelRanurasJugadores
@onready var _boton_modo_prueba: Button = $PanelConfig/MargenConfig/VBoxConfig/FilaAcciones/BotonModoPrueba as Button
@onready var _boton_iniciar: Button = $PanelConfig/MargenConfig/VBoxConfig/FilaAcciones/BotonIniciar as Button

var _botones_mapa: Array[Button] = []
var _indice_mapa: int = 0


func _ready() -> void:
	get_tree().paused = false
	if GestorAudio != null:
		GestorAudio.restablecer_musica_paz()
	_aplicar_estilo_mitologico()
	_construir_botones_mapas()
	if _boton_modo_prueba != null:
		_boton_modo_prueba.pressed.connect(_al_alternar_modo_prueba)
	if _boton_iniciar != null:
		_boton_iniciar.pressed.connect(_al_iniciar_partida)
	if RedLAN != null:
		RedLAN.lobby_sincronizado.connect(_al_sincronizar_lobby)
	_refrescar_ui()


func _exit_tree() -> void:
	if RedLAN != null and RedLAN.lobby_sincronizado.is_connected(_al_sincronizar_lobby):
		RedLAN.lobby_sincronizado.disconnect(_al_sincronizar_lobby)


func _aplicar_estilo_mitologico() -> void:
	var marco_trans: StyleBoxFlat = TemaMitologico.crear_marco_piedra_bronce(3)
	marco_trans.bg_color = Color(0.11, 0.09, 0.08, 0.84)
	_panel_titulo.add_theme_stylebox_override("panel", marco_trans)
	if _panel_lan != null: _panel_lan.add_theme_stylebox_override("panel", marco_trans)
	if _label_titulo_lan != null: _label_titulo_lan.add_theme_color_override("font_color", TemaMitologico.COLOR_ORO_BRILLANTE)
	if _panel_audio != null:
		_panel_audio.add_theme_stylebox_override("panel", marco_trans)
	if _label_titulo_audio != null:
		_label_titulo_audio.add_theme_color_override("font_color", TemaMitologico.COLOR_ORO_BRILLANTE)
	_panel_config.add_theme_stylebox_override("panel", TemaMitologico.crear_marco_piedra_bronce(3))
	_label_titulo.add_theme_color_override("font_color", TemaMitologico.COLOR_ORO_BRILLANTE)
	_label_subtitulo.add_theme_color_override("font_color", TemaMitologico.COLOR_MARFIL)
	_label_leyenda.add_theme_color_override("font_color", Color(0.82, 0.78, 0.68))
	_label_desc_mapa.add_theme_color_override("font_color", Color(0.84, 0.88, 0.78))
	var estilo_batalla: StyleBoxFlat = TemaMitologico.crear_boton_casilla_aom("hover")
	estilo_batalla.bg_color = Color(0.54, 0.36, 0.10, 0.98)
	_boton_iniciar.add_theme_stylebox_override("normal", estilo_batalla)
	_boton_iniciar.add_theme_color_override("font_color", TemaMitologico.COLOR_ORO_BRILLANTE)


func _construir_botones_mapas() -> void:
	_botones_mapa.clear()
	for i: int in range(MAPAS.size()):
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(158.0, 48.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 14)
		btn.pressed.connect(func() -> void:
			_indice_mapa = i; _refrescar_ui()
			if RedLAN != null and RedLAN.modo_red == RedLAN.ModoRed.HOST: RedLAN.difundir_lobby_desde_host(_indice_mapa)
		)
		_cont_mapas.add_child(btn)
		_botones_mapa.append(btn)


func _refrescar_ui() -> void:
	var es_cliente: bool = RedLAN != null and RedLAN.modo_red == RedLAN.ModoRed.CLIENTE
	for i: int in range(_botones_mapa.size()):
		var activo: bool = i == _indice_mapa
		_botones_mapa[i].text = "%s%s" % [String(MAPAS[i]["nombre"]), " ✓" if activo else ""]
		_botones_mapa[i].disabled = es_cliente
		_botones_mapa[i].add_theme_stylebox_override("normal", TemaMitologico.crear_boton_casilla_aom("hover" if activo else "normal"))
		_botones_mapa[i].add_theme_color_override("font_color", TemaMitologico.COLOR_ORO_BRILLANTE if activo else TemaMitologico.COLOR_MARFIL)
	_label_desc_mapa.text = String(MAPAS[_indice_mapa]["descripcion"])
	var qa: bool = GameState != null and GameState.modo_prueba
	_boton_modo_prueba.text = "Modo QA (Ilimitado): %s" % ("ON" if qa else "OFF")
	_boton_modo_prueba.disabled = es_cliente
	_boton_modo_prueba.add_theme_stylebox_override("normal", TemaMitologico.crear_boton_casilla_aom("hover" if qa else "normal"))
	_boton_modo_prueba.add_theme_color_override("font_color", TemaMitologico.COLOR_ORO_BRILLANTE if qa else TemaMitologico.COLOR_MARFIL)
	_boton_iniciar.disabled = es_cliente
	_boton_iniciar.text = "Esperando al Anfitrión..." if es_cliente else "¡A LA BATALLA!"
	if _panel_ranuras != null:
		_panel_ranuras.refrescar()


func _al_sincronizar_lobby() -> void:
	if RedLAN != null and RedLAN.modo_red == RedLAN.ModoRed.CLIENTE:
		_indice_mapa = clampi(RedLAN.indice_mapa_lobby, 0, MAPAS.size() - 1)
	_refrescar_ui()


func _al_alternar_modo_prueba() -> void:
	if GameState != null:
		GameState.establecer_modo_prueba(not GameState.modo_prueba)
		if RedLAN != null and RedLAN.modo_red == RedLAN.ModoRed.HOST:
			RedLAN.difundir_lobby_desde_host(_indice_mapa, GameState.modo_prueba)
	_refrescar_ui()


func _al_iniciar_partida() -> void:
	var ruta: String = String(MAPAS[_indice_mapa]["ruta"])
	if RedLAN != null and RedLAN.modo_red == RedLAN.ModoRed.HOST:
		if GameState != null and GameState.obtener_jugadores_activos().size() < 2:
			GameState.configurar_ranura(1, GameState.ControlRanura.IA_NORMAL, 2, 1)
		RedLAN.iniciar_partida_lan(ruta)
		return
	if GameState != null:
		var activos: Array[int] = GameState.obtener_jugadores_activos()
		if activos.size() < 2:
			GameState.configurar_ranura(1, GameState.ControlRanura.IA_NORMAL, 2, 1)
		if CivilizacionManager != null:
			var civs: Array[DatosCivilizacion] = CivilizacionManager.obtener_todas_civilizaciones()
			for id_j: int in GameState.obtener_jugadores_activos():
				var c_idx: int = clampi(int(GameState.obtener_ranura(id_j)["civ"]), 0, maxi(civs.size() - 1, 0))
				if not civs.is_empty():
					CivilizacionManager.establecer_civilizacion(id_j, civs[c_idx])
			CivilizacionManager.civilizacion_preseleccionada = true
	if GameState != null: GameState.iniciar_partida_en_mapa(ruta)
	else: get_tree().change_scene_to_file(ruta)
