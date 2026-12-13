class_name PanelTecnologiasEdificio
extends VBoxContainer

## Subpanel táctil/PC con casillas 54x54 px de tecnologías, barra dorada y tooltips de pergamino.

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
		TemaMitologico.aplicar_estilo_casilla(_boton_cancelar, GeneradorIconosAoM.obtener_icono("cancelar"), Vector2(48.0, 48.0))
		_boton_cancelar.text = ""
		_boton_cancelar.pressed.connect(_al_pulsar_cancelar)
		CatalogoUIAoM.conectar_tooltip(_boton_cancelar, _mostrar_tooltip_cancelar)
	if _barra != null:
		_barra.add_theme_stylebox_override("background", TemaMitologico.crear_barra_estilizada(Color(0.09, 0.08, 0.07, 0.95)))
		_barra.add_theme_stylebox_override("fill", TemaMitologico.crear_barra_estilizada(TemaMitologico.COLOR_ORO_BRILLANTE))
	if _label_estado != null:
		_label_estado.add_theme_color_override("font_color", TemaMitologico.COLOR_MARFIL)
	if EventBus != null:
		EventBus.recursos_actualizados.connect(_al_cambiar_recursos)
		EventBus.edad_avanzada.connect(_al_cambiar_edad)
		EventBus.tecnologia_completada.connect(_al_completar_tecnologia)
		EventBus.tecnologia_progreso_actualizado.connect(_al_actualizar_progreso)

func _exit_tree() -> void:
	if EventBus == null: return
	for par: Array in [[EventBus.recursos_actualizados, _al_cambiar_recursos], [EventBus.edad_avanzada, _al_cambiar_edad], [EventBus.tecnologia_completada, _al_completar_tecnologia], [EventBus.tecnologia_progreso_actualizado, _al_actualizar_progreso]]:
		if (par[0] as Signal).is_connected(par[1] as Callable): (par[0] as Signal).disconnect(par[1] as Callable)

func mostrar_para_edificio(edificio: Node3D, comp: ComponenteInvestigacion) -> void:
	_edificio = edificio
	_componente = comp
	if _edificio == null or _componente == null or _componente.tecnologias_disponibles.is_empty():
		ocultar(); return
	_reconstruir_botones()
	_refrescar_estados()
	visible = true

func ocultar() -> void:
	_edificio = null; _componente = null; _botones.clear(); visible = false

func _reconstruir_botones() -> void:
	_botones.clear()
	if _contenedor_botones == null: return
	for hijo: Node in _contenedor_botones.get_children(): hijo.queue_free()
	var icono_tec: Texture2D = GeneradorIconosAoM.obtener_icono("tecnologia")
	for datos: DatosTecnologia in _componente.tecnologias_disponibles:
		if datos == null: continue
		var boton: Button = Button.new()
		boton.focus_mode = Control.FOCUS_NONE; boton.text = ""
		TemaMitologico.aplicar_estilo_casilla(boton, icono_tec, Vector2(54.0, 54.0))
		boton.pressed.connect(func() -> void: _solicitar_investigacion(datos))
		CatalogoUIAoM.conectar_tooltip(boton, func() -> void: _mostrar_tooltip_tec(datos))
		_contenedor_botones.add_child(boton)
		_botones.append({"boton": boton, "datos": datos})

func _solicitar_investigacion(datos: DatosTecnologia) -> void:
	if is_instance_valid(_componente) and _componente.iniciar_investigacion(datos):
		_refrescar_estados(); _mostrar_tooltip_tec(datos)

func _al_pulsar_cancelar() -> void:
	if is_instance_valid(_componente): _componente.cancelar_investigacion(); _refrescar_estados()

func _al_cambiar_recursos(_r: Dictionary, eq: int) -> void:
	if eq == 0: _refrescar_estados()

func _al_cambiar_edad(_e: int, _n: String) -> void:
	_refrescar_estados()

func _al_completar_tecnologia(_d: DatosTecnologia, eq: int) -> void:
	if eq == 0: _refrescar_estados()

func _al_actualizar_progreso(edificio: Node3D, datos: DatosTecnologia, progreso: float) -> void:
	if edificio != _edificio: return
	_actualizar_barra(datos, progreso)
	if datos == null: _refrescar_estados()

func _refrescar_estados() -> void:
	if not is_instance_valid(_componente) or TecnologiaManager == null: return
	for par: Dictionary in _botones:
		var boton: Button = par["boton"] as Button
		var datos: DatosTecnologia = par["datos"] as DatosTecnologia
		if boton == null or datos == null: continue
		var ya_inv: bool = TecnologiaManager.esta_investigada(datos.id_tecnologia, 0)
		var en_prog: bool = TecnologiaManager.esta_en_progreso(datos.id_tecnologia, 0)
		var falta_edad: bool = EdadManager != null and EdadManager.edad_actual < datos.edad_minima
		boton.disabled = ya_inv or en_prog or falta_edad or not _componente.puede_iniciar(datos)
		boton.modulate = Color(0.65, 1.0, 0.70, 0.9) if ya_inv else Color(1.0, 1.0, 1.0, 1.0)
	_actualizar_barra(_componente.obtener_tecnologia_actual(), _componente.obtener_progreso_normalizado())

func _actualizar_barra(datos: DatosTecnologia, progreso: float) -> void:
	if _fila_progreso == null: return
	_fila_progreso.visible = datos != null
	if datos == null: return
	if _label_estado != null: _label_estado.text = "%s (%d%%)" % [datos.nombre_visible, int(round(progreso * 100.0))]
	if _barra != null: _barra.value = progreso * 100.0

func _mostrar_tooltip_tec(datos: DatosTecnologia) -> void:
	if datos == null or EventBus == null: return
	var aviso: String = ""
	if TecnologiaManager != null and TecnologiaManager.esta_investigada(datos.id_tecnologia, 0): aviso = "Tecnología ya investigada."
	elif TecnologiaManager != null and TecnologiaManager.esta_en_progreso(datos.id_tecnologia, 0): aviso = "Investigación en progreso..."
	elif EdadManager != null and EdadManager.edad_actual < datos.edad_minima: aviso = "Requiere %s" % EdadManager.obtener_nombre_edad(datos.edad_minima)
	EventBus.notificar_tooltip_accion({"titulo": datos.nombre_visible, "descripcion": datos.descripcion_corta, "costos": datos.obtener_diccionario_costos(), "aviso": aviso})

func _mostrar_tooltip_cancelar() -> void:
	if EventBus != null:
		EventBus.notificar_tooltip_accion({"titulo": "Cancelar Investigación", "descripcion": "Detiene la investigación en curso y reembolsa recursos.", "costos": {}, "aviso": ""})
