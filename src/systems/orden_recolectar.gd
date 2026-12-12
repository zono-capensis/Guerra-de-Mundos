class_name OrdenRecolectar
extends Resource

## Orden de datos tipada para enviar unidades a recolectar un nodo de recurso natural.

var unidades: Array[Node3D] = []
var objetivo_recurso: Node3D = null
var emisor_id: int = 0


func _init(
	p_unidades: Array[Node3D] = [],
	p_objetivo_recurso: Node3D = null,
	p_emisor_id: int = 0
) -> void:
	unidades = p_unidades.duplicate()
	objetivo_recurso = p_objetivo_recurso
	emisor_id = p_emisor_id
