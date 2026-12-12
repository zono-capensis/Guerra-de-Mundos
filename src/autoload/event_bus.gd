extends Node

## Bus global de señales para desacoplar entidades, sistemas e interfaz.

signal unidad_seleccionada(entidad: Node3D)
signal unidad_deseleccionada(entidad: Node3D)
signal seleccion_limpiada()
signal recurso_cambiado(tipo_recurso: int, nueva_cantidad: int)
signal recursos_actualizados(recursos: Dictionary)


func notificar_unidad_seleccionada(entidad: Node3D) -> void:
	if entidad == null:
		return
	unidad_seleccionada.emit(entidad)


func notificar_unidad_deseleccionada(entidad: Node3D) -> void:
	if entidad == null:
		return
	unidad_deseleccionada.emit(entidad)


func notificar_seleccion_limpiada() -> void:
	seleccion_limpiada.emit()


func notificar_recurso_cambiado(tipo_recurso: int, nueva_cantidad: int) -> void:
	recurso_cambiado.emit(tipo_recurso, nueva_cantidad)


func notificar_recursos_actualizados(recursos: Dictionary) -> void:
	recursos_actualizados.emit(recursos)
