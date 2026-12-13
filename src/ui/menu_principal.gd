class_name MenuPrincipal
extends Control

## Menú principal táctil/PC para configurar mapa, civilizaciones, dificultad IA y Modo Prueba.

const MAPAS: Array[Dictionary] = [
	{"nombre": "Llanura Clásica", "ruta": "res://levels/mapa_prueba.tscn", "descripcion": "Terreno abierto con 2 Asentamientos Neutrales para expansión equilibrada."},
	{"nombre": "Paso de Montaña", "ruta": "res://levels/mapa_paso_montana.tscn", "descripcion": "Cordillera central con paso estratégico y Asentamientos Neutrales laterales."},
	{"nombre": "Valle del Río", "ruta": "res://levels/mapa_valle_rio.tscn", "descripcion": "Río central cruzado por dos puentes amplios y Asentamientos en cada orilla."},
]
const DIFICULTADES: Array[String] = ["Fácil", "Normal", "Difícil"]

@onready var _cont_mapas: HBoxContainer = $Centro/PanelMenu/Margen/VBox/SeccionMapa/BotonesMapa as HBoxContainer
@onready var _label_desc_mapa: Label = $Centro/PanelMenu/Margen/VBox/SeccionMapa/DescripcionMapa as Label
@onready var _cont_civ_jugador: HBoxContainer = $Centro/PanelMenu/Margen/VBox/SeccionJugador/TarjetasJugador as HBoxContainer
@onready var _cont_civ_ia: HBoxContainer = $Centro/PanelMenu/Margen/VBox/SeccionIA/BotonesIA as HBoxContainer
@onready var _cont_dificultad: HBoxContainer = $Centro/PanelMenu/Margen/VBox/SeccionDificultad/BotonesDificultad as HBoxContainer
@onready var _boton_modo_prueba: Button = $Centro/PanelMenu/Margen/VBox/FilaAcciones/BotonModoPrueba as Button
@onready var _boton_iniciar: Button = $Centro/PanelMenu/Margen/VBox/FilaAcciones/BotonIniciar as Button

var _civilizaciones: Array[DatosCivilizacion] = []
var _botones_mapa: Array[Button] = []
var _botones_jugador: Array[Button] = []
var _botones_ia: Array[Button] = []
var _botones_dif: Array[Button] = []
var _indice_mapa: int = 0
var _indice_jugador: int = 0
var _indice_ia: int = 3
var _indice_dif: int = 1


func _ready() -> void:
	get_tree().paused = false
	if CivilizacionManager != null:
		_civilizaciones = CivilizacionManager.obtener_todas_civilizaciones()
	if GameState != null:
		_indice_dif = GameState.dificultad_ia
	if _boton_modo_prueba != null: _boton_modo_prueba.pressed.connect(_al_alternar_modo_prueba)
	if _boton_iniciar != null: _boton_iniciar.pressed.connect(_al_iniciar_partida)
	_construir_botones_mapas()
	_construir_tarjetas_jugador()
	_construir_botones_ia()
	_construir_botones_dificultad()
	_refrescar_seleccion()


func _construir_botones_mapas() -> void:
	_botones_mapa.clear()
	for i: int in range(MAPAS.size()):
		var btn: Button = _crear_boton(Vector2(220.0, 48.0), 14, func() -> void: _indice_mapa = i; _refrescar_seleccion())
		_cont_mapas.add_child(btn); _botones_mapa.append(btn)


func _construir_tarjetas_jugador() -> void:
	_botones_jugador.clear()
	for i: int in range(_civilizaciones.size()):
		var btn: Button = _crear_boton(Vector2(290.0, 118.0), 12, func() -> void: _indice_jugador = i; _refrescar_seleccion())
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_cont_civ_jugador.add_child(btn); _botones_jugador.append(btn)


func _construir_botones_ia() -> void:
	_botones_ia.clear()
	for i: int in range(_civilizaciones.size() + 1):
		var btn: Button = _crear_boton(Vector2(156.0, 48.0), 14, func() -> void: _indice_ia = i; _refrescar_seleccion())
		_cont_civ_ia.add_child(btn); _botones_ia.append(btn)


func _construir_botones_dificultad() -> void:
	_botones_dif.clear()
	for i: int in range(DIFICULTADES.size()):
		var btn: Button = _crear_boton(Vector2(180.0, 48.0), 15, func() -> void: _elegir_dificultad(i))
		_cont_dificultad.add_child(btn); _botones_dif.append(btn)


func _crear_boton(tam: Vector2, fuente: int, accion: Callable) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = tam
	btn.add_theme_font_size_override("font_size", fuente)
	btn.pressed.connect(accion)
	return btn


func _elegir_dificultad(indice: int) -> void:
	_indice_dif = clampi(indice, 0, DIFICULTADES.size() - 1)
	if GameState != null:
		GameState.establecer_dificultad_ia(_indice_dif)
	_refrescar_seleccion()


func _refrescar_seleccion() -> void:
	for i: int in range(_botones_mapa.size()):
		_botones_mapa[i].text = "%s%s" % [String(MAPAS[i]["nombre"]), " [✓]" if i == _indice_mapa else ""]
		_estilizar_activo(_botones_mapa[i], i == _indice_mapa)
	if _label_desc_mapa != null: _label_desc_mapa.text = String(MAPAS[_indice_mapa]["descripcion"])
	for i: int in range(_botones_jugador.size()):
		var civ: DatosCivilizacion = _civilizaciones[i]
		_botones_jugador[i].text = "%s%s\n%s\n%s" % [civ.nombre_visible.to_upper(), " [✓]" if i == _indice_jugador else "", civ.descripcion_corta, civ.obtener_resumen_prestigio()]
		_estilizar_activo(_botones_jugador[i], i == _indice_jugador)
	for i: int in range(_botones_ia.size()):
		var nombre: String = _civilizaciones[i].nombre_visible if i < _civilizaciones.size() else "Aleatoria"
		_botones_ia[i].text = "%s%s" % [nombre, " [✓]" if i == _indice_ia else ""]
		_estilizar_activo(_botones_ia[i], i == _indice_ia)
	for i: int in range(_botones_dif.size()):
		_botones_dif[i].text = "%s%s" % [DIFICULTADES[i], " [✓]" if i == _indice_dif else ""]
		_estilizar_activo(_botones_dif[i], i == _indice_dif)
	if _boton_modo_prueba != null:
		var activo: bool = GameState != null and GameState.modo_prueba
		_boton_modo_prueba.text = "Modo Prueba (Recursos Ilimitados): %s" % ("ON" if activo else "OFF")


func _estilizar_activo(btn: Button, activo: bool) -> void:
	btn.add_theme_stylebox_override("normal", TemaMitologico.crear_boton_casilla_aom("hover" if activo else "normal"))
	btn.add_theme_color_override("font_color", TemaMitologico.COLOR_ORO_BRILLANTE if activo else TemaMitologico.COLOR_MARFIL)


func _al_alternar_modo_prueba() -> void:
	if GameState != null: GameState.establecer_modo_prueba(not GameState.modo_prueba)
	_refrescar_seleccion()


func _al_iniciar_partida() -> void:
	if GameState != null:
		GameState.establecer_dificultad_ia(_indice_dif)
	if CivilizacionManager != null and not _civilizaciones.is_empty():
		var civ_j: DatosCivilizacion = _civilizaciones[_indice_jugador]
		var civ_ia: DatosCivilizacion = _civilizaciones[_indice_ia] if _indice_ia < _civilizaciones.size() else _civilizaciones[randi() % _civilizaciones.size()]
		CivilizacionManager.establecer_civilizacion(0, civ_j)
		CivilizacionManager.establecer_civilizacion(1, civ_ia)
		CivilizacionManager.civilizacion_preseleccionada = true
	var ruta: String = String(MAPAS[_indice_mapa]["ruta"])
	if GameState != null: GameState.iniciar_partida_en_mapa(ruta)
	else: get_tree().change_scene_to_file(ruta)
