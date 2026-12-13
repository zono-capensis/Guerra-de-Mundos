class_name OrdenEntrenar
extends Resource

## Orden de datos tipada para solicitar el entrenamiento de una unidad en un edificio productor.

var edificio: Node3D = null
var datos_unidad: DatosUnidad = null
var emisor_id: int = 0


func _init(
	p_edificio: Node3D = null,
	p_datos_unidad: DatosUnidad = null,
	p_emisor_id: int = 0
) -> void:
	edificio = p_edificio
	datos_unidad = p_datos_unidad
	emisor_id = p_emisor_id
