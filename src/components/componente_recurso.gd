class_name ComponenteRecurso
extends Node

## Componente reutilizable que define un depósito natural recolectable por los aldeanos.

const GRUPO_RECURSO_RECOLECTABLE: StringName = &"recurso_recolectable"

signal recurso_agotado()

@export_enum("Comida", "Madera", "Oro", "Prestigio") var tipo_recurso: int = 1
@export var cantidad_actual: int = 100
@export var recurso_infinito: bool = false
@export var cantidad_por_ciclo: int = 2
@export var tiempo_por_ciclo: float = 1.5
@export var radio_interaccion: float = 2.2


func _ready() -> void:
	var padre: Node = get_parent()
	if padre != null and not padre.is_in_group(GRUPO_RECURSO_RECOLECTABLE):
		padre.add_to_group(GRUPO_RECURSO_RECOLECTABLE)


func esta_agotado() -> bool:
	return false if recurso_infinito else cantidad_actual <= 0


func extraer(cantidad_solicitada: int) -> int:
	if cantidad_solicitada <= 0:
		return 0
	if recurso_infinito:
		return cantidad_solicitada
	if cantidad_actual <= 0:
		return 0
	var extraido: int = mini(cantidad_solicitada, cantidad_actual)
	cantidad_actual -= extraido
	if cantidad_actual <= 0:
		recurso_agotado.emit()
		var padre: Node = get_parent()
		if padre != null and not padre.is_queued_for_deletion():
			padre.queue_free()
	return extraido
