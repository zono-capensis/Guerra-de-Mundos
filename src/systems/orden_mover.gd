class_name OrdenMover
extends Resource

## Orden de datos tipada para desplazar un conjunto de unidades hacia un destino 3D.

var unidades: Array[Node3D] = []
var destino: Vector3 = Vector3.ZERO
var emisor_id: int = 0


func _init(
	p_unidades: Array[Node3D] = [],
	p_destino: Vector3 = Vector3.ZERO,
	p_emisor_id: int = 0
) -> void:
	unidades = p_unidades.duplicate()
	destino = p_destino
	emisor_id = p_emisor_id
