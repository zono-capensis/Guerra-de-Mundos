class_name PanelTecnologiasEdificio
extends VBoxContainer

## Subpanel táctil/PC que gestiona los botones y barra de progreso de tecnologías del edificio seleccionado.

@onready var _contenedor_botones: HBoxContainer = $ContenedorTecnologias as HBoxContainer
@onready var _fila_progreso: HBoxContainer = $FilaInvestigacion as HBoxContainer
@onready var _label_estado: Label = $FilaInvestigacion/LabelInvestigacion as Label
@onready var _barra: ProgressBar = $FilaInvestigacion/BarraInvestigacion as ProgressBar
@onready var _boton_cancelar: Button = $FilaInvestigacion/BotonCancelarInv as Button

var _edificio: Node3D = null
var _componente: ComponenteInvestigacion = null
var _botones: Array[Dictionary] = []


func _ready() -> void:
	visible = false
	if _boton_cancelar != null:
		_boton_cancelar.pressed.connect(_al_pulsar_cancelar)
	if EventBus != null:
		EventBus.recursos_actualizados.connect(_al_cambiar_recursos)
		EventBus.edad_avanzada.connect(_al_cambiar_edad)
		EventBus.tecnologia_completada.connect(_al_completar_tecnologia)
		EventBus.tecnologia_progreso_actualizado.connect(_al_actualizar_progreso)


func _exit_tree() -> void:
	if EventBus == null:
		return
	for par: Array in [
		[EventBus.recursos_actualizados, _al_cambiar_recursos],
		[EventBus.edad_avanzada, _al_cambiar_edad],
		[EventBus.tecnologia_completada, _al_completar_tecnologia],
		[EventBus.tecnologia_progreso_actualizado, _al_actualizar_progreso],
	]:
		if (par[0] as Signal).is_connected(par[1] as Callable):
			(par[0] as Signal).disconnect(par[1] as Callable)


func mostrar_para_edificio(edificio: Node3D, comp: ComponenteInvestigacion) -> void:
	_edificio = edificio
	_componente = comp
	if _edificio == null or _componente == null or _componente.tecnologias_disponibles.is_empty():
		ocultar()
		return
	_reconstruir_botones()
	_refrescar_estados()
	visible = true


func ocultar() -> void:
	_edificio = null
	_componente = null
	_botones.clear()
	visible = false


func _reconstruir_botones() -> void:
	_botones.clear()
	if _contenedor_botones == null:
		return
	for hijo: Node in _contenedor_botones.get_children():
		hijo.queue_free()
	for datos: DatosTecnologia in _componente.tecnologias_disponibles:
		if datos == null:
			continue
		var boton: Button = Button.new()
		boton.custom_minimum_size = Vector2(215.0, 52.0)
		boton.add_theme_font_size_override("font_size", 13)
		boton.pressed.connect(func() -> void: _solicitar_investigacion(datos))
		_contenedor_botones.add_child(boton)
		_botones.append({"boton": boton, "datos": datos})


func _solicitar_investigacion(datos: DatosTecnologia) -> void:
	if is_instance_valid(_componente) and _componente.iniciar_investigacion(datos):
		_refrescar_estados()


func _al_pulsar_cancelar() -> void:
	if is_instance_valid(_componente):
		_componente.cancelar_investigacion()
		_refrescar_estados()


func _al_cambiar_recursos(_recursos: Dictionary, equipo_id: int) -> void:
	if equipo_id == 0:
		_refrescar_estados()


func _al_cambiar_edad(_edad: int, _nombre: String) -> void:
	_refrescar_estados()


func _al_completar_tecnologia(_datos: DatosTecnologia, equipo_id: int) -> void:
	if equipo_id == 0:
		_refrescar_estados()


func _al_actualizar_progreso(edificio: Node3D, datos: DatosTecnologia, progreso: float) -> void:
	if edificio != _edificio:
		return
	_actualizar_barra(datos, progreso)
	if datos == null:
		_refrescar_estados()


func _refrescar_estados() -> void:
	if not is_instance_valid(_componente) or TecnologiaManager == null:
		return
	for par: Dictionary in _botones:
		var boton: Button = par["boton"] as Button
		var datos: DatosTecnologia = par["datos"] as DatosTecnologia
		if boton == null or datos == null:
			continue
		if TecnologiaManager.esta_investigada(datos.id_tecnologia, 0):
			boton.text = "%s\n[Investigada]" % datos.nombre_visible
			boton.disabled = true
		elif TecnologiaManager.esta_en_progreso(datos.id_tecnologia, 0):
			boton.text = "%s\n(Investigando...)" % datos.nombre_visible
			boton.disabled = true
		elif EdadManager != null and EdadManager.edad_actual < datos.edad_minima:
			boton.text = "%s\nReq: %s" % [datos.nombre_visible, EdadManager.obtener_nombre_edad(datos.edad_minima)]
			boton.disabled = true
		else:
			boton.text = "%s\n(%s)" % [datos.nombre_visible, _formatear_costos(datos)]
			boton.disabled = not _componente.puede_iniciar(datos)
	_actualizar_barra(_componente.obtener_tecnologia_actual(), _componente.obtener_progreso_normalizado())


func _actualizar_barra(datos: DatosTecnologia, progreso: float) -> void:
	if _fila_progreso == null:
		return
	var activa: bool = datos != null
	_fila_progreso.visible = activa
	if not activa:
		return
	if _label_estado != null:
		_label_estado.text = "%s (%d%%)" % [datos.nombre_visible, int(round(progreso * 100.0))]
	if _barra != null:
		_barra.value = progreso * 100.0


func _formatear_costos(datos: DatosTecnologia) -> String:
	var p: Array[String] = []
	if datos.costo_comida > 0: p.append("%d Com" % datos.costo_comida)
	if datos.costo_madera > 0: p.append("%d Mad" % datos.costo_madera)
	if datos.costo_oro > 0: p.append("%d Oro" % datos.costo_oro)
	if datos.costo_prestigio > 0: p.append("%d Pres" % datos.costo_prestigio)
	return " / ".join(p)
