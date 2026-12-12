extends Node

## Bus central de órdenes (Command Pattern) para desacoplar entrada, IA y red de las entidades.

signal orden_mover_emitida(orden: OrdenMover)
signal orden_recolectar_emitida(orden: OrdenRecolectar)


func emitir_orden_mover(
	unidades: Array[Node3D],
	destino: Vector3,
	emisor_id: int = 0
) -> void:
	if unidades.is_empty():
		return
	var orden: OrdenMover = OrdenMover.new(unidades, destino, emisor_id)
	orden_mover_emitida.emit(orden)


func emitir_orden_recolectar(
	unidades: Array[Node3D],
	objetivo_recurso: Node3D,
	emisor_id: int = 0
) -> void:
	if unidades.is_empty() or objetivo_recurso == null:
		return
	var orden: OrdenRecolectar = OrdenRecolectar.new(unidades, objetivo_recurso, emisor_id)
	orden_recolectar_emitida.emit(orden)
