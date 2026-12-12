class_name HudRecursos
extends CanvasLayer

## Barra superior ligera que muestra los 4 recursos en tiempo real vía EventBus.

@onready var _label_comida: Label = (
	$RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemComida/LabelComida as Label
)
@onready var _label_madera: Label = (
	$RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemMadera/LabelMadera as Label
)
@onready var _label_oro: Label = (
	$RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemOro/LabelOro as Label
)
@onready var _label_prestigio: Label = (
	$RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemPrestigio/LabelPrestigio as Label
)

var _etiquetas_por_tipo: Dictionary = {}
var _nombres_por_tipo: Dictionary = {}


func _ready() -> void:
	_inicializar_tablas()
	if ResourceManager != null:
		_actualizar_todos(ResourceManager.obtener_todos())
	if EventBus != null:
		EventBus.recurso_cambiado.connect(_al_cambiar_recurso)
		EventBus.recursos_actualizados.connect(_actualizar_todos)


func _exit_tree() -> void:
	if EventBus != null:
		if EventBus.recurso_cambiado.is_connected(_al_cambiar_recurso):
			EventBus.recurso_cambiado.disconnect(_al_cambiar_recurso)
		if EventBus.recursos_actualizados.is_connected(_actualizar_todos):
			EventBus.recursos_actualizados.disconnect(_actualizar_todos)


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


func _al_cambiar_recurso(tipo_recurso: int, nueva_cantidad: int) -> void:
	if not _etiquetas_por_tipo.has(tipo_recurso):
		return
	var etiqueta: Label = _etiquetas_por_tipo[tipo_recurso] as Label
	var nombre: String = String(_nombres_por_tipo.get(tipo_recurso, "Recurso"))
	if etiqueta != null:
		etiqueta.text = "%s: %d" % [nombre, nueva_cantidad]


func _actualizar_todos(recursos: Dictionary) -> void:
	for tipo_var: Variant in recursos.keys():
		var tipo: int = int(tipo_var)
		_al_cambiar_recurso(tipo, int(recursos[tipo_var]))
