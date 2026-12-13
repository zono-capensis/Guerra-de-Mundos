class_name OrdenDecretoTactico
extends Resource

## Orden de datos tipada para invocar un Decreto Táctico de un solo uso sobre el mapa 3D.

var patrocinador: DatosPatrocinador = null
var posicion_objetivo: Vector3 = Vector3.ZERO
var equipo_id: int = 0


func _init(
	p_patrocinador: DatosPatrocinador = null,
	p_posicion_objetivo: Vector3 = Vector3.ZERO,
	p_equipo_id: int = 0
) -> void:
	patrocinador = p_patrocinador
	posicion_objetivo = p_posicion_objetivo
	equipo_id = p_equipo_id
