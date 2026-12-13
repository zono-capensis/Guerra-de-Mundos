class_name ComponenteSeleccionable
extends Node3D

## Gestiona la selección y el aro táctico luminoso al ras del suelo (y = 0.04) por bando.

const GRUPO_SELECCIONABLES: StringName = &"componentes_seleccionables"

@export var seleccionado_inicialmente: bool = false

@onready var _aro_seleccion: MeshInstance3D = $AroSeleccion as MeshInstance3D

var _esta_seleccionado: bool = false
var _entidad_padre: Node3D = null


func _ready() -> void:
	_entidad_padre = get_parent() as Node3D
	add_to_group(GRUPO_SELECCIONABLES)
	_estilizar_aro_tactico()
	_actualizar_visual()
	if EventBus != null:
		EventBus.seleccion_limpiada.connect(_al_limpiar_seleccion)
	if seleccionado_inicialmente:
		seleccionar()


func _exit_tree() -> void:
	if EventBus != null and EventBus.seleccion_limpiada.is_connected(_al_limpiar_seleccion):
		EventBus.seleccion_limpiada.disconnect(_al_limpiar_seleccion)


func obtener_entidad_padre() -> Node3D:
	return _entidad_padre


func esta_seleccionado() -> bool:
	return _esta_seleccionado


func seleccionar() -> void:
	if _esta_seleccionado:
		return
	_esta_seleccionado = true
	_estilizar_aro_tactico()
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


func _estilizar_aro_tactico() -> void:
	if _aro_seleccion == null:
		return
	_aro_seleccion.position.y = 0.04
	var eq: int = BuscadorEntornoRTS.obtener_equipo(_entidad_padre)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.96, 0.24, 0.22, 0.94) if eq == 1 else Color(0.32, 0.92, 0.96, 0.94)
	_aro_seleccion.material_override = mat


func _actualizar_visual() -> void:
	if _aro_seleccion != null:
		_aro_seleccion.visible = _esta_seleccionado
