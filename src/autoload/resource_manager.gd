extends Node

## Gestor centralizado de recursos y población independiente por equipo (0 = Jugador, 1 = IA).

enum TipoRecurso {
	COMIDA,
	MADERA,
	ORO,
	PRESTIGIO,
}

var tope_poblacion_global: int = 50
var poblacion_actual: int:
	get:
		return obtener_poblacion_actual(0)
var poblacion_maxima: int:
	get:
		return obtener_poblacion_maxima(0)

var _equipos: Dictionary = {}


func _ready() -> void:
	_asegurar_equipo(0)
	_asegurar_equipo(1)


func reiniciar() -> void:
	_equipos.clear()
	_asegurar_equipo(0)
	_asegurar_equipo(1)
	if EventBus != null:
		EventBus.notificar_recursos_actualizados(obtener_todos(0), 0)
		_notificar_poblacion(0)


func obtener_recurso(tipo: int, equipo_id: int = 0) -> int:
	var recursos: Dictionary = _obtener_diccionario_recursos(equipo_id)
	return int(recursos[tipo]) if recursos.has(tipo) else 0


func obtener_todos(equipo_id: int = 0) -> Dictionary:
	return _obtener_diccionario_recursos(equipo_id).duplicate()


func agregar_recurso(tipo: int, cantidad: int, equipo_id: int = 0) -> void:
	var recursos: Dictionary = _obtener_diccionario_recursos(equipo_id)
	if cantidad <= 0 or not recursos.has(tipo):
		return
	var nueva_cantidad: int = int(recursos[tipo]) + cantidad
	recursos[tipo] = nueva_cantidad
	if EventBus != null:
		EventBus.notificar_recurso_cambiado(tipo, nueva_cantidad, equipo_id)
		EventBus.notificar_recursos_actualizados(recursos.duplicate(), equipo_id)


func tiene_recursos(costos: Dictionary, equipo_id: int = 0) -> bool:
	for tipo_var: Variant in costos.keys():
		var costo: int = int(costos[tipo_var])
		if costo > 0 and obtener_recurso(int(tipo_var), equipo_id) < costo:
			return false
	return true


func gastar_recursos(costos: Dictionary, equipo_id: int = 0) -> bool:
	if not tiene_recursos(costos, equipo_id):
		return false
	var recursos: Dictionary = _obtener_diccionario_recursos(equipo_id)
	var hubo_cambio: bool = false
	for tipo_var: Variant in costos.keys():
		var tipo: int = int(tipo_var)
		var costo: int = int(costos[tipo_var])
		if costo <= 0 or not recursos.has(tipo):
			continue
		var nueva_cantidad: int = int(recursos[tipo]) - costo
		recursos[tipo] = nueva_cantidad
		hubo_cambio = true
		if EventBus != null:
			EventBus.notificar_recurso_cambiado(tipo, nueva_cantidad, equipo_id)
	if hubo_cambio and EventBus != null:
		EventBus.notificar_recursos_actualizados(recursos.duplicate(), equipo_id)
	return true


func obtener_poblacion_actual(equipo_id: int = 0) -> int:
	return int(_asegurar_equipo(equipo_id)["poblacion_actual"])


func obtener_poblacion_maxima(equipo_id: int = 0) -> int:
	return int(_asegurar_equipo(equipo_id)["poblacion_maxima"])


func agregar_capacidad_poblacion(cantidad: int, equipo_id: int = 0) -> void:
	if cantidad <= 0:
		return
	var datos: Dictionary = _asegurar_equipo(equipo_id)
	var bruta: int = int(datos["capacidad_bruta"]) + cantidad
	datos["capacidad_bruta"] = bruta
	datos["poblacion_maxima"] = mini(bruta, tope_poblacion_global)
	_notificar_poblacion(equipo_id)


func remover_capacidad_poblacion(cantidad: int, equipo_id: int = 0) -> void:
	if cantidad <= 0:
		return
	var datos: Dictionary = _asegurar_equipo(equipo_id)
	var bruta: int = maxi(int(datos["capacidad_bruta"]) - cantidad, 0)
	datos["capacidad_bruta"] = bruta
	datos["poblacion_maxima"] = mini(bruta, tope_poblacion_global)
	_notificar_poblacion(equipo_id)


func hay_espacio_poblacion(costo: int = 1, equipo_id: int = 0) -> bool:
	return costo <= 0 or (obtener_poblacion_actual(equipo_id) + costo <= obtener_poblacion_maxima(equipo_id))


func agregar_poblacion(cantidad: int, equipo_id: int = 0) -> bool:
	if cantidad <= 0:
		return true
	if not hay_espacio_poblacion(cantidad, equipo_id):
		return false
	var datos: Dictionary = _asegurar_equipo(equipo_id)
	datos["poblacion_actual"] = int(datos["poblacion_actual"]) + cantidad
	_notificar_poblacion(equipo_id)
	return true


func liberar_poblacion(cantidad: int, equipo_id: int = 0) -> void:
	if cantidad <= 0:
		return
	var datos: Dictionary = _asegurar_equipo(equipo_id)
	datos["poblacion_actual"] = maxi(int(datos["poblacion_actual"]) - cantidad, 0)
	_notificar_poblacion(equipo_id)


func _asegurar_equipo(equipo_id: int) -> Dictionary:
	if not _equipos.has(equipo_id):
		_equipos[equipo_id] = {
			"recursos": {
				TipoRecurso.COMIDA: 200,
				TipoRecurso.MADERA: 200,
				TipoRecurso.ORO: 100,
				TipoRecurso.PRESTIGIO: 0,
			},
			"poblacion_actual": 0,
			"poblacion_maxima": 0,
			"capacidad_bruta": 0,
		}
	return _equipos[equipo_id] as Dictionary


func _obtener_diccionario_recursos(equipo_id: int) -> Dictionary:
	return _asegurar_equipo(equipo_id)["recursos"] as Dictionary


func _notificar_poblacion(equipo_id: int) -> void:
	if EventBus != null:
		EventBus.notificar_poblacion_actualizada(
			obtener_poblacion_actual(equipo_id),
			obtener_poblacion_maxima(equipo_id),
			equipo_id
		)
