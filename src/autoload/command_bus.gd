extends Node

## Bus central de órdenes (Command Pattern) para desacoplar entrada, IA y red de las entidades.

signal orden_mover_emitida(orden: OrdenMover)
signal orden_recolectar_emitida(orden: OrdenRecolectar)
signal orden_construir_emitida(orden: OrdenConstruir)
signal orden_reparar_emitida(orden: OrdenReparar)
signal orden_asignar_templo_emitida(orden: OrdenAsignarTemplo)
signal orden_atacar_emitida(orden: OrdenAtacar)
signal orden_entrenar_emitida(orden: OrdenEntrenar)
signal orden_decreto_tactico_emitida(orden: OrdenDecretoTactico)


func emitir_orden_mover(unidades: Array[Node3D], destino: Vector3, emisor_id: int = 0) -> void:
	if unidades.is_empty():
		return
	orden_mover_emitida.emit(OrdenMover.new(unidades, destino, emisor_id))


func emitir_orden_recolectar(unidades: Array[Node3D], objetivo_recurso: Node3D, emisor_id: int = 0) -> void:
	if unidades.is_empty() or objetivo_recurso == null:
		return
	orden_recolectar_emitida.emit(OrdenRecolectar.new(unidades, objetivo_recurso, emisor_id))


func emitir_orden_construir(unidades: Array[Node3D], edificio_obra: Node3D, emisor_id: int = 0) -> void:
	if unidades.is_empty() or edificio_obra == null:
		return
	orden_construir_emitida.emit(OrdenConstruir.new(unidades, edificio_obra, emisor_id))


func emitir_orden_reparar(unidades: Array[Node3D], edificio_objetivo: Node3D, emisor_id: int = 0) -> void:
	if unidades.is_empty() or edificio_objetivo == null:
		return
	orden_reparar_emitida.emit(OrdenReparar.new(unidades, edificio_objetivo, emisor_id))


func emitir_orden_asignar_templo(unidades: Array[Node3D], templo: Node3D, emisor_id: int = 0) -> void:
	if unidades.is_empty() or templo == null:
		return
	orden_asignar_templo_emitida.emit(OrdenAsignarTemplo.new(unidades, templo, emisor_id))


func emitir_orden_atacar(unidades: Array[Node3D], objetivo: Node3D, emisor_id: int = 0) -> void:
	if unidades.is_empty() or objetivo == null:
		return
	orden_atacar_emitida.emit(OrdenAtacar.new(unidades, objetivo, emisor_id))


func emitir_orden_entrenar(edificio: Node3D, datos_unidad: DatosUnidad, emisor_id: int = 0) -> void:
	if edificio == null or datos_unidad == null:
		return
	orden_entrenar_emitida.emit(OrdenEntrenar.new(edificio, datos_unidad, emisor_id))


func emitir_orden_decreto_tactico(
	patrocinador: DatosPatrocinador,
	posicion_objetivo: Vector3,
	equipo_id: int = 0
) -> void:
	if patrocinador == null:
		return
	orden_decreto_tactico_emitida.emit(OrdenDecretoTactico.new(patrocinador, posicion_objetivo, equipo_id))
