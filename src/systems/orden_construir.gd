class_name OrdenConstruir
extends Resource

## Orden de datos tipada para enviar aldeanos a construir un EdificioEnConstruccion.

var unidades: Array[Node3D] = []
var edificio_obra: Node3D = null
var emisor_id: int = 0


func _init(
	p_unidades: Array[Node3D] = [],
	p_edificio_obra: Node3D = null,
	p_emisor_id: int = 0
) -> void:
	unidades = p_unidades.duplicate()
	edificio_obra = p_edificio_obra
	emisor_id = p_emisor_id
