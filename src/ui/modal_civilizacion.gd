class_name ModalCivilizacion
extends CanvasLayer

## Selector táctil/PC de civilización para el Jugador y la IA al iniciar o reiniciar la partida.

@onready var _fondo: ColorRect = $FondoBloqueante as ColorRect
@onready var _contenedor_tarjetas: HBoxContainer = (
	$FondoBloqueante/Centro/PanelCiv/Margen/VBox/ContenedorTarjetas as HBoxContainer
)
@onready var _boton_ia: Button = $FondoBloqueante/Centro/PanelCiv/Margen/VBox/FilaInferior/BotonRivalIA as Button
@onready var _boton_comenzar: Button = $FondoBloqueante/Centro/PanelCiv/Margen/VBox/FilaInferior/BotonComenzar as Button

var _civilizaciones: Array[DatosCivilizacion] = []
var _tarjetas: Array[Button] = []
var _indice_jugador: int = 0
var _indice_ia: int = 3 # 0..2 civilizaciones fijas, 3 = Aleatoria


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _fondo != null:
		_fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	if _boton_ia != null:
		_boton_ia.pressed.connect(_al_alternar_ia)
	if _boton_comenzar != null:
		_boton_comenzar.pressed.connect(_al_comenzar_partida)
	_cargar_opciones()
	if CivilizacionManager != null and CivilizacionManager.civilizacion_preseleccionada:
		if _fondo != null:
			_fondo.visible = false
	else:
		abrir_selector()


func esta_abierto() -> bool:
	return _fondo != null and _fondo.visible


func abrir_selector() -> void:
	if _fondo != null:
		_fondo.visible = true
	get_tree().paused = true
	_refrescar_visual()


func _cargar_opciones() -> void:
	if CivilizacionManager == null or _contenedor_tarjetas == null:
		return
	_civilizaciones = CivilizacionManager.obtener_todas_civilizaciones()
	for hijo: Node in _contenedor_tarjetas.get_children():
		hijo.queue_free()
	_tarjetas.clear()
	for i: int in range(_civilizaciones.size()):
		var civ: DatosCivilizacion = _civilizaciones[i]
		var boton: Button = Button.new()
		boton.custom_minimum_size = Vector2(260.0, 195.0)
		boton.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		boton.add_theme_font_size_override("font_size", 14)
		var idx: int = i
		boton.pressed.connect(func() -> void: _seleccionar_jugador(idx))
		_contenedor_tarjetas.add_child(boton)
		_tarjetas.append(boton)


func _seleccionar_jugador(indice: int) -> void:
	if indice < 0 or indice >= _civilizaciones.size():
		return
	_indice_jugador = indice
	_refrescar_visual()


func _al_alternar_ia() -> void:
	var total_modos: int = _civilizaciones.size() + 1
	if total_modos <= 1:
		return
	_indice_ia = (_indice_ia + 1) % total_modos
	_refrescar_visual()


func _al_comenzar_partida() -> void:
	if CivilizacionManager != null and not _civilizaciones.is_empty():
		var civ_jugador: DatosCivilizacion = _civilizaciones[clampi(_indice_jugador, 0, _civilizaciones.size() - 1)]
		var civ_ia: DatosCivilizacion = _resolver_civilizacion_ia()
		CivilizacionManager.establecer_civilizacion(0, civ_jugador)
		CivilizacionManager.establecer_civilizacion(1, civ_ia)
	if _fondo != null:
		_fondo.visible = false
	get_tree().paused = false


func _resolver_civilizacion_ia() -> DatosCivilizacion:
	if _indice_ia >= 0 and _indice_ia < _civilizaciones.size():
		return _civilizaciones[_indice_ia]
	return _civilizaciones[randi() % _civilizaciones.size()]


func _refrescar_visual() -> void:
	for i: int in range(_tarjetas.size()):
		var civ: DatosCivilizacion = _civilizaciones[i]
		var marca: String = " [SELECCIONADA]" if i == _indice_jugador else ""
		_tarjetas[i].text = "%s%s\n\n%s\n\n%s" % [
			civ.nombre_visible.to_upper(),
			marca,
			civ.descripcion_corta,
			civ.obtener_resumen_prestigio(),
		]
	if _boton_ia != null:
		if _indice_ia < _civilizaciones.size():
			_boton_ia.text = "Rival IA: %s" % _civilizaciones[_indice_ia].nombre_visible
		else:
			_boton_ia.text = "Rival IA: Aleatoria"
