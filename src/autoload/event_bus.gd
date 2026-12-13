extends Node

## Bus global de señales para desacoplar entidades, sistemas e interfaz.

signal unidad_seleccionada(entidad: Node3D)
signal unidad_deseleccionada(entidad: Node3D)
signal seleccion_limpiada()
signal seleccion_actualizada(entidades: Array[Node3D])
signal recurso_cambiado(tipo_recurso: int, nueva_cantidad: int, equipo_id: int)
signal recursos_actualizados(recursos: Dictionary, equipo_id: int)
signal poblacion_actualizada(actual: int, maxima: int, equipo_id: int)
signal modo_construccion_solicitado(datos: DatosEdificio)
signal modo_construccion_cancelado()
signal rotar_construccion_solicitada()
signal estado_modo_construccion_cambiado(activo: bool)
signal edificio_completado(edificio: Node3D, datos: DatosEdificio)
signal entidad_muerta(entidad: Node3D)
signal edad_avanzada(nueva_edad: int, nombre_edad: String)
signal selector_patrocinador_solicitado(candidatos: Array[DatosPatrocinador])
signal patrocinador_seleccionado(patrocinador: DatosPatrocinador)
signal decreto_disponible_cambiado(patrocinador: DatosPatrocinador)
signal modo_decreto_solicitado()
signal modo_decreto_cancelado()
signal estado_modo_decreto_cambiado(activo: bool)
signal centro_urbano_destruido(equipo_id: int)
signal partida_finalizada(victoria_jugador: bool)
signal tecnologia_completada(datos: DatosTecnologia, equipo_id: int)
signal tecnologia_progreso_actualizado(edificio: Node3D, datos: DatosTecnologia, progreso: float)
signal civilizacion_cambiada(datos: DatosCivilizacion, equipo_id: int)
signal modo_prueba_cambiado(activo: bool)
signal tooltip_accion_solicitado(info: Dictionary)
signal tooltip_accion_ocultado()
signal navegacion_actualizar_solicitada()


func notificar_unidad_seleccionada(entidad: Node3D) -> void:
	if entidad != null:
		unidad_seleccionada.emit(entidad)


func notificar_unidad_deseleccionada(entidad: Node3D) -> void:
	if entidad != null:
		unidad_deseleccionada.emit(entidad)


func notificar_seleccion_limpiada() -> void:
	seleccion_limpiada.emit()


func notificar_seleccion_actualizada(entidades: Array[Node3D]) -> void:
	seleccion_actualizada.emit(entidades)


func notificar_recurso_cambiado(tipo_recurso: int, nueva_cantidad: int, equipo_id: int = 0) -> void:
	recurso_cambiado.emit(tipo_recurso, nueva_cantidad, equipo_id)


func notificar_recursos_actualizados(recursos: Dictionary, equipo_id: int = 0) -> void:
	recursos_actualizados.emit(recursos, equipo_id)


func notificar_poblacion_actualizada(actual: int, maxima: int, equipo_id: int = 0) -> void:
	poblacion_actualizada.emit(actual, maxima, equipo_id)


func notificar_modo_construccion_solicitado(datos: DatosEdificio) -> void:
	if datos != null:
		modo_construccion_solicitado.emit(datos)


func notificar_modo_construccion_cancelado() -> void:
	modo_construccion_cancelado.emit()


func notificar_rotar_construccion() -> void:
	rotar_construccion_solicitada.emit()


func notificar_estado_modo_construccion(activo: bool) -> void:
	estado_modo_construccion_cambiado.emit(activo)


func notificar_edificio_completado(edificio: Node3D, datos: DatosEdificio) -> void:
	if edificio != null and datos != null:
		edificio_completado.emit(edificio, datos)


func notificar_entidad_muerta(entidad: Node3D) -> void:
	if entidad != null:
		entidad_muerta.emit(entidad)


func notificar_edad_avanzada(nueva_edad: int, nombre_edad: String) -> void:
	edad_avanzada.emit(nueva_edad, nombre_edad)


func notificar_selector_patrocinador(candidatos: Array[DatosPatrocinador]) -> void:
	selector_patrocinador_solicitado.emit(candidatos)


func notificar_patrocinador_seleccionado(patrocinador: DatosPatrocinador) -> void:
	if patrocinador != null:
		patrocinador_seleccionado.emit(patrocinador)


func notificar_decreto_disponible(patrocinador: DatosPatrocinador) -> void:
	decreto_disponible_cambiado.emit(patrocinador)


func notificar_modo_decreto_solicitado() -> void:
	modo_decreto_solicitado.emit()


func notificar_modo_decreto_cancelado() -> void:
	modo_decreto_cancelado.emit()


func notificar_estado_modo_decreto(activo: bool) -> void:
	estado_modo_decreto_cambiado.emit(activo)


func notificar_centro_urbano_destruido(equipo_id: int) -> void:
	centro_urbano_destruido.emit(equipo_id)


func notificar_partida_finalizada(victoria_jugador: bool) -> void:
	partida_finalizada.emit(victoria_jugador)


func notificar_tecnologia_completada(datos: DatosTecnologia, equipo_id: int = 0) -> void:
	if datos != null:
		tecnologia_completada.emit(datos, equipo_id)


func notificar_tecnologia_progreso(edificio: Node3D, datos: DatosTecnologia, progreso: float) -> void:
	if edificio != null:
		tecnologia_progreso_actualizado.emit(edificio, datos, progreso)


func notificar_civilizacion_cambiada(datos: DatosCivilizacion, equipo_id: int = 0) -> void:
	if datos != null:
		civilizacion_cambiada.emit(datos, equipo_id)


func notificar_modo_prueba_cambiado(activo: bool) -> void:
	modo_prueba_cambiado.emit(activo)


func notificar_tooltip_accion(info: Dictionary) -> void:
	if not info.is_empty():
		tooltip_accion_solicitado.emit(info)


func notificar_tooltip_ocultar() -> void:
	tooltip_accion_ocultado.emit()


func notificar_navegacion_actualizar() -> void:
	navegacion_actualizar_solicitada.emit()
