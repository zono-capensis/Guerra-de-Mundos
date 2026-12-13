class_name MenuPrincipal
extends Control

## Menú principal táctil/PC para configurar mapa, civilización del jugador y civilización rival IA.

const MAPAS: Array[Dictionary] = [
	{
		"nombre": "Llanura Clásica",
		"ruta": "res://levels/mapa_prueba.tscn",
		"descripcion": "Terreno abierto para escaramuzas rápidas y expansión equilibrada.",
	},
	{
		"nombre": "Paso de Montaña",
		"ruta": "res://levels/mapa_paso_montana.tscn",
		"descripcion": "Cordillera central con un único paso estratégico disputado y minas cercanas.",
	},
	{
		"nombre": "Valle del Río",
		"ruta": "res://levels/mapa_valle_rio.tscn",
		"descripcion": "Río central infranqueable cruzado por dos puentes amplios para flanqueos.",
	},
]

@onready var _cont_mapas: HBoxContainer = $Centro/PanelMenu/Margen/VBox/SeccionMapa/BotonesMapa as HBoxContainer
@onready var _label_desc_mapa: Label = $Centro/PanelMenu/Margen/VBox/SeccionMapa/DescripcionMapa as Label
@onready var _cont_civ_jugador: HBoxContainer = $Centro/PanelMenu/Margen/VBox/SeccionJugador/TarjetasJugador as HBoxContainer
@onready var _cont_civ_ia: HBoxContainer = $Centro/PanelMenu/Margen/VBox/SeccionIA/BotonesIA as HBoxContainer
@onready var _boton_modo_prueba: Button = $Centro/PanelMenu/Margen/VBox/FilaAcciones/BotonModoPrueba as Button
@onready var _boton_iniciar: Button = $Centro/PanelMenu/Margen/VBox/FilaAcciones/BotonIniciar as Button

var _civilizaciones: Array[DatosCivilizacion] = []
var _botones_mapa: Array[Button] = []
var _botones_jugador: Array[Button] = []
var _botones_ia: Array[Button] = []
var _indice_mapa: int = 0
var _indice_jugador: int = 0
var _indice_ia: int = 3 # 0..2 fijas, 3 = Aleatoria


func _ready() -> void:
	get_tree().paused = false
	if CivilizacionManager != null:
		_civilizaciones = CivilizacionManager.obtener_todas_civilizaciones()
	if _boton_modo_prueba != null:
		_boton_modo_prueba.pressed.connect(_al_alternar_modo_prueba)
	if _boton_iniciar != null:
		_boton_iniciar.pressed.connect(_al_iniciar_partida)
	_construir_botones_mapas()
	_construir_tarjetas_jugador()
	_construir_botones_ia()
	_refrescar_seleccion()


func _construir_botones_mapas() -> void:
	_botones_mapa.clear()
	for i: int in range(MAPAS.size()):
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(230.0, 52.0)
		btn.add_theme_font_size_override("font_size", 15)
		var idx: int = i
		btn.pressed.connect(func() -> void: _elegir_mapa(idx))
		_cont_mapas.add_child(btn)
		_botones_mapa.append(btn)


func _construir_tarjetas_jugador() -> void:
	_botones_jugador.clear()
	for i: int in range(_civilizaciones.size()):
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(290.0, 145.0)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.add_theme_font_size_override("font_size", 13)
		var idx: int = i
		btn.pressed.connect(func() -> void: _elegir_jugador(idx))
		_cont_civ_jugador.add_child(btn)
		_botones_jugador.append(btn)


func _construir_botones_ia() -> void:
	_botones_ia.clear()
	var total: int = _civilizaciones.size() + 1
	for i: int in range(total):
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(160.0, 50.0)
		btn.add_theme_font_size_override("font_size", 14)
		var idx: int = i
		btn.pressed.connect(func() -> void: _elegir_ia(idx))
		_cont_civ_ia.add_child(btn)
		_botones_ia.append(btn)


func _elegir_mapa(indice: int) -> void:
	_indice_mapa = clampi(indice, 0, MAPAS.size() - 1)
	_refrescar_seleccion()


func _elegir_jugador(indice: int) -> void:
	_indice_jugador = clampi(indice, 0, maxi(_civilizaciones.size() - 1, 0))
	_refrescar_seleccion()


func _elegir_ia(indice: int) -> void:
	_indice_ia = clampi(indice, 0, _civilizaciones.size())
	_refrescar_seleccion()


func _refrescar_seleccion() -> void:
	for i: int in range(_botones_mapa.size()):
		var marca: String = " [✓]" if i == _indice_mapa else ""
		_botones_mapa[i].text = "%s%s" % [String(MAPAS[i]["nombre"]), marca]
	if _label_desc_mapa != null:
		_label_desc_mapa.text = String(MAPAS[_indice_mapa]["descripcion"])
	for i: int in range(_botones_jugador.size()):
		var civ: DatosCivilizacion = _civilizaciones[i]
		var marca: String = " [✓]" if i == _indice_jugador else ""
		_botones_jugador[i].text = "%s%s\n%s\n%s" % [civ.nombre_visible.to_upper(), marca, civ.descripcion_corta, civ.obtener_resumen_prestigio()]
	for i: int in range(_botones_ia.size()):
		var nombre: String = _civilizaciones[i].nombre_visible if i < _civilizaciones.size() else "Aleatoria"
		var marca: String = " [✓]" if i == _indice_ia else ""
		_botones_ia[i].text = "%s%s" % [nombre, marca]
	if _boton_modo_prueba != null:
		var activo: bool = GameState != null and GameState.modo_prueba
		_boton_modo_prueba.text = "Modo Prueba (Recursos Ilimitados): %s" % ("ON" if activo else "OFF")


func _al_alternar_modo_prueba() -> void:
	if GameState != null:
		GameState.establecer_modo_prueba(not GameState.modo_prueba)
	_refrescar_seleccion()


func _al_iniciar_partida() -> void:
	if CivilizacionManager != null and not _civilizaciones.is_empty():
		var civ_j: DatosCivilizacion = _civilizaciones[_indice_jugador]
		var civ_ia: DatosCivilizacion = _civilizaciones[_indice_ia] if _indice_ia < _civilizaciones.size() else _civilizaciones[randi() % _civilizaciones.size()]
		CivilizacionManager.establecer_civilizacion(0, civ_j)
		CivilizacionManager.establecer_civilizacion(1, civ_ia)
		CivilizacionManager.civilizacion_preseleccionada = true
	var ruta: String = String(MAPAS[_indice_mapa]["ruta"])
	if GameState != null:
		GameState.iniciar_partida_en_mapa(ruta)
	else:
		get_tree().change_scene_to_file(ruta)
