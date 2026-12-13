class_name OrdenAsignarTemplo
extends Resource

## Orden de datos tipada para asignar aldeanos a generar Prestigio en un Templo/Monumento.

var unidades: Array[Node3D] = []
var templo: Node3D = null
var emisor_id: int = 0


func _init(
	p_unidades: Array[Node3D] = [],
	p_templo: Node3D = null,
	p_emisor_id: int = 0
) -> void:
	unidades = p_unidades.duplicate()
	templo = p_templo
	emisor_id = p_emisor_id
