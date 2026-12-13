class_name HudRecursos
extends CanvasLayer

## Friso superior estilo Age of Mythology: iconos de recursos, estandarte de Edad y acceso a avanzar edad.

@onready var _panel_barra: PanelContainer = $RaizSuperior/PanelBarra as PanelContainer
@onready var _estandarte: PanelContainer = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/EstandarteEdad as PanelContainer
@onready var _label_estandarte: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/EstandarteEdad/MargenEstandarte/LabelEstandarte as Label
@onready var _boton_edad: Button = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/BotonAvanzarEdadTop as Button
@onready var _label_comida: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemComida/LabelComida as Label
@onready var _label_madera: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemMadera/LabelMadera as Label
@onready var _label_oro: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemOro/LabelOro as Label
@onready var _label_prestigio: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemPrestigio/LabelPrestigio as Label
@onready var _label_poblacion: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemPoblacion/LabelPoblacion as Label
@onready var _icono_comida: TextureRect = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemComida/IconoComida as TextureRect
@onready var _icono_madera: TextureRect = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemMadera/IconoMadera as TextureRect
@onready var _icono_oro: TextureRect = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemOro/IconoOro as TextureRect
@onready var _icono_prestigio: TextureRect = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemPrestigio/IconoPrestigio as TextureRect
@onready var _icono_poblacion: TextureRect = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemPoblacion/IconoPoblacion as TextureRect

var _etiquetas_por_tipo: Dictionary = {}
var _nombre_civ: String = "Griegos"
var _nombre_edad: String = "Edad Arcaica"


func _ready() -> void:
	_aplicar_estilo_mitologico()
	_etiquetas_por_tipo = {
		ResourceManager.TipoRecurso.COMIDA: _label_comida,
		ResourceManager.TipoRecurso.MADERA: _label_madera,
		ResourceManager.TipoRecurso.ORO: _label_oro,
		ResourceManager.TipoRecurso.PRESTIGIO: _label_prestigio,
	}
	_conectar_boton_edad()
	if ResourceManager != null:
		_actualizar_todos(ResourceManager.obtener_todos(0), 0)
		_al_actualizar_poblacion(ResourceManager.poblacion_actual, ResourceManager.poblacion_maxima, 0)
	if EdadManager != null:
		_al_avanzar_edad(EdadManager.edad_actual, EdadManager.obtener_nombre_edad())
	if CivilizacionManager != null:
		_al_cambiar_civilizacion(CivilizacionManager.obtener_civilizacion(0), 0)
	if EventBus != null:
		EventBus.recurso_cambiado.connect(_al_cambiar_recurso)
		EventBus.recursos_actualizados.connect(_actualizar_todos)
		EventBus.poblacion_actualizada.connect(_al_actualizar_poblacion)
		EventBus.edad_avanzada.connect(_al_avanzar_edad)
		EventBus.civilizacion_cambiada.connect(_al_cambiar_civilizacion)


func _exit_tree() -> void:
	if EventBus == null:
		return
	for par: Array in [
		[EventBus.recurso_cambiado, _al_cambiar_recurso],
		[EventBus.recursos_actualizados, _actualizar_todos],
		[EventBus.poblacion_actualizada, _al_actualizar_poblacion],
		[EventBus.edad_avanzada, _al_avanzar_edad],
		[EventBus.civilizacion_cambiada, _al_cambiar_civilizacion],
	]:
		if (par[0] as Signal).is_connected(par[1] as Callable):
			(par[0] as Signal).disconnect(par[1] as Callable)


func _aplicar_estilo_mitologico() -> void:
	_panel_barra.add_theme_stylebox_override("panel", TemaMitologico.crear_marco_piedra_bronce(2))
	_estandarte.add_theme_stylebox_override("panel", TemaMitologico.crear_estandarte_edad())
	_label_estandarte.add_theme_color_override("font_color", TemaMitologico.COLOR_ORO_BRILLANTE)
	TemaMitologico.aplicar_estilo_casilla(_boton_edad, GeneradorIconosAoM.obtener_icono("edad"), Vector2(52.0, 48.0))
	_icono_comida.texture = GeneradorIconosAoM.obtener_icono("comida")
	_icono_madera.texture = GeneradorIconosAoM.obtener_icono("madera")
	_icono_oro.texture = GeneradorIconosAoM.obtener_icono("oro")
	_icono_prestigio.texture = GeneradorIconosAoM.obtener_icono("prestigio")
	_icono_poblacion.texture = GeneradorIconosAoM.obtener_icono("poblacion")
	for lbl: Label in [_label_comida, _label_madera, _label_oro, _label_prestigio, _label_poblacion]:
		lbl.add_theme_color_override("font_color", TemaMitologico.COLOR_MARFIL)


func _conectar_boton_edad() -> void:
	_boton_edad.pressed.connect(_al_pulsar_avanzar_edad)
	_boton_edad.mouse_entered.connect(_mostrar_tooltip_edad)
	_boton_edad.button_down.connect(_mostrar_tooltip_edad)
	_boton_edad.mouse_exited.connect(_ocultar_tooltip)


func _al_cambiar_recurso(tipo_recurso: int, nueva_cantidad: int, equipo_id: int = 0) -> void:
	if equipo_id != 0 or not _etiquetas_por_tipo.has(tipo_recurso):
		return
	var etiqueta: Label = _etiquetas_por_tipo[tipo_recurso] as Label
	if etiqueta != null:
		etiqueta.text = str(nueva_cantidad)
	_actualizar_estado_boton_edad()


func _actualizar_todos(recursos: Dictionary, equipo_id: int = 0) -> void:
	if equipo_id != 0:
		return
	for tipo_var: Variant in recursos.keys():
		_al_cambiar_recurso(int(tipo_var), int(recursos[tipo_var]), 0)


func _al_actualizar_poblacion(actual: int, maxima: int, equipo_id: int = 0) -> void:
	if equipo_id == 0 and _label_poblacion != null:
		_label_poblacion.text = "%d / %d" % [actual, maxima]


func _al_avanzar_edad(_nueva_edad: int, nombre_edad: String) -> void:
	_nombre_edad = nombre_edad
	_refrescar_estandarte()
	_actualizar_estado_boton_edad()


func _al_cambiar_civilizacion(datos: DatosCivilizacion, equipo_id: int = 0) -> void:
	if equipo_id == 0 and datos != null:
		_nombre_civ = datos.nombre_visible
		_refrescar_estandarte()
		_actualizar_estado_boton_edad()


func _refrescar_estandarte() -> void:
	if _label_estandarte != null:
		_label_estandarte.text = "%s • %s" % [_nombre_civ.to_upper(), _nombre_edad.to_upper()]


func _obtener_avance_jugador() -> ComponenteAvanceEdad:
	var centro: CentroUrbano = AsistenteEspacialIA.buscar_centro_urbano_equipo(get_tree(), 0)
	if centro == null:
		return null
	for hijo: Node in centro.get_children():
		if hijo is ComponenteAvanceEdad:
			return hijo as ComponenteAvanceEdad
	return null


func _actualizar_estado_boton_edad() -> void:
	if _boton_edad == null or EdadManager == null or ResourceManager == null:
		return
	if not EdadManager.puede_avanzar_edad():
		_boton_edad.disabled = true
		return
	var avance: ComponenteAvanceEdad = _obtener_avance_jugador()
	if avance == null or avance.esta_avanzando():
		_boton_edad.disabled = true
		return
	_boton_edad.disabled = not ResourceManager.tiene_recursos(EdadManager.obtener_costos_siguiente_edad(), 0)


func _al_pulsar_avanzar_edad() -> void:
	var avance: ComponenteAvanceEdad = _obtener_avance_jugador()
	if avance != null:
		avance.iniciar_avance()
		_actualizar_estado_boton_edad()
		_mostrar_tooltip_edad()


func _mostrar_tooltip_edad() -> void:
	if EventBus == null or EdadManager == null:
		return
	if not EdadManager.puede_avanzar_edad():
		EventBus.notificar_tooltip_accion({
			"titulo": "Edad Máxima Alcanzada",
			"descripcion": "Tu civilización ha alcanzado la Edad Heroica y desbloqueado su máximo poder.",
			"costos": {},
			"aviso": "Completado",
		})
		return
	var sig: String = EdadManager.obtener_nombre_edad(EdadManager.edad_actual + 1)
	var avance: ComponenteAvanceEdad = _obtener_avance_jugador()
	var aviso: String = "Avance en curso desde el Centro Urbano..." if (avance != null and avance.esta_avanzando()) else ""
	EventBus.notificar_tooltip_accion({
		"titulo": "Avanzar a %s" % sig,
		"descripcion": "Elige un Patrocinador histórico, desbloquea nuevas estructuras, tecnologías y un Decreto Táctico.",
		"costos": EdadManager.obtener_costos_siguiente_edad(),
		"aviso": aviso,
	})


func _ocultar_tooltip() -> void:
	if EventBus != null:
		EventBus.notificar_tooltip_ocultar()
