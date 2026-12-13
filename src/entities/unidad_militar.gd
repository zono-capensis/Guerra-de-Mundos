class_name UnidadMilitar
extends CharacterBody3D

## Unidad militar modular que aplica estadísticas Data-Driven desde DatosUnidad y gestiona su población.

@export_file("*.tres") var ruta_datos_unidad: String = ""
@export var equipo_id: int = 0

@onready var _seleccionable: ComponenteSeleccionable = $ComponenteSeleccionable as ComponenteSeleccionable
@onready var _movimiento: ComponenteMovimiento3D = $ComponenteMovimiento3D as ComponenteMovimiento3D
@onready var _salud: ComponenteSalud = $ComponenteSalud as ComponenteSalud
@onready var _combate: ComponenteCombate = $ComponenteCombate as ComponenteCombate

var datos_unidad: DatosUnidad = null
var _poblacion_registrada: bool = false
var _costo_poblacion_aplicado: int = 1


func _ready() -> void:
	if datos_unidad == null and not ruta_datos_unidad.is_empty():
		datos_unidad = load(ruta_datos_unidad) as DatosUnidad
	_aplicar_datos_unidad()
	if equipo_id != 0:
		_aplicar_tinte_enemigo()
	elif not _poblacion_registrada and ResourceManager != null:
		ResourceManager.agregar_poblacion(_costo_poblacion_aplicado)
		_poblacion_registrada = true


func _exit_tree() -> void:
	if _poblacion_registrada and equipo_id == 0 and ResourceManager != null:
		ResourceManager.liberar_poblacion(_costo_poblacion_aplicado)
		_poblacion_registrada = false


func configurar_datos(datos: DatosUnidad) -> void:
	datos_unidad = datos
	if is_node_ready():
		_aplicar_datos_unidad()


func marcar_poblacion_ya_registrada(costo: int = 1) -> void:
	_costo_poblacion_aplicado = costo
	_poblacion_registrada = true


func obtener_componente_seleccionable() -> ComponenteSeleccionable:
	return _seleccionable


func obtener_componente_movimiento() -> ComponenteMovimiento3D:
	return _movimiento


func obtener_componente_salud() -> ComponenteSalud:
	return _salud


func obtener_componente_combate() -> ComponenteCombate:
	return _combate


func _aplicar_datos_unidad() -> void:
	if datos_unidad == null:
		return
	_costo_poblacion_aplicado = datos_unidad.costo_poblacion
	if _movimiento != null:
		_movimiento.velocidad_movimiento = datos_unidad.velocidad_movimiento
	if _salud != null:
		_salud.configurar_salud_maxima(datos_unidad.salud_maxima)
	if _combate != null:
		_combate.configurar_desde_datos(datos_unidad)


func _aplicar_tinte_enemigo() -> void:
	var cuerpo_mesh: MeshInstance3D = get_node_or_null("Cuerpo") as MeshInstance3D
	if cuerpo_mesh == null:
		return
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.82, 0.2, 0.2, 1.0)
	mat.roughness = 0.78
	cuerpo_mesh.set_surface_override_material(0, mat)
