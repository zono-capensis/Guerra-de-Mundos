extends Node

## Bus global de señales para desacoplar entidades, sistemas e interfaz.

signal unidad_seleccionada(entidad: Node3D)
signal unidad_deseleccionada(entidad: Node3D)
signal seleccion_limpiada()
signal recurso_cambiado(tipo_recurso: int, nueva_cantidad: int)
signal recursos_actualizados(recursos: Dictionary)
signal modo_construccion_solicitado(datos: DatosEdificio)
signal modo_construccion_cancelado()
signal estado_modo_construccion_cambiado(activo: bool)
signal edificio_completado(edificio: Node3D, datos: DatosEdificio)


func notificar_unidad_seleccionada(entidad: Node3D) -> void:
	if entidad != null:
		unidad_seleccionada.emit(entidad)


func notificar_unidad_deseleccionada(entidad: Node3D) -> void:
	if entidad != null:
		unidad_deseleccionada.emit(entidad)


func notificar_seleccion_limpiada() -> void:
	seleccion_limpiada.emit()


func notificar_recurso_cambiado(tipo_recurso: int, nueva_cantidad: int) -> void:
	recurso_cambiado.emit(tipo_recurso, nueva_cantidad)


func notificar_recursos_actualizados(recursos: Dictionary) -> void:
	recursos_actualizados.emit(recursos)


func notificar_modo_construccion_solicitado(datos: DatosEdificio) -> void:
	if datos != null:
		modo_construccion_solicitado.emit(datos)


func notificar_modo_construccion_cancelado() -> void:
	modo_construccion_cancelado.emit()


func notificar_estado_modo_construccion(activo: bool) -> void:
	estado_modo_construccion_cambiado.emit(activo)


func notificar_edificio_completado(edificio: Node3D, datos: DatosEdificio) -> void:
	if edificio != null and datos != null:
		edificio_completado.emit(edificio, datos)
