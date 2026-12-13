class_name OrdenAtacar
extends Resource

## Orden de datos tipada para enviar unidades a atacar un objetivo enemigo.

var unidades: Array[Node3D] = []
var objetivo: Node3D = null
var emisor_id: int = 0


func _init(
	p_unidades: Array[Node3D] = [],
	p_objetivo: Node3D = null,
	p_emisor_id: int = 0
) -> void:
	unidades = p_unidades.duplicate()
	objetivo = p_objetivo
	emisor_id = p_emisor_id
