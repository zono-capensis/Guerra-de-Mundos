class_name Aldeano
extends CharacterBody3D

## Unidad base Aldeano ensamblada por composición con movimiento, selección, recolección, construcción y veneración.

@onready var _componente_seleccionable: ComponenteSeleccionable = (
	$ComponenteSeleccionable as ComponenteSeleccionable
)
@onready var _componente_movimiento: ComponenteMovimiento3D = (
	$ComponenteMovimiento3D as ComponenteMovimiento3D
)
@onready var _componente_inventario: ComponenteInventario = (
	$ComponenteInventario as ComponenteInventario
)
@onready var _componente_recolector: ComponenteRecolector = (
	$ComponenteRecolector as ComponenteRecolector
)
@onready var _componente_constructor: ComponenteConstructor = (
	$ComponenteConstructor as ComponenteConstructor
)
@onready var _componente_venerador: ComponenteVenerador = (
	$ComponenteVenerador as ComponenteVenerador
)
@onready var _agente_navegacion: NavigationAgent3D = $NavigationAgent3D as NavigationAgent3D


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


func obtener_agente_navegacion() -> NavigationAgent3D:
	return _agente_navegacion
