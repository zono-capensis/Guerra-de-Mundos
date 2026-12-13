class_name OrdenReparar
extends Resource

## Orden tipada para reparar un edificio aliado dañado mediante constructores.

var unidades: Array[Node3D] = []
var edificio_objetivo: Node3D = null
var emisor_id: int = 0


func _init(p_unidades: Array[Node3D] = [], p_edificio: Node3D = null, p_emisor_id: int = 0) -> void:
	unidades = p_unidades.duplicate()
	edificio_objetivo = p_edificio
	emisor_id = p_emisor_id
