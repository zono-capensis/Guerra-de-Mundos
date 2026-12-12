class_name Aldeano
extends CharacterBody3D

## Unidad base Aldeano ensamblada por composición con movimiento 3D y selección.

@onready var _componente_seleccionable: ComponenteSeleccionable = (
	$ComponenteSeleccionable as ComponenteSeleccionable
)
@onready var _componente_movimiento: ComponenteMovimiento3D = (
	$ComponenteMovimiento3D as ComponenteMovimiento3D
)
@onready var _agente_navegacion: NavigationAgent3D = $NavigationAgent3D as NavigationAgent3D


func obtener_componente_seleccionable() -> ComponenteSeleccionable:
	return _componente_seleccionable


func obtener_componente_movimiento() -> ComponenteMovimiento3D:
	return _componente_movimiento


func obtener_agente_navegacion() -> NavigationAgent3D:
	return _agente_navegacion


func mover_a(destino: Vector3) -> void:
	if _componente_movimiento != null:
		_componente_movimiento.establecer_destino(destino)


func detener() -> void:
	if _componente_movimiento != null:
		_componente_movimiento.detener()
