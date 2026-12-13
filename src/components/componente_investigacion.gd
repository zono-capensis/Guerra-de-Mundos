class_name ComponenteInvestigacion
extends Node

## Componente reutilizable que gestiona investigaciones tecnológicas en un edificio.

@export var tecnologias_disponibles: Array[DatosTecnologia] = []
@export var rutas_tecnologias: Array[String] = []

var _edificio: Node3D = null
var _tecnologia_actual: DatosTecnologia = null
var _progreso_actual: float = 0.0


func _ready() -> void:
	_edificio = get_parent() as Node3D
	if tecnologias_disponibles.is_empty():
		for ruta: String in rutas_tecnologias:
			var ficha: DatosTecnologia = load(ruta) as DatosTecnologia
			if ficha != null:
				tecnologias_disponibles.append(ficha)


func _exit_tree() -> void:
	if _tecnologia_actual != null and TecnologiaManager != null:
		TecnologiaManager.marcar_en_progreso(_tecnologia_actual.id_tecnologia, false, _obtener_equipo())
	_tecnologia_actual = null


func _process(delta: float) -> void:
	if _tecnologia_actual == null:
		return
	var duracion: float = maxf(_tecnologia_actual.tiempo_investigacion, 0.1)
	var factor_qa: float = 15.0 if (_obtener_equipo() == 0 and GameState != null and GameState.modo_prueba) else 1.0
	_progreso_actual += delta * factor_qa
	if _progreso_actual >= duracion:
		var completada: DatosTecnologia = _tecnologia_actual
		_tecnologia_actual = null
		_progreso_actual = 0.0
		if TecnologiaManager != null:
			TecnologiaManager.registrar_investigacion_completada(completada, _obtener_equipo())
		if EventBus != null and _edificio != null:
			EventBus.notificar_tecnologia_progreso(_edificio, null, 0.0)
		return
	if EventBus != null and _edificio != null:
		EventBus.notificar_tecnologia_progreso(_edificio, _tecnologia_actual, obtener_progreso_normalizado())


func esta_investigando() -> bool:
	return _tecnologia_actual != null


func obtener_tecnologia_actual() -> DatosTecnologia:
	return _tecnologia_actual


func obtener_progreso_normalizado() -> float:
	if _tecnologia_actual == null:
		return 0.0
	return clampf(_progreso_actual / maxf(_tecnologia_actual.tiempo_investigacion, 0.1), 0.0, 1.0)


func puede_iniciar(datos: DatosTecnologia) -> bool:
	if datos == null or _tecnologia_actual != null or ResourceManager == null or TecnologiaManager == null:
		return false
	var equipo: int = _obtener_equipo()
	if TecnologiaManager.esta_investigada(datos.id_tecnologia, equipo):
		return false
	if TecnologiaManager.esta_en_progreso(datos.id_tecnologia, equipo):
		return false
	if equipo == 0 and EdadManager != null and EdadManager.edad_actual < datos.edad_minima:
		return false
	return ResourceManager.tiene_recursos(datos.obtener_diccionario_costos(), equipo)


func iniciar_investigacion(datos: DatosTecnologia) -> bool:
	if not puede_iniciar(datos):
		return false
	var equipo: int = _obtener_equipo()
	if not ResourceManager.gastar_recursos(datos.obtener_diccionario_costos(), equipo):
		return false
	_tecnologia_actual = datos
	_progreso_actual = 0.0
	TecnologiaManager.marcar_en_progreso(datos.id_tecnologia, true, equipo)
	if EventBus != null and _edificio != null:
		EventBus.notificar_tecnologia_progreso(_edificio, _tecnologia_actual, 0.0)
	return true


func cancelar_investigacion() -> bool:
	if _tecnologia_actual == null:
		return false
	var equipo: int = _obtener_equipo()
	var cancelada: DatosTecnologia = _tecnologia_actual
	_tecnologia_actual = null
	_progreso_actual = 0.0
	if TecnologiaManager != null:
		TecnologiaManager.marcar_en_progreso(cancelada.id_tecnologia, false, equipo)
	if ResourceManager != null:
		var costos: Dictionary = cancelada.obtener_diccionario_costos()
		for tipo_var: Variant in costos.keys():
			ResourceManager.agregar_recurso(int(tipo_var), int(costos[tipo_var]), equipo)
	if EventBus != null and _edificio != null:
		EventBus.notificar_tecnologia_progreso(_edificio, null, 0.0)
	return true


func _obtener_equipo() -> int:
	return maxi(BuscadorEntornoRTS.obtener_equipo(_edificio), 0)
