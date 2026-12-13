extends Node

## Gestor del ciclo de partida: Victoria/Derrota, reinicio en mapa y regreso al Menú Principal.

const RUTA_MENU_PRINCIPAL: String = "res://src/ui/menu_principal.tscn"

var partida_activa: bool = true
var victoria_jugador: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if EventBus != null:
		EventBus.centro_urbano_destruido.connect(_al_destruirse_centro_urbano)


func _exit_tree() -> void:
	if EventBus != null and EventBus.centro_urbano_destruido.is_connected(_al_destruirse_centro_urbano):
		EventBus.centro_urbano_destruido.disconnect(_al_destruirse_centro_urbano)


func iniciar_partida_en_mapa(ruta_mapa: String) -> void:
	if ruta_mapa.is_empty():
		return
	_reiniciar_sistemas_partida()
	get_tree().change_scene_to_file(ruta_mapa)


func reiniciar_partida() -> void:
	_reiniciar_sistemas_partida()
	get_tree().reload_current_scene()


func ir_a_menu_principal() -> void:
	_reiniciar_sistemas_partida()
	if CivilizacionManager != null:
		CivilizacionManager.civilizacion_preseleccionada = false
	get_tree().change_scene_to_file(RUTA_MENU_PRINCIPAL)


func _reiniciar_sistemas_partida() -> void:
	get_tree().paused = false
	partida_activa = true
	victoria_jugador = false
	if ResourceManager != null:
		ResourceManager.reiniciar()
	if EdadManager != null:
		EdadManager.reiniciar()
	if TecnologiaManager != null:
		TecnologiaManager.reiniciar()


func _al_destruirse_centro_urbano(equipo_id: int) -> void:
	if not partida_activa:
		return
	partida_activa = false
	victoria_jugador = (equipo_id != 0)
	get_tree().paused = true
	if EventBus != null:
		EventBus.notificar_partida_finalizada(victoria_jugador)
