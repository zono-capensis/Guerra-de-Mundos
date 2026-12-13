class_name ComponenteAvanceEdad
extends Node

## Gestiona el progreso temporal de avance de edad desde el CentroUrbano.

signal progreso_avance_cambiado(avanzando: bool, progreso_normalizado: float)

@export var tiempo_avance: float = 6.0

var _avanzando: bool = false
var _esperando_eleccion: bool = false
var _progreso_actual: float = 0.0


func _ready() -> void:
	if EventBus != null:
		EventBus.patrocinador_seleccionado.connect(_al_elegir_patrocinador)


func _exit_tree() -> void:
	if EventBus != null and EventBus.patrocinador_seleccionado.is_connected(_al_elegir_patrocinador):
		EventBus.patrocinador_seleccionado.disconnect(_al_elegir_patrocinador)


func esta_avanzando() -> bool:
	return _avanzando or _esperando_eleccion


func obtener_progreso_normalizado() -> float:
	if _esperando_eleccion:
		return 1.0
	if not _avanzando:
		return 0.0
	return clampf(_progreso_actual / maxf(tiempo_avance, 0.1), 0.0, 1.0)


func iniciar_avance() -> bool:
	if _avanzando or _esperando_eleccion or EdadManager == null or ResourceManager == null:
		return false
	if not EdadManager.puede_avanzar_edad():
		return false
	var costos: Dictionary = EdadManager.obtener_costos_siguiente_edad()
	if costos.is_empty() or not ResourceManager.tiene_recursos(costos):
		return false
	if not ResourceManager.gastar_recursos(costos):
		return false
	_avanzando = true
	_progreso_actual = 0.0
	progreso_avance_cambiado.emit(true, 0.0)
	return true


func _physics_process(delta: float) -> void:
	if not _avanzando:
		return
	_progreso_actual += delta
	if _progreso_actual >= maxf(tiempo_avance, 0.1):
		_avanzando = false
		_esperando_eleccion = true
		_progreso_actual = 0.0
		progreso_avance_cambiado.emit(true, 1.0)
		if EdadManager != null:
			EdadManager.solicitar_eleccion_patrocinador()
		return
	progreso_avance_cambiado.emit(true, obtener_progreso_normalizado())


func _al_elegir_patrocinador(_patrocinador: DatosPatrocinador) -> void:
	_esperando_eleccion = false
	progreso_avance_cambiado.emit(false, 0.0)
