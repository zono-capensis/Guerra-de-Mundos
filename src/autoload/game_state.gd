extends Node

## Gestor del ciclo de partida: detecta Victoria/Derrota, pausa la simulación y reinicia limpio.

var partida_activa: bool = true
var victoria_jugador: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if EventBus != null:
		EventBus.centro_urbano_destruido.connect(_al_destruirse_centro_urbano)


func _exit_tree() -> void:
	if EventBus != null and EventBus.centro_urbano_destruido.is_connected(_al_destruirse_centro_urbano):
		EventBus.centro_urbano_destruido.disconnect(_al_destruirse_centro_urbano)


func reiniciar_partida() -> void:
	get_tree().paused = false
	partida_activa = true
	victoria_jugador = false
	if ResourceManager != null:
		ResourceManager.reiniciar()
	if EdadManager != null:
		EdadManager.reiniciar()
	if TecnologiaManager != null:
		TecnologiaManager.reiniciar()
	get_tree().reload_current_scene()


func _al_destruirse_centro_urbano(equipo_id: int) -> void:
	if not partida_activa:
		return
	partida_activa = false
	victoria_jugador = (equipo_id != 0)
	get_tree().paused = true
	if EventBus != null:
		EventBus.notificar_partida_finalizada(victoria_jugador)
