extends Node

## Gestor centralizado de recursos y población por equipo (con soporte de Modo Prueba ilimitado).

enum TipoRecurso { COMIDA, MADERA, ORO, PRESTIGIO }

const RECURSOS_MODO_PRUEBA: int = 99999
const POBLACION_MODO_PRUEBA: int = 200
const TOPE_POBLACION_EXPANDIDO: int = 100

var tope_poblacion_global: int = 50
var poblacion_actual: int:
	get: return obtener_poblacion_actual(0)
var poblacion_maxima: int:
	get: return obtener_poblacion_maxima(0)

var _equipos: Dictionary = {}

func _ready() -> void:
	for i: int in range(5): _asegurar_equipo(i)
	if GameState != null and GameState.modo_prueba:
		aplicar_modo_prueba(0)

func reiniciar() -> void:
	_equipos.clear()
	for i: int in range(5): _asegurar_equipo(i)
	if GameState != null and GameState.modo_prueba:
		aplicar_modo_prueba(0)
		return
	if EventBus != null:
		EventBus.notificar_recursos_actualizados(obtener_todos(0), 0)
		_notificar_poblacion(0)

func aplicar_modo_prueba(equipo_id: int = 0) -> void:
	var datos: Dictionary = _asegurar_equipo(equipo_id)
	var rec: Dictionary = datos["recursos"] as Dictionary
	for tipo: int in [TipoRecurso.COMIDA, TipoRecurso.MADERA, TipoRecurso.ORO, TipoRecurso.PRESTIGIO]:
		rec[tipo] = RECURSOS_MODO_PRUEBA
	datos["poblacion_maxima"] = maxi(int(datos["poblacion_maxima"]), POBLACION_MODO_PRUEBA)
	if EventBus != null:
		for tipo: int in [TipoRecurso.COMIDA, TipoRecurso.MADERA, TipoRecurso.ORO, TipoRecurso.PRESTIGIO]:
			EventBus.notificar_recurso_cambiado(tipo, RECURSOS_MODO_PRUEBA, equipo_id)
		EventBus.notificar_recursos_actualizados(rec.duplicate(), equipo_id)
		_notificar_poblacion(equipo_id)

func obtener_recurso(tipo: int, equipo_id: int = 0) -> int:
	var recursos: Dictionary = _obtener_diccionario_recursos(equipo_id)
	return int(recursos[tipo]) if recursos.has(tipo) else 0

func obtener_todos(equipo_id: int = 0) -> Dictionary:
	return _obtener_diccionario_recursos(equipo_id).duplicate()

func agregar_recurso(tipo: int, cantidad: int, equipo_id: int = 0) -> void:
	var recursos: Dictionary = _obtener_diccionario_recursos(equipo_id)
	if cantidad <= 0 or not recursos.has(tipo): return
	var nueva: int = RECURSOS_MODO_PRUEBA if _es_modo_prueba_jugador(equipo_id) else (int(recursos[tipo]) + cantidad)
	recursos[tipo] = nueva
	if EventBus != null:
		EventBus.notificar_recurso_cambiado(tipo, nueva, equipo_id)
		EventBus.notificar_recursos_actualizados(recursos.duplicate(), equipo_id)

func tiene_recursos(costos: Dictionary, equipo_id: int = 0) -> bool:
	if _es_modo_prueba_jugador(equipo_id): return true
	for tipo_var: Variant in costos.keys():
		var costo: int = int(costos[tipo_var])
		if costo > 0 and obtener_recurso(int(tipo_var), equipo_id) < costo: return false
	return true

func gastar_recursos(costos: Dictionary, equipo_id: int = 0) -> bool:
	if _es_modo_prueba_jugador(equipo_id):
		aplicar_modo_prueba(equipo_id)
		return true
	if not tiene_recursos(costos, equipo_id):
		if equipo_id == 0 and GestorAudio != null: GestorAudio.reproducir_ui("ui_error_recursos", 0.15)
		return false
	var recursos: Dictionary = _obtener_diccionario_recursos(equipo_id)
	var hubo_cambio: bool = false
	for tipo_var: Variant in costos.keys():
		var tipo: int = int(tipo_var)
		var costo: int = int(costos[tipo_var])
		if costo <= 0 or not recursos.has(tipo): continue
		var nueva: int = int(recursos[tipo]) - costo
		recursos[tipo] = nueva
		hubo_cambio = true
		if EventBus != null: EventBus.notificar_recurso_cambiado(tipo, nueva, equipo_id)
	if hubo_cambio and EventBus != null:
		EventBus.notificar_recursos_actualizados(recursos.duplicate(), equipo_id)
	return true

func obtener_poblacion_actual(equipo_id: int = 0) -> int:
	return int(_asegurar_equipo(equipo_id)["poblacion_actual"])

func obtener_poblacion_maxima(equipo_id: int = 0) -> int:
	var maxima: int = int(_asegurar_equipo(equipo_id)["poblacion_maxima"])
	return maxi(maxima, POBLACION_MODO_PRUEBA) if _es_modo_prueba_jugador(equipo_id) else maxima

func obtener_tope_poblacion(equipo_id: int = 0) -> int:
	var centros: int = int(_asegurar_equipo(equipo_id).get("centros_urbanos", 0))
	return TOPE_POBLACION_EXPANDIDO if centros >= 2 else tope_poblacion_global

func registrar_centro_urbano(equipo_id: int, delta: int) -> void:
	var datos: Dictionary = _asegurar_equipo(equipo_id)
	datos["centros_urbanos"] = maxi(int(datos.get("centros_urbanos", 0)) + delta, 0)
	_recalcular_maxima(datos, equipo_id)

func agregar_capacidad_poblacion(cantidad: int, equipo_id: int = 0) -> void:
	if cantidad <= 0: return
	var datos: Dictionary = _asegurar_equipo(equipo_id)
	datos["capacidad_bruta"] = int(datos["capacidad_bruta"]) + cantidad
	_recalcular_maxima(datos, equipo_id)

func remover_capacidad_poblacion(cantidad: int, equipo_id: int = 0) -> void:
	if cantidad <= 0: return
	var datos: Dictionary = _asegurar_equipo(equipo_id)
	datos["capacidad_bruta"] = maxi(int(datos["capacidad_bruta"]) - cantidad, 0)
	_recalcular_maxima(datos, equipo_id)

func _recalcular_maxima(datos: Dictionary, equipo_id: int) -> void:
	var limite: int = mini(int(datos["capacidad_bruta"]), obtener_tope_poblacion(equipo_id))
	datos["poblacion_maxima"] = maxi(limite, POBLACION_MODO_PRUEBA) if _es_modo_prueba_jugador(equipo_id) else limite
	_notificar_poblacion(equipo_id)

func hay_espacio_poblacion(costo: int = 1, equipo_id: int = 0) -> bool:
	return costo <= 0 or (obtener_poblacion_actual(equipo_id) + costo <= obtener_poblacion_maxima(equipo_id))

func agregar_poblacion(cantidad: int, equipo_id: int = 0) -> bool:
	if cantidad <= 0: return true
	if not hay_espacio_poblacion(cantidad, equipo_id): return false
	var datos: Dictionary = _asegurar_equipo(equipo_id)
	datos["poblacion_actual"] = int(datos["poblacion_actual"]) + cantidad
	_notificar_poblacion(equipo_id)
	return true

func liberar_poblacion(cantidad: int, equipo_id: int = 0) -> void:
	if cantidad <= 0: return
	var datos: Dictionary = _asegurar_equipo(equipo_id)
	datos["poblacion_actual"] = maxi(int(datos["poblacion_actual"]) - cantidad, 0)
	_notificar_poblacion(equipo_id)

func _es_modo_prueba_jugador(equipo_id: int) -> bool:
	return equipo_id == 0 and GameState != null and GameState.modo_prueba

func _asegurar_equipo(equipo_id: int) -> Dictionary:
	if not _equipos.has(equipo_id):
		var es_qa: bool = _es_modo_prueba_jugador(equipo_id)
		_equipos[equipo_id] = {
			"recursos": {
				TipoRecurso.COMIDA: RECURSOS_MODO_PRUEBA if es_qa else 200,
				TipoRecurso.MADERA: RECURSOS_MODO_PRUEBA if es_qa else 200,
				TipoRecurso.ORO: RECURSOS_MODO_PRUEBA if es_qa else 100,
				TipoRecurso.PRESTIGIO: RECURSOS_MODO_PRUEBA if es_qa else 0,
			},
			"poblacion_actual": 0,
			"poblacion_maxima": POBLACION_MODO_PRUEBA if es_qa else 0,
			"capacidad_bruta": 0,
			"centros_urbanos": 0,
		}
	return _equipos[equipo_id] as Dictionary

func _obtener_diccionario_recursos(equipo_id: int) -> Dictionary:
	return _asegurar_equipo(equipo_id)["recursos"] as Dictionary

func _notificar_poblacion(equipo_id: int) -> void:
	if EventBus != null:
		EventBus.notificar_poblacion_actualizada(obtener_poblacion_actual(equipo_id), obtener_poblacion_maxima(equipo_id), equipo_id)
