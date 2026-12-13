extends Node

## Bus central de órdenes (Command Pattern) con desvío automático a SincronizadorPartidaLAN en modo LAN.

signal orden_mover_emitida(orden: OrdenMover)
signal orden_recolectar_emitida(orden: OrdenRecolectar)
signal orden_construir_emitida(orden: OrdenConstruir)
signal orden_reparar_emitida(orden: OrdenReparar)
signal orden_asignar_templo_emitida(orden: OrdenAsignarTemplo)
signal orden_atacar_emitida(orden: OrdenAtacar)
signal orden_entrenar_emitida(orden: OrdenEntrenar)
signal orden_decreto_tactico_emitida(orden: OrdenDecretoTactico)


func emitir_orden_mover(unidades: Array[Node3D], destino: Vector3, emisor_id: int = -1) -> void:
	if unidades.is_empty(): return
	var em: int = _resolver_emisor(emisor_id)
	if _redirigir_lan("mover", {"emisor": em, "unidades": _ids(unidades), "destino": destino}): return
	orden_mover_emitida.emit(OrdenMover.new(unidades, destino, em))


func emitir_orden_recolectar(unidades: Array[Node3D], objetivo_recurso: Node3D, emisor_id: int = -1) -> void:
	if unidades.is_empty() or objetivo_recurso == null: return
	var em: int = _resolver_emisor(emisor_id)
	if _redirigir_lan("recolectar", {"emisor": em, "unidades": _ids(unidades), "objetivo": _id_uno(objetivo_recurso)}): return
	orden_recolectar_emitida.emit(OrdenRecolectar.new(unidades, objetivo_recurso, em))


func emitir_orden_construir(unidades: Array[Node3D], edificio_obra: Node3D, emisor_id: int = -1) -> void:
	if unidades.is_empty() or edificio_obra == null: return
	var em: int = _resolver_emisor(emisor_id)
	if _redirigir_lan("construir", {"emisor": em, "unidades": _ids(unidades), "objetivo": _id_uno(edificio_obra)}): return
	orden_construir_emitida.emit(OrdenConstruir.new(unidades, edificio_obra, em))


func emitir_orden_reparar(unidades: Array[Node3D], edificio_objetivo: Node3D, emisor_id: int = -1) -> void:
	if unidades.is_empty() or edificio_objetivo == null: return
	var em: int = _resolver_emisor(emisor_id)
	if _redirigir_lan("reparar", {"emisor": em, "unidades": _ids(unidades), "objetivo": _id_uno(edificio_objetivo)}): return
	orden_reparar_emitida.emit(OrdenReparar.new(unidades, edificio_objetivo, em))


func emitir_orden_asignar_templo(unidades: Array[Node3D], templo: Node3D, emisor_id: int = -1) -> void:
	if unidades.is_empty() or templo == null: return
	var em: int = _resolver_emisor(emisor_id)
	if _redirigir_lan("asignar_templo", {"emisor": em, "unidades": _ids(unidades), "objetivo": _id_uno(templo)}): return
	orden_asignar_templo_emitida.emit(OrdenAsignarTemplo.new(unidades, templo, em))


func emitir_orden_atacar(unidades: Array[Node3D], objetivo: Node3D, emisor_id: int = -1) -> void:
	if unidades.is_empty() or objetivo == null: return
	var em: int = _resolver_emisor(emisor_id)
	if _redirigir_lan("atacar", {"emisor": em, "unidades": _ids(unidades), "objetivo": _id_uno(objetivo)}): return
	orden_atacar_emitida.emit(OrdenAtacar.new(unidades, objetivo, em))


func emitir_orden_entrenar(edificio: Node3D, datos_unidad: DatosUnidad, emisor_id: int = -1) -> void:
	if edificio == null or datos_unidad == null: return
	var em: int = _resolver_emisor(emisor_id)
	if _redirigir_lan("entrenar", {"emisor": em, "edificio": _id_uno(edificio), "ruta_unidad": datos_unidad.resource_path}): return
	orden_entrenar_emitida.emit(OrdenEntrenar.new(edificio, datos_unidad, em))


func emitir_orden_decreto_tactico(patrocinador: DatosPatrocinador, posicion_objetivo: Vector3, equipo_id: int = -1) -> void:
	if patrocinador == null: return
	var em: int = _resolver_emisor(equipo_id)
	if _redirigir_lan("decreto", {"emisor": em, "ruta_pat": patrocinador.resource_path, "pos": posicion_objetivo}): return
	orden_decreto_tactico_emitida.emit(OrdenDecretoTactico.new(patrocinador, posicion_objetivo, em))


func _resolver_emisor(emisor_id: int) -> int:
	if emisor_id >= 0: return emisor_id
	return RedLAN.obtener_jugador_local() if RedLAN != null else 0


func _redirigir_lan(tipo: String, datos: Dictionary) -> bool:
	if SincronizadorPartidaLAN.aplicando_orden_red or RedLAN == null or not RedLAN.esta_en_red():
		return false
	var sync: SincronizadorPartidaLAN = SincronizadorPartidaLAN.obtener_activo(get_tree())
	if sync == null: return false
	sync.enviar_orden(tipo, datos)
	return true


func _ids(unidades: Array[Node3D]) -> PackedStringArray:
	return CatalogoRedLAN.extraer_ids_unidades(get_tree().current_scene, unidades)


func _id_uno(entidad: Node3D) -> String:
	return CatalogoRedLAN.obtener_id_entidad(get_tree().current_scene, entidad)
