extends Node

## Bus central de órdenes (Command Pattern) para desacoplar entrada, IA y red de las entidades.

signal orden_mover_emitida(orden: OrdenMover)
signal orden_recolectar_emitida(orden: OrdenRecolectar)
signal orden_construir_emitida(orden: OrdenConstruir)
signal orden_asignar_templo_emitida(orden: OrdenAsignarTemplo)


func emitir_orden_mover(unidades: Array[Node3D], destino: Vector3, emisor_id: int = 0) -> void:
	if unidades.is_empty():
		return
	orden_mover_emitida.emit(OrdenMover.new(unidades, destino, emisor_id))


func emitir_orden_recolectar(
	unidades: Array[Node3D],
	objetivo_recurso: Node3D,
	emisor_id: int = 0
) -> void:
	if unidades.is_empty() or objetivo_recurso == null:
		return
	orden_recolectar_emitida.emit(OrdenRecolectar.new(unidades, objetivo_recurso, emisor_id))


func emitir_orden_construir(
	unidades: Array[Node3D],
	edificio_obra: Node3D,
	emisor_id: int = 0
) -> void:
	if unidades.is_empty() or edificio_obra == null:
		return
	orden_construir_emitida.emit(OrdenConstruir.new(unidades, edificio_obra, emisor_id))


func emitir_orden_asignar_templo(
	unidades: Array[Node3D],
	templo: Node3D,
	emisor_id: int = 0
) -> void:
	if unidades.is_empty() or templo == null:
		return
	orden_asignar_templo_emitida.emit(OrdenAsignarTemplo.new(unidades, templo, emisor_id))
