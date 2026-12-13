extends Node

## Gestor global de tecnologías investigadas y multiplicadores de mejora por equipo.

var _equipos: Dictionary = {}


func _ready() -> void:
	_asegurar_equipo(0)
	_asegurar_equipo(1)


func esta_investigada(id_tecnologia: String, equipo_id: int = 0) -> bool:
	if id_tecnologia.is_empty():
		return false
	var investigadas: Dictionary = _asegurar_equipo(equipo_id)["investigadas"] as Dictionary
	return bool(investigadas.get(id_tecnologia, false))


func esta_en_progreso(id_tecnologia: String, equipo_id: int = 0) -> bool:
	if id_tecnologia.is_empty():
		return false
	var en_progreso: Dictionary = _asegurar_equipo(equipo_id)["en_progreso"] as Dictionary
	return bool(en_progreso.get(id_tecnologia, false))


func marcar_en_progreso(id_tecnologia: String, activo: bool, equipo_id: int = 0) -> void:
	if id_tecnologia.is_empty():
		return
	var en_progreso: Dictionary = _asegurar_equipo(equipo_id)["en_progreso"] as Dictionary
	if activo:
		en_progreso[id_tecnologia] = true
	else:
		en_progreso.erase(id_tecnologia)


func registrar_investigacion_completada(datos: DatosTecnologia, equipo_id: int = 0) -> void:
	if datos == null or datos.id_tecnologia.is_empty():
		return
	if esta_investigada(datos.id_tecnologia, equipo_id):
		return
	var estado: Dictionary = _asegurar_equipo(equipo_id)
	(estado["investigadas"] as Dictionary)[datos.id_tecnologia] = true
	(estado["en_progreso"] as Dictionary).erase(datos.id_tecnologia)
	match datos.tipo_mejora:
		DatosTecnologia.TipoMejora.VELOCIDAD_RECOLECCION:
			estado["bono_recoleccion"] = float(estado["bono_recoleccion"]) + datos.valor_mejora
		DatosTecnologia.TipoMejora.DANO_TROPAS:
			estado["bono_dano_tropas"] = float(estado["bono_dano_tropas"]) + datos.valor_mejora
		DatosTecnologia.TipoMejora.SALUD_TROPAS:
			estado["bono_salud_tropas"] = float(estado["bono_salud_tropas"]) + datos.valor_mejora
		DatosTecnologia.TipoMejora.DANO_DEFENSAS:
			estado["bono_dano_defensas"] = float(estado["bono_dano_defensas"]) + datos.valor_mejora
	if EventBus != null:
		EventBus.notificar_tecnologia_completada(datos, equipo_id)


func obtener_multiplicador_recoleccion(equipo_id: int = 0) -> float:
	return 1.0 + float(_asegurar_equipo(equipo_id)["bono_recoleccion"])


func obtener_multiplicador_dano(equipo_id: int = 0) -> float:
	return 1.0 + float(_asegurar_equipo(equipo_id)["bono_dano_tropas"])


func obtener_multiplicador_salud(equipo_id: int = 0) -> float:
	return 1.0 + float(_asegurar_equipo(equipo_id)["bono_salud_tropas"])


func obtener_multiplicador_dano_defensas(equipo_id: int = 0) -> float:
	return 1.0 + float(_asegurar_equipo(equipo_id)["bono_dano_defensas"])


func reiniciar() -> void:
	_equipos.clear()
	_asegurar_equipo(0)
	_asegurar_equipo(1)


func _asegurar_equipo(equipo_id: int) -> Dictionary:
	if not _equipos.has(equipo_id):
		_equipos[equipo_id] = {
			"investigadas": {},
			"en_progreso": {},
			"bono_recoleccion": 0.0,
			"bono_dano_tropas": 0.0,
			"bono_salud_tropas": 0.0,
			"bono_dano_defensas": 0.0,
		}
	return _equipos[equipo_id] as Dictionary
