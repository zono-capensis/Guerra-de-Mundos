class_name ComponenteSeleccionable
extends Node3D

## Gestiona el estado de selección y el indicador visual en el suelo para su entidad padre.

@export var seleccionado_inicialmente: bool = false

@onready var _aro_seleccion: MeshInstance3D = $AroSeleccion as MeshInstance3D

var _esta_seleccionado: bool = false
var _entidad_padre: Node3D = null


func _ready() -> void:
	_entidad_padre = get_parent() as Node3D
	_actualizar_visual()
	if EventBus != null:
		EventBus.seleccion_limpiada.connect(_al_limpiar_seleccion)
	if seleccionado_inicialmente:
		seleccionar()


func esta_seleccionado() -> bool:
	return _esta_seleccionado


func seleccionar() -> void:
	if _esta_seleccionado:
		return
	_esta_seleccionado = true
	_actualizar_visual()
	if _entidad_padre != null and EventBus != null:
		EventBus.notificar_unidad_seleccionada(_entidad_padre)


func deseleccionar() -> void:
	if not _esta_seleccionado:
		return
	_esta_seleccionado = false
	_actualizar_visual()
	if _entidad_padre != null and EventBus != null:
		EventBus.notificar_unidad_deseleccionada(_entidad_padre)


func alternar_seleccion() -> void:
	if _esta_seleccionado:
		deseleccionar()
	else:
		seleccionar()


func _al_limpiar_seleccion() -> void:
	if not _esta_seleccionado:
		return
	_esta_seleccionado = false
	_actualizar_visual()


func _actualizar_visual() -> void:
	if _aro_seleccion != null:
		_aro_seleccion.visible = _esta_seleccionado
