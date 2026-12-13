class_name HudProduccion
extends CanvasLayer

## Panel contextual táctil/PC para entrenamiento de unidades, tecnologías y avance de edad.

@onready var _panel: PanelContainer = $RaizProduccion/PanelProduccion as PanelContainer
@onready var _titulo: Label = $RaizProduccion/PanelProduccion/Margen/VBox/TituloEdificio as Label
@onready var _contenedor_botones: HBoxContainer = $RaizProduccion/PanelProduccion/Margen/VBox/ContenedorUnidades as HBoxContainer
@onready var _panel_tecnologias: PanelTecnologiasEdificio = $RaizProduccion/PanelProduccion/Margen/VBox/SeccionTecnologias as PanelTecnologiasEdificio
@onready var _panel_defensa: PanelAccionesDefensa = $RaizProduccion/PanelProduccion/Margen/VBox/SeccionDefensa as PanelAccionesDefensa
@onready var _boton_avanzar_edad: Button = $RaizProduccion/PanelProduccion/Margen/VBox/BotonAvanzarEdad as Button
@onready var _label_cola: Label = $RaizProduccion/PanelProduccion/Margen/VBox/FilaProgreso/LabelCola as Label
@onready var _barra_progreso: ProgressBar = $RaizProduccion/PanelProduccion/Margen/VBox/FilaProgreso/BarraProgreso as ProgressBar

var _edificio_actual: Node3D = null
var _entrenador_actual: ComponenteEntrenamiento = null
var _avance_actual: ComponenteAvanceEdad = null
var _botones_por_datos: Array[Dictionary] = []


func _ready() -> void:
	if _panel != null:
		_panel.visible = false
	if _boton_avanzar_edad != null:
		_boton_avanzar_edad.pressed.connect(_al_pulsar_avanzar_edad)
	if EventBus != null:
		EventBus.unidad_seleccionada.connect(_al_seleccionar_entidad)
		EventBus.seleccion_limpiada.connect(_ocultar_panel)
		EventBus.recursos_actualizados.connect(_refrescar_economia)
		EventBus.poblacion_actualizada.connect(_refrescar_poblacion)
		EventBus.edad_avanzada.connect(_refrescar_edad)
		EventBus.patrocinador_seleccionado.connect(_refrescar_patrocinador)

func _exit_tree() -> void:
	_desconectar_componentes()
	if EventBus == null: return
	for par: Array in [[EventBus.unidad_seleccionada, _al_seleccionar_entidad], [EventBus.seleccion_limpiada, _ocultar_panel], [EventBus.recursos_actualizados, _refrescar_economia], [EventBus.poblacion_actualizada, _refrescar_poblacion], [EventBus.edad_avanzada, _refrescar_edad], [EventBus.patrocinador_seleccionado, _refrescar_patrocinador]]:
		if (par[0] as Signal).is_connected(par[1] as Callable):
			(par[0] as Signal).disconnect(par[1] as Callable)


func _al_seleccionar_entidad(entidad: Node3D) -> void:
	var entrenador: ComponenteEntrenamiento = BuscadorEntornoRTS.buscar_componente_entrenamiento(entidad)
	var avance: ComponenteAvanceEdad = BuscadorEntornoRTS.buscar_componente_avance_edad(entidad)
	var investigacion: ComponenteInvestigacion = BuscadorEntornoRTS.buscar_componente_investigacion(entidad)
	var es_defensa: bool = entidad is Muralla or entidad is PuertaMuralla
	if (entrenador == null and avance == null and investigacion == null and not es_defensa) or BuscadorEntornoRTS.obtener_equipo(entidad) != 0:
		_ocultar_panel()
		return
	_desconectar_componentes()
	_edificio_actual = entidad
	_entrenador_actual = entrenador
	_avance_actual = avance
	if _entrenador_actual != null: _entrenador_actual.cola_actualizada.connect(_al_actualizar_cola)
	if _avance_actual != null: _avance_actual.progreso_avance_cambiado.connect(_al_cambiar_progreso_edad)
	if _titulo != null: _titulo.text = "Producción: %s" % entidad.name
	_construir_botones()
	if _entrenador_actual != null:
		_al_actualizar_cola(_entrenador_actual.cola, _entrenador_actual.obtener_progreso_normalizado())
	if _panel_tecnologias != null: _panel_tecnologias.mostrar_para_edificio(entidad, investigacion)
	if _panel_defensa != null: _panel_defensa.mostrar_para_entidad(entidad)
	_actualizar_boton_edad()
	if _panel != null: _panel.visible = true

func _ocultar_panel() -> void:
	_desconectar_componentes()
	_edificio_actual = null
	if _panel_tecnologias != null: _panel_tecnologias.ocultar()
	if _panel_defensa != null: _panel_defensa.ocultar()
	if _panel != null: _panel.visible = false


func _desconectar_componentes() -> void:
	if is_instance_valid(_entrenador_actual) and _entrenador_actual.cola_actualizada.is_connected(_al_actualizar_cola):
		_entrenador_actual.cola_actualizada.disconnect(_al_actualizar_cola)
	if is_instance_valid(_avance_actual) and _avance_actual.progreso_avance_cambiado.is_connected(_al_cambiar_progreso_edad):
		_avance_actual.progreso_avance_cambiado.disconnect(_al_cambiar_progreso_edad)
	_entrenador_actual = null
	_avance_actual = null


func _construir_botones() -> void:
	_botones_por_datos.clear()
	if _contenedor_botones == null:
		return
	for hijo: Node in _contenedor_botones.get_children():
		hijo.queue_free()
	if _entrenador_actual == null:
		return
	for datos: DatosUnidad in _entrenador_actual.unidades_entrenables:
		if datos == null: continue
		var boton: Button = Button.new()
		boton.custom_minimum_size = Vector2(185.0, 52.0)
		boton.add_theme_font_size_override("font_size", 14)
		boton.text = _formatear_texto_boton(datos)
		boton.pressed.connect(func() -> void: _solicitar_entrenamiento(datos))
		_contenedor_botones.add_child(boton)
		_botones_por_datos.append({"boton": boton, "datos": datos})
	_actualizar_disponibilidad()


func _solicitar_entrenamiento(datos: DatosUnidad) -> void:
	if is_instance_valid(_edificio_actual) and CommandBus != null:
		CommandBus.emitir_orden_entrenar(_edificio_actual, datos)

func _al_pulsar_avanzar_edad() -> void:
	if is_instance_valid(_avance_actual):
		_avance_actual.iniciar_avance()
		_actualizar_boton_edad()

func _al_actualizar_cola(cola: Array[DatosUnidad], progreso_norm: float) -> void:
	if _label_cola != null: _label_cola.text = "Cola: %d / %d" % [cola.size(), ComponenteEntrenamiento.MAX_COLA]
	if _barra_progreso != null and (_avance_actual == null or not _avance_actual.esta_avanzando()):
		_barra_progreso.value = progreso_norm * 100.0
	_actualizar_disponibilidad()

func _al_cambiar_progreso_edad(avanzando: bool, progreso_norm: float) -> void:
	if _barra_progreso != null and avanzando: _barra_progreso.value = progreso_norm * 100.0
	_actualizar_boton_edad()

func _refrescar_economia(_recursos: Dictionary, equipo_id: int = 0) -> void:
	if equipo_id == 0:
		_actualizar_disponibilidad()
		_actualizar_boton_edad()
		if _panel_defensa != null: _panel_defensa.refrescar()

func _refrescar_poblacion(_actual: int, _maxima: int, equipo_id: int = 0) -> void:
	if equipo_id == 0: _actualizar_disponibilidad()


func _refrescar_edad(_edad: int, _nombre: String) -> void:
	_actualizar_boton_edad()

func _refrescar_patrocinador(_pat: DatosPatrocinador) -> void:
	if is_instance_valid(_edificio_actual) and _entrenador_actual != null:
		_construir_botones()


func _actualizar_disponibilidad() -> void:
	if ResourceManager == null or _entrenador_actual == null:
		return
	var cola_llena: bool = _entrenador_actual.cola.size() >= ComponenteEntrenamiento.MAX_COLA
	for par: Dictionary in _botones_por_datos:
		var boton: Button = par["boton"] as Button
		var datos: DatosUnidad = par["datos"] as DatosUnidad
		if boton != null and datos != null:
			boton.disabled = cola_llena or not ResourceManager.tiene_recursos(datos.obtener_diccionario_costos()) or not ResourceManager.hay_espacio_poblacion(datos.costo_poblacion)


func _actualizar_boton_edad() -> void:
	if _boton_avanzar_edad == null:
		return
	if _avance_actual == null or EdadManager == null:
		_boton_avanzar_edad.visible = false
		return
	_boton_avanzar_edad.visible = true
	if not EdadManager.puede_avanzar_edad():
		_boton_avanzar_edad.text = "Edad Máxima (%s)" % EdadManager.obtener_nombre_edad()
		_boton_avanzar_edad.disabled = true
		return
	if _avance_actual.esta_avanzando():
		_boton_avanzar_edad.text = "Avanzando Edad... %d%%" % int(round(_avance_actual.obtener_progreso_normalizado() * 100.0))
		_boton_avanzar_edad.disabled = true
		return
	var c: Dictionary = EdadManager.obtener_costos_siguiente_edad()
	var sig: String = EdadManager.obtener_nombre_edad(EdadManager.edad_actual + 1)
	_boton_avanzar_edad.text = "Avanzar a %s (%d Com / %d Oro / %d Pres)" % [sig, int(c.get(0, 0)), int(c.get(2, 0)), int(c.get(3, 0))]
	_boton_avanzar_edad.disabled = ResourceManager == null or not ResourceManager.tiene_recursos(c)


func _formatear_texto_boton(datos: DatosUnidad) -> String:
	var p: Array[String] = []
	if datos.costo_comida > 0: p.append("%d Com" % datos.costo_comida)
	if datos.costo_madera > 0: p.append("%d Mad" % datos.costo_madera)
	if datos.costo_oro > 0: p.append("%d Oro" % datos.costo_oro)
	if datos.costo_prestigio > 0: p.append("%d Pres" % datos.costo_prestigio)
	return "%s (%s)" % [datos.nombre_visible, " / ".join(p)]
