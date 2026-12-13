class_name Aldeano
extends CharacterBody3D

## Unidad base Aldeano ensamblada por composición con economía, construcción, veneración y salud.

@export_file("*.tres") var ruta_datos_unidad: String = "res://data/units/aldeano.tres"
@export var equipo_id: int = 0

@onready var _componente_seleccionable: ComponenteSeleccionable = $ComponenteSeleccionable as ComponenteSeleccionable
@onready var _componente_movimiento: ComponenteMovimiento3D = $ComponenteMovimiento3D as ComponenteMovimiento3D
@onready var _componente_inventario: ComponenteInventario = $ComponenteInventario as ComponenteInventario
@onready var _componente_recolector: ComponenteRecolector = $ComponenteRecolector as ComponenteRecolector
@onready var _componente_constructor: ComponenteConstructor = $ComponenteConstructor as ComponenteConstructor
@onready var _componente_venerador: ComponenteVenerador = $ComponenteVenerador as ComponenteVenerador
@onready var _componente_salud: ComponenteSalud = $ComponenteSalud as ComponenteSalud
@onready var _agente_navegacion: NavigationAgent3D = $NavigationAgent3D as NavigationAgent3D

var datos_unidad: DatosUnidad = null
var _poblacion_registrada: bool = false
var _costo_poblacion_aplicado: int = 1


func _ready() -> void:
	if datos_unidad == null and not ruta_datos_unidad.is_empty():
		datos_unidad = load(ruta_datos_unidad) as DatosUnidad
	if datos_unidad != null:
		_costo_poblacion_aplicado = datos_unidad.costo_poblacion
		if _componente_salud != null:
			_componente_salud.configurar_salud_maxima(datos_unidad.salud_maxima)
		if _componente_movimiento != null:
			_componente_movimiento.velocidad_movimiento = datos_unidad.velocidad_movimiento
	BuscadorEntornoRTS.aplicar_tinte_equipo(self, equipo_id)
	if equipo_id >= 0 and not _poblacion_registrada and ResourceManager != null:
		ResourceManager.agregar_poblacion(_costo_poblacion_aplicado, equipo_id)
		_poblacion_registrada = true


func _exit_tree() -> void:
	if _poblacion_registrada and equipo_id >= 0 and ResourceManager != null:
		ResourceManager.liberar_poblacion(_costo_poblacion_aplicado, equipo_id)
		_poblacion_registrada = false


func configurar_datos(datos: DatosUnidad) -> void:
	datos_unidad = datos


func marcar_poblacion_ya_registrada(costo: int = 1) -> void:
	_costo_poblacion_aplicado = costo
	_poblacion_registrada = true


func obtener_componente_seleccionable() -> ComponenteSeleccionable:
	return _componente_seleccionable


func obtener_componente_movimiento() -> ComponenteMovimiento3D:
	return _componente_movimiento


func obtener_componente_inventario() -> ComponenteInventario:
	return _componente_inventario


func obtener_componente_recolector() -> ComponenteRecolector:
	return _componente_recolector


func obtener_componente_constructor() -> ComponenteConstructor:
	return _componente_constructor


func obtener_componente_venerador() -> ComponenteVenerador:
	return _componente_venerador


func obtener_componente_salud() -> ComponenteSalud:
	return _componente_salud


func obtener_agente_navegacion() -> NavigationAgent3D:
	return _agente_navegacion
