extends Node

## Gestor centralizado de los 4 recursos económicos de la partida.

enum TipoRecurso {
	COMIDA,
	MADERA,
	ORO,
	PRESTIGIO,
}

var _recursos: Dictionary = {
	TipoRecurso.COMIDA: 200,
	TipoRecurso.MADERA: 200,
	TipoRecurso.ORO: 100,
	TipoRecurso.PRESTIGIO: 0,
}


func obtener_recurso(tipo: int) -> int:
	if not _recursos.has(tipo):
		return 0
	return int(_recursos[tipo])


func obtener_todos() -> Dictionary:
	return _recursos.duplicate()


func agregar_recurso(tipo: int, cantidad: int) -> void:
	if cantidad <= 0 or not _recursos.has(tipo):
		return
	var nueva_cantidad: int = int(_recursos[tipo]) + cantidad
	_recursos[tipo] = nueva_cantidad
	if EventBus != null:
		EventBus.notificar_recurso_cambiado(tipo, nueva_cantidad)
		EventBus.notificar_recursos_actualizados(obtener_todos())


func tiene_recursos(costos: Dictionary) -> bool:
	for tipo_var: Variant in costos.keys():
		var tipo: int = int(tipo_var)
		var costo: int = int(costos[tipo_var])
		if costo <= 0:
			continue
		if obtener_recurso(tipo) < costo:
			return false
	return true


func gastar_recursos(costos: Dictionary) -> bool:
	if not tiene_recursos(costos):
		return false
	var hubo_cambio: bool = false
	for tipo_var: Variant in costos.keys():
		var tipo: int = int(tipo_var)
		var costo: int = int(costos[tipo_var])
		if costo <= 0 or not _recursos.has(tipo):
			continue
		var nueva_cantidad: int = int(_recursos[tipo]) - costo
		_recursos[tipo] = nueva_cantidad
		hubo_cambio = true
		if EventBus != null:
			EventBus.notificar_recurso_cambiado(tipo, nueva_cantidad)
	if hubo_cambio and EventBus != null:
		EventBus.notificar_recursos_actualizados(obtener_todos())
	return true
