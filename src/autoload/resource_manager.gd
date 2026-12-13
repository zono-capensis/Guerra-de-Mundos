extends Node

## Gestor centralizado de los 4 recursos económicos y la población del jugador.

enum TipoRecurso {
	COMIDA,
	MADERA,
	ORO,
	PRESTIGIO,
}

var poblacion_actual: int = 0
var poblacion_maxima: int = 0
var tope_poblacion_global: int = 50

var _capacidad_bruta: int = 0
var _recursos: Dictionary = {
	TipoRecurso.COMIDA: 200,
	TipoRecurso.MADERA: 200,
	TipoRecurso.ORO: 100,
	TipoRecurso.PRESTIGIO: 0,
}


func obtener_recurso(tipo: int) -> int:
	return int(_recursos[tipo]) if _recursos.has(tipo) else 0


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
		var costo: int = int(costos[tipo_var])
		if costo > 0 and obtener_recurso(int(tipo_var)) < costo:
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


func agregar_capacidad_poblacion(cantidad: int) -> void:
	if cantidad <= 0:
		return
	_capacidad_bruta += cantidad
	poblacion_maxima = mini(_capacidad_bruta, tope_poblacion_global)
	_notificar_poblacion()


func remover_capacidad_poblacion(cantidad: int) -> void:
	if cantidad <= 0:
		return
	_capacidad_bruta = maxi(_capacidad_bruta - cantidad, 0)
	poblacion_maxima = mini(_capacidad_bruta, tope_poblacion_global)
	_notificar_poblacion()


func hay_espacio_poblacion(costo: int = 1) -> bool:
	return costo <= 0 or (poblacion_actual + costo <= poblacion_maxima)


func agregar_poblacion(cantidad: int) -> bool:
	if cantidad <= 0:
		return true
	if not hay_espacio_poblacion(cantidad):
		return false
	poblacion_actual += cantidad
	_notificar_poblacion()
	return true


func liberar_poblacion(cantidad: int) -> void:
	if cantidad <= 0:
		return
	poblacion_actual = maxi(poblacion_actual - cantidad, 0)
	_notificar_poblacion()


func _notificar_poblacion() -> void:
	if EventBus != null:
		EventBus.notificar_poblacion_actualizada(poblacion_actual, poblacion_maxima)
