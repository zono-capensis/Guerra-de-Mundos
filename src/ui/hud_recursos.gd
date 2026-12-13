class_name HudRecursos
extends CanvasLayer

## Barra superior ligera que muestra recursos, población, Edad y Civilización del jugador.

@onready var _label_comida: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemComida/LabelComida as Label
@onready var _label_madera: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemMadera/LabelMadera as Label
@onready var _label_oro: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemOro/LabelOro as Label
@onready var _label_prestigio: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemPrestigio/LabelPrestigio as Label
@onready var _label_poblacion: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemPoblacion/LabelPoblacion as Label
@onready var _label_edad: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemEdad/LabelEdad as Label
@onready var _label_civ: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemCivilizacion/LabelCivilizacion as Label

var _etiquetas_por_tipo: Dictionary = {}
var _nombres_por_tipo: Dictionary = {}


func _ready() -> void:
	_inicializar_tablas()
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


func _inicializar_tablas() -> void:
	_etiquetas_por_tipo = {
		ResourceManager.TipoRecurso.COMIDA: _label_comida,
		ResourceManager.TipoRecurso.MADERA: _label_madera,
		ResourceManager.TipoRecurso.ORO: _label_oro,
		ResourceManager.TipoRecurso.PRESTIGIO: _label_prestigio,
	}
	_nombres_por_tipo = {
		ResourceManager.TipoRecurso.COMIDA: "Comida",
		ResourceManager.TipoRecurso.MADERA: "Madera",
		ResourceManager.TipoRecurso.ORO: "Oro",
		ResourceManager.TipoRecurso.PRESTIGIO: "Prestigio",
	}


func _al_cambiar_recurso(tipo_recurso: int, nueva_cantidad: int, equipo_id: int = 0) -> void:
	if equipo_id != 0 or not _etiquetas_por_tipo.has(tipo_recurso):
		return
	var etiqueta: Label = _etiquetas_por_tipo[tipo_recurso] as Label
	if etiqueta != null:
		etiqueta.text = "%s: %d" % [String(_nombres_por_tipo.get(tipo_recurso, "Recurso")), nueva_cantidad]


func _actualizar_todos(recursos: Dictionary, equipo_id: int = 0) -> void:
	if equipo_id != 0:
		return
	for tipo_var: Variant in recursos.keys():
		_al_cambiar_recurso(int(tipo_var), int(recursos[tipo_var]), 0)


func _al_actualizar_poblacion(actual: int, maxima: int, equipo_id: int = 0) -> void:
	if equipo_id == 0 and _label_poblacion != null:
		_label_poblacion.text = "Pob: %d / %d" % [actual, maxima]


func _al_avanzar_edad(_nueva_edad: int, nombre_edad: String) -> void:
	if _label_edad != null:
		_label_edad.text = nombre_edad


func _al_cambiar_civilizacion(datos: DatosCivilizacion, equipo_id: int = 0) -> void:
	if equipo_id == 0 and datos != null and _label_civ != null:
		_label_civ.text = datos.nombre_visible
