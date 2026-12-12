extends Node

## Bus central de órdenes (Command Pattern) para desacoplar entrada, IA y red de las entidades.


class Orden extends Resource:
	var emisor_id: int = 0
	var unidades: Array[Node3D] = []

	func _init(p_unidades: Array[Node3D] = [], p_emisor_id: int = 0) -> void:
		unidades = p_unidades.duplicate()
		emisor_id = p_emisor_id


class OrdenMover extends Orden:
	var destino: Vector3 = Vector3.ZERO

	func _init(
		p_unidades: Array[Node3D] = [],
		p_destino: Vector3 = Vector3.ZERO,
		p_emisor_id: int = 0
	) -> void:
		super._init(p_unidades, p_emisor_id)
		destino = p_destino


signal orden_recibida(orden: Orden)
signal orden_mover_recibida(orden: OrdenMover)


func despachar_orden(orden: Orden) -> void:
	if orden == null:
		return
	orden_recibida.emit(orden)
	if orden is OrdenMover:
		orden_mover_recibida.emit(orden as OrdenMover)


func despachar_orden_mover(
	unidades: Array[Node3D],
	destino: Vector3,
	emisor_id: int = 0
) -> OrdenMover:
	var orden: OrdenMover = OrdenMover.new(unidades, destino, emisor_id)
	despachar_orden(orden)
	return orden
