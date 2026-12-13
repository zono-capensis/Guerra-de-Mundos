class_name HudProduccion
extends CanvasLayer

## Panel contextual táctil/PC que aparece al seleccionar un edificio con ComponenteEntrenamiento.

@onready var _panel: PanelContainer = $RaizProduccion/PanelProduccion as PanelContainer
@onready var _titulo: Label = $RaizProduccion/PanelProduccion/Margen/VBox/TituloEdificio as Label
@onready var _contenedor_botones: HBoxContainer = (
	$RaizProduccion/PanelProduccion/Margen/VBox/ContenedorUnidades as HBoxContainer
)
@onready var _label_cola: Label = $RaizProduccion/PanelProduccion/Margen/VBox/FilaProgreso/LabelCola as Label
@onready var _barra_progreso: ProgressBar = (
	$RaizProduccion/PanelProduccion/Margen/VBox/FilaProgreso/BarraProgreso as ProgressBar
)

var _edificio_actual: Node3D = null
var _entrenador_actual: ComponenteEntrenamiento = null
var _botones_por_datos: Array[Dictionary] = []


func _ready() -> void:
	if _panel != null:
		_panel.visible = false
	if EventBus != null:
		EventBus.unidad_seleccionada.connect(_al_seleccionar_entidad)
		EventBus.seleccion_limpiada.connect(_ocultar_panel)
		EventBus.recursos_actualizados.connect(_al_cambiar_economia)
		EventBus.poblacion_actualizada.connect(_al_cambiar_poblacion)


func _exit_tree() -> void:
	_desconectar_entrenador()
	if EventBus == null:
		return
	if EventBus.unidad_seleccionada.is_connected(_al_seleccionar_entidad):
		EventBus.unidad_seleccionada.disconnect(_al_seleccionar_entidad)
	if EventBus.seleccion_limpiada.is_connected(_ocultar_panel):
		EventBus.seleccion_limpiada.disconnect(_ocultar_panel)
	if EventBus.recursos_actualizados.is_connected(_al_cambiar_economia):
		EventBus.recursos_actualizados.disconnect(_al_cambiar_economia)
	if EventBus.poblacion_actualizada.is_connected(_al_cambiar_poblacion):
		EventBus.poblacion_actualizada.disconnect(_al_cambiar_poblacion)


func _al_seleccionar_entidad(entidad: Node3D) -> void:
	var entrenador: ComponenteEntrenamiento = BuscadorEntornoRTS.buscar_componente_entrenamiento(entidad)
	if entrenador == null or BuscadorEntornoRTS.obtener_equipo(entidad) != 0:
		_ocultar_panel()
		return
	_desconectar_entrenador()
	_edificio_actual = entidad
	_entrenador_actual = entrenador
	_entrenador_actual.cola_actualizada.connect(_al_actualizar_cola)
	if _titulo != null:
		_titulo.text = "Producción: %s" % entidad.name
	_construir_botones()
	_al_actualizar_cola(_entrenador_actual.cola, _entrenador_actual.obtener_progreso_normalizado())
	if _panel != null:
		_panel.visible = true


func _ocultar_panel() -> void:
	_desconectar_entrenador()
	_edificio_actual = null
	if _panel != null:
		_panel.visible = false


func _desconectar_entrenador() -> void:
	if is_instance_valid(_entrenador_actual) and _entrenador_actual.cola_actualizada.is_connected(_al_actualizar_cola):
		_entrenador_actual.cola_actualizada.disconnect(_al_actualizar_cola)
	_entrenador_actual = null


func _construir_botones() -> void:
	_botones_por_datos.clear()
	if _contenedor_botones == null or _entrenador_actual == null:
		return
	for hijo: Node in _contenedor_botones.get_children():
		hijo.queue_free()
	for datos: DatosUnidad in _entrenador_actual.unidades_entrenables:
		if datos == null:
			continue
		var boton: Button = Button.new()
		boton.custom_minimum_size = Vector2(185.0, 56.0)
		boton.add_theme_font_size_override("font_size", 14)
		boton.text = _formatear_texto_boton(datos)
		boton.pressed.connect(func() -> void: _solicitar_entrenamiento(datos))
		_contenedor_botones.add_child(boton)
		_botones_por_datos.append({"boton": boton, "datos": datos})
	_actualizar_disponibilidad()


func _solicitar_entrenamiento(datos: DatosUnidad) -> void:
	if is_instance_valid(_edificio_actual) and CommandBus != null:
		CommandBus.emitir_orden_entrenar(_edificio_actual, datos)


func _al_actualizar_cola(cola: Array[DatosUnidad], progreso_norm: float) -> void:
	if _label_cola != null:
		_label_cola.text = "Cola: %d / %d" % [cola.size(), ComponenteEntrenamiento.MAX_COLA]
	if _barra_progreso != null:
		_barra_progreso.value = progreso_norm * 100.0
	_actualizar_disponibilidad()


func _al_cambiar_economia(_recursos: Dictionary) -> void:
	_actualizar_disponibilidad()


func _al_cambiar_poblacion(_actual: int, _maxima: int) -> void:
	_actualizar_disponibilidad()


func _actualizar_disponibilidad() -> void:
	if ResourceManager == null or _entrenador_actual == null:
		return
	var cola_llena: bool = _entrenador_actual.cola.size() >= ComponenteEntrenamiento.MAX_COLA
	for par: Dictionary in _botones_por_datos:
		var boton: Button = par["boton"] as Button
		var datos: DatosUnidad = par["datos"] as DatosUnidad
		if boton == null or datos == null:
			continue
		var puede_pagar: bool = ResourceManager.tiene_recursos(datos.obtener_diccionario_costos())
		var hay_pob: bool = ResourceManager.hay_espacio_poblacion(datos.costo_poblacion)
		boton.disabled = cola_llena or not puede_pagar or not hay_pob


func _formatear_texto_boton(datos: DatosUnidad) -> String:
	var partes: Array[String] = []
	if datos.costo_comida > 0:
		partes.append("%d Com" % datos.costo_comida)
	if datos.costo_madera > 0:
		partes.append("%d Mad" % datos.costo_madera)
	if datos.costo_oro > 0:
		partes.append("%d Oro" % datos.costo_oro)
	return "%s (%s)" % [datos.nombre_visible, " / ".join(partes)]
