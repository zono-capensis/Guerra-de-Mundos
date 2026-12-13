class_name HudProduccion
extends CanvasLayer

## Panel inferior derecho estilo AoM: retrato, salud o recurso restante, cola y casillas 54x54 px.

@onready var _panel: PanelContainer = $RaizProduccion/PanelProduccion as PanelContainer
@onready var _marco_retrato: PanelContainer = $RaizProduccion/PanelProduccion/Margen/HBoxPrincipal/ColumnaInfo/FilaRetrato/MarcoRetrato as PanelContainer
@onready var _icono_retrato: TextureRect = $RaizProduccion/PanelProduccion/Margen/HBoxPrincipal/ColumnaInfo/FilaRetrato/MarcoRetrato/MargenRetrato/IconoRetrato as TextureRect
@onready var _titulo: Label = $RaizProduccion/PanelProduccion/Margen/HBoxPrincipal/ColumnaInfo/FilaRetrato/VBoxTexto/TituloEdificio as Label
@onready var _label_salud: Label = $RaizProduccion/PanelProduccion/Margen/HBoxPrincipal/ColumnaInfo/FilaRetrato/VBoxTexto/LabelSalud as Label
@onready var _barra_salud: ProgressBar = $RaizProduccion/PanelProduccion/Margen/HBoxPrincipal/ColumnaInfo/BarraSalud as ProgressBar
@onready var _fila_progreso: HBoxContainer = $RaizProduccion/PanelProduccion/Margen/HBoxPrincipal/ColumnaInfo/FilaProgreso as HBoxContainer
@onready var _label_cola: Label = $RaizProduccion/PanelProduccion/Margen/HBoxPrincipal/ColumnaInfo/FilaProgreso/LabelCola as Label
@onready var _barra_progreso: ProgressBar = $RaizProduccion/PanelProduccion/Margen/HBoxPrincipal/ColumnaInfo/FilaProgreso/BarraProgreso as ProgressBar
@onready var _contenedor_botones: HBoxContainer = $RaizProduccion/PanelProduccion/Margen/HBoxPrincipal/ColumnaAcciones/FilaCasillas/ContenedorUnidades as HBoxContainer
@onready var _panel_defensa: PanelAccionesDefensa = $RaizProduccion/PanelProduccion/Margen/HBoxPrincipal/ColumnaAcciones/FilaCasillas/SeccionDefensa as PanelAccionesDefensa
@onready var _panel_comercio: PanelComercioMercado = $RaizProduccion/PanelProduccion/Margen/HBoxPrincipal/ColumnaAcciones/FilaCasillas/SeccionComercio as PanelComercioMercado
@onready var _boton_avanzar_edad: Button = $RaizProduccion/PanelProduccion/Margen/HBoxPrincipal/ColumnaAcciones/FilaCasillas/BotonAvanzarEdad as Button
@onready var _boton_decreto: Button = $RaizProduccion/PanelProduccion/Margen/HBoxPrincipal/ColumnaAcciones/FilaCasillas/BotonDecretoPanel as Button
@onready var _panel_tecnologias: PanelTecnologiasEdificio = $RaizProduccion/PanelProduccion/Margen/HBoxPrincipal/ColumnaAcciones/SeccionTecnologias as PanelTecnologiasEdificio

var _edificio_actual: Node3D = null
var _entrenador_actual: ComponenteEntrenamiento = null
var _avance_actual: ComponenteAvanceEdad = null
var _salud_actual: ComponenteSalud = null
var _recurso_actual: ComponenteRecurso = null
var _botones_por_datos: Array[Dictionary] = []

func _ready() -> void:
	_aplicar_tema(); _panel.visible = false
	_boton_avanzar_edad.pressed.connect(_al_pulsar_avanzar_edad)
	_boton_decreto.pressed.connect(_al_pulsar_decreto)
	CatalogoUIAoM.conectar_tooltip(_boton_avanzar_edad, func() -> void: EventBus.notificar_tooltip_accion(CatalogoUIAoM.construir_tooltip_edad()))
	CatalogoUIAoM.conectar_tooltip(_boton_decreto, _tooltip_decreto)
	if EventBus != null:
		for par: Array in [[EventBus.unidad_seleccionada, _al_seleccionar_entidad], [EventBus.seleccion_limpiada, _ocultar_panel], [EventBus.recursos_actualizados, _refrescar_economia], [EventBus.poblacion_actualizada, _refrescar_poblacion], [EventBus.edad_avanzada, _refrescar_edad], [EventBus.patrocinador_seleccionado, _refrescar_patrocinador], [EventBus.decreto_disponible_cambiado, _al_cambiar_decreto]]:
			(par[0] as Signal).connect(par[1] as Callable)

func _exit_tree() -> void:
	_desconectar_componentes()
	if EventBus == null: return
	for par: Array in [[EventBus.unidad_seleccionada, _al_seleccionar_entidad], [EventBus.seleccion_limpiada, _ocultar_panel], [EventBus.recursos_actualizados, _refrescar_economia], [EventBus.poblacion_actualizada, _refrescar_poblacion], [EventBus.edad_avanzada, _refrescar_edad], [EventBus.patrocinador_seleccionado, _refrescar_patrocinador], [EventBus.decreto_disponible_cambiado, _al_cambiar_decreto]]:
		if (par[0] as Signal).is_connected(par[1] as Callable): (par[0] as Signal).disconnect(par[1] as Callable)

func _aplicar_tema() -> void:
	_panel.add_theme_stylebox_override("panel", TemaMitologico.crear_marco_piedra_bronce(3))
	_marco_retrato.add_theme_stylebox_override("panel", TemaMitologico.crear_boton_casilla_aom("normal"))
	_titulo.add_theme_color_override("font_color", TemaMitologico.COLOR_ORO_BRILLANTE)
	_label_salud.add_theme_color_override("font_color", TemaMitologico.COLOR_MARFIL)
	_label_cola.add_theme_color_override("font_color", TemaMitologico.COLOR_MARFIL)
	var fondo: StyleBoxFlat = TemaMitologico.crear_barra_estilizada(Color(0.10, 0.08, 0.07, 0.95))
	_barra_salud.add_theme_stylebox_override("background", fondo)
	_barra_salud.add_theme_stylebox_override("fill", TemaMitologico.crear_barra_estilizada(Color(0.26, 0.74, 0.34, 1.0)))
	_barra_progreso.add_theme_stylebox_override("background", fondo)
	_barra_progreso.add_theme_stylebox_override("fill", TemaMitologico.crear_barra_estilizada(TemaMitologico.COLOR_ORO_BRILLANTE))
	TemaMitologico.aplicar_estilo_casilla(_boton_avanzar_edad, GeneradorIconosAoM.obtener_icono("edad"), Vector2(54.0, 54.0))
	TemaMitologico.aplicar_estilo_casilla(_boton_decreto, GeneradorIconosAoM.obtener_icono("decreto"), Vector2(54.0, 54.0))

func _al_seleccionar_entidad(entidad: Node3D) -> void:
	if entidad == null: _ocultar_panel(); return
	var comp_rec: ComponenteRecurso = BuscadorEntornoRTS.buscar_componente_recurso(entidad)
	if comp_rec != null and not comp_rec.recurso_infinito:
		_mostrar_recurso(entidad, comp_rec); return
	if BuscadorEntornoRTS.obtener_equipo(entidad) != (RedLAN.obtener_jugador_local() if RedLAN != null else 0): _ocultar_panel(); return
	_desconectar_componentes()
	_edificio_actual = entidad
	_entrenador_actual = BuscadorEntornoRTS.buscar_componente_entrenamiento(entidad)
	_avance_actual = BuscadorEntornoRTS.buscar_componente_avance_edad(entidad)
	_salud_actual = BuscadorEntornoRTS.buscar_componente_salud(entidad)
	if _entrenador_actual != null: _entrenador_actual.cola_actualizada.connect(_al_actualizar_cola)
	if _avance_actual != null: _avance_actual.progreso_avance_cambiado.connect(_al_cambiar_progreso_edad)
	if _salud_actual != null:
		_salud_actual.salud_cambiada.connect(_al_cambiar_salud)
		_al_cambiar_salud(_salud_actual.salud_actual, _salud_actual.salud_maxima)
	else:
		_barra_salud.visible = false; _label_salud.text = ""
	_icono_retrato.texture = CatalogoUIAoM.obtener_icono_ui(CatalogoUIAoM.obtener_clave_tipo_agrupacion(entidad), get_tree())
	_titulo.text = CatalogoUIAoM.obtener_nombre_entidad(entidad)
	_construir_botones()
	_fila_progreso.visible = _entrenador_actual != null or (_avance_actual != null and _avance_actual.esta_avanzando())
	if _entrenador_actual != null: _al_actualizar_cola(_entrenador_actual.cola, _entrenador_actual.obtener_progreso_normalizado())
	_panel_tecnologias.mostrar_para_edificio(entidad, BuscadorEntornoRTS.buscar_componente_investigacion(entidad))
	_panel_defensa.mostrar_para_entidad(entidad); _panel_comercio.mostrar_para_entidad(entidad)
	_actualizar_boton_edad(); _actualizar_boton_decreto(); _panel.visible = true

func _mostrar_recurso(entidad: Node3D, comp_rec: ComponenteRecurso) -> void:
	_desconectar_componentes()
	_edificio_actual = entidad; _recurso_actual = comp_rec
	_recurso_actual.establecer_seleccionado(true)
	_recurso_actual.cantidad_cambiada.connect(_al_cambiar_recurso_nodo)
	_recurso_actual.recurso_agotado.connect(_ocultar_panel)
	_icono_retrato.texture = GeneradorIconosAoM.obtener_icono(_recurso_actual.obtener_clave_icono())
	_titulo.text = CatalogoUIAoM.obtener_nombre_recurso_nodo(entidad, _recurso_actual)
	_al_cambiar_recurso_nodo(_recurso_actual.cantidad_actual, _recurso_actual.obtener_cantidad_inicial())
	_construir_botones(); _fila_progreso.visible = false
	_panel_tecnologias.ocultar(); _panel_defensa.ocultar(); _panel_comercio.ocultar()
	_boton_avanzar_edad.visible = false; _boton_decreto.visible = false; _panel.visible = true

func _al_cambiar_recurso_nodo(actual: int, inicial: int) -> void:
	if _recurso_actual == null: return
	_barra_salud.visible = true; _barra_salud.value = (float(actual) / float(maxi(inicial, 1))) * 100.0
	_label_salud.text = "%s restante: %d / %d" % [_recurso_actual.obtener_nombre_recurso(), actual, inicial]

func _ocultar_panel() -> void:
	_desconectar_componentes(); _edificio_actual = null
	_panel_tecnologias.ocultar(); _panel_defensa.ocultar(); _panel_comercio.ocultar()
	_panel.visible = false; CatalogoUIAoM.ocultar_tooltip()

func _desconectar_componentes() -> void:
	if is_instance_valid(_entrenador_actual) and _entrenador_actual.cola_actualizada.is_connected(_al_actualizar_cola): _entrenador_actual.cola_actualizada.disconnect(_al_actualizar_cola)
	if is_instance_valid(_avance_actual) and _avance_actual.progreso_avance_cambiado.is_connected(_al_cambiar_progreso_edad): _avance_actual.progreso_avance_cambiado.disconnect(_al_cambiar_progreso_edad)
	if is_instance_valid(_salud_actual) and _salud_actual.salud_cambiada.is_connected(_al_cambiar_salud): _salud_actual.salud_cambiada.disconnect(_al_cambiar_salud)
	if is_instance_valid(_recurso_actual):
		_recurso_actual.establecer_seleccionado(false)
		if _recurso_actual.cantidad_cambiada.is_connected(_al_cambiar_recurso_nodo): _recurso_actual.cantidad_cambiada.disconnect(_al_cambiar_recurso_nodo)
		if _recurso_actual.recurso_agotado.is_connected(_ocultar_panel): _recurso_actual.recurso_agotado.disconnect(_ocultar_panel)
	_entrenador_actual = null; _avance_actual = null; _salud_actual = null; _recurso_actual = null

func _construir_botones() -> void:
	_botones_por_datos.clear()
	for hijo: Node in _contenedor_botones.get_children(): hijo.queue_free()
	if _entrenador_actual == null: return
	for datos: DatosUnidad in _entrenador_actual.unidades_entrenables:
		if datos == null: continue
		var boton: Button = Button.new()
		boton.focus_mode = Control.FOCUS_NONE; boton.text = ""
		TemaMitologico.aplicar_estilo_casilla(boton, CatalogoUIAoM.obtener_icono_ui(CatalogoUIAoM.obtener_clave_icono_unidad(datos), get_tree()), Vector2(54.0, 54.0))
		boton.pressed.connect(func() -> void: _solicitar_entrenamiento(datos))
		CatalogoUIAoM.conectar_tooltip(boton, func() -> void: _tooltip_unidad(datos))
		_contenedor_botones.add_child(boton); _botones_por_datos.append({"boton": boton, "datos": datos})
	_actualizar_disponibilidad()

func _solicitar_entrenamiento(datos: DatosUnidad) -> void:
	if is_instance_valid(_edificio_actual) and CommandBus != null: CommandBus.emitir_orden_entrenar(_edificio_actual, datos)
func _al_pulsar_avanzar_edad() -> void:
	if is_instance_valid(_avance_actual): _avance_actual.iniciar_avance(); _actualizar_boton_edad()
func _al_pulsar_decreto() -> void:
	if EventBus != null and EdadManager != null and EdadManager.decreto_activo_disponible != null: EventBus.notificar_modo_decreto_solicitado()
func _al_cambiar_salud(actual: float, maxima: float) -> void:
	_barra_salud.visible = maxima > 0.0; _barra_salud.value = (actual / maxf(maxima, 1.0)) * 100.0
	_label_salud.text = "HP: %d / %d" % [int(ceil(actual)), int(ceil(maxima))]
func _al_actualizar_cola(cola: Array[DatosUnidad], progreso_norm: float) -> void:
	_fila_progreso.visible = true; _label_cola.text = "Cola: %d/%d" % [cola.size(), ComponenteEntrenamiento.MAX_COLA]
	if _avance_actual == null or not _avance_actual.esta_avanzando(): _barra_progreso.value = progreso_norm * 100.0
	_actualizar_disponibilidad()
func _al_cambiar_progreso_edad(avanzando: bool, progreso_norm: float) -> void:
	_fila_progreso.visible = avanzando or _entrenador_actual != null
	if avanzando: _label_cola.text = "Edad %d%%" % int(round(progreso_norm * 100.0)); _barra_progreso.value = progreso_norm * 100.0
	_actualizar_boton_edad()
func _refrescar_economia(_r: Dictionary, eq: int = 0) -> void:
	if eq == (RedLAN.obtener_jugador_local() if RedLAN != null else 0): _actualizar_disponibilidad(); _actualizar_boton_edad(); _panel_defensa.refrescar(); _panel_comercio.refrescar()
func _refrescar_poblacion(_a: int, _m: int, eq: int = 0) -> void:
	if eq == (RedLAN.obtener_jugador_local() if RedLAN != null else 0): _actualizar_disponibilidad()

func _refrescar_edad(_e: int, _n: String) -> void: _actualizar_boton_edad(); _actualizar_boton_decreto()
func _al_cambiar_decreto(_p: DatosPatrocinador) -> void: _actualizar_boton_decreto()
func _actualizar_boton_decreto() -> void: _boton_decreto.visible = EdadManager != null and EdadManager.decreto_activo_disponible != null
func _refrescar_patrocinador(_p: DatosPatrocinador) -> void:
	if is_instance_valid(_edificio_actual) and _entrenador_actual != null: _construir_botones()
	_actualizar_boton_decreto()

func _actualizar_disponibilidad() -> void:
	if ResourceManager == null or _entrenador_actual == null: return
	var llena: bool = _entrenador_actual.cola.size() >= ComponenteEntrenamiento.MAX_COLA
	var eq: int = RedLAN.obtener_jugador_local() if RedLAN != null else 0
	for par: Dictionary in _botones_por_datos:
		var btn: Button = par["boton"] as Button; var d: DatosUnidad = par["datos"] as DatosUnidad
		if btn != null and d != null: btn.disabled = llena or not ResourceManager.tiene_recursos(d.obtener_diccionario_costos(), eq) or not ResourceManager.hay_espacio_poblacion(d.costo_poblacion, eq)
func _actualizar_boton_edad() -> void:
	if _avance_actual == null or EdadManager == null: _boton_avanzar_edad.visible = false; return
	_boton_avanzar_edad.visible = true
	_boton_avanzar_edad.disabled = not EdadManager.puede_avanzar_edad() or _avance_actual.esta_avanzando() or ResourceManager == null or not ResourceManager.tiene_recursos(EdadManager.obtener_costos_siguiente_edad(), RedLAN.obtener_jugador_local() if RedLAN != null else 0)

func _tooltip_unidad(datos: DatosUnidad) -> void:
	if EventBus != null: EventBus.notificar_tooltip_accion(CatalogoUIAoM.construir_tooltip_unidad(datos, _entrenador_actual != null and _entrenador_actual.cola.size() >= ComponenteEntrenamiento.MAX_COLA))

func _tooltip_decreto() -> void:
	var info: Dictionary = CatalogoUIAoM.construir_tooltip_decreto()
	if EventBus != null and not info.is_empty(): EventBus.notificar_tooltip_accion(info)
