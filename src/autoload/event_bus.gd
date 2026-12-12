extends Node

## Bus global de señales para desacoplar entidades, sistemas e interfaz.

signal unidad_seleccionada(entidad: Node3D)
signal unidad_deseleccionada(entidad: Node3D)
signal seleccion_limpiada()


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
