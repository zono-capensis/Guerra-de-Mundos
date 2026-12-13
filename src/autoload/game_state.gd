extends Node

## Gestor del ciclo de partida: dificultad IA, Modo Prueba, Victoria/Derrota y navegación.

enum DificultadIA { FACIL = 0, NORMAL = 1, DIFICIL = 2 }

const RUTA_MENU_PRINCIPAL: String = "res://src/ui/menu_principal.tscn"

@export var modo_prueba: bool = false
var dificultad_ia: int = DificultadIA.NORMAL

var partida_activa: bool = true
var victoria_jugador: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if EventBus != null:
		EventBus.centro_urbano_destruido.connect(_al_destruirse_centro_urbano)


func _exit_tree() -> void:
	if EventBus != null and EventBus.centro_urbano_destruido.is_connected(_al_destruirse_centro_urbano):
		EventBus.centro_urbano_destruido.disconnect(_al_destruirse_centro_urbano)


func establecer_dificultad_ia(dificultad: int) -> void:
	dificultad_ia = clampi(dificultad, DificultadIA.FACIL, DificultadIA.DIFICIL)


func obtener_multiplicador_recoleccion_ia() -> float:
	if dificultad_ia == DificultadIA.FACIL:
		return 0.85
	if dificultad_ia == DificultadIA.DIFICIL:
		return 1.25
	return 1.0


func establecer_modo_prueba(activo: bool) -> void:
	modo_prueba = activo
	if modo_prueba and ResourceManager != null:
		ResourceManager.aplicar_modo_prueba(0)
	if EventBus != null:
		EventBus.notificar_modo_prueba_cambiado(modo_prueba)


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
	for nodo: Node in get_tree().get_nodes_in_group(CentroUrbano.GRUPO_PUNTO_ENTREGA):
		var c: CentroUrbano = nodo as CentroUrbano
		if c != null and is_instance_valid(c) and not c.is_queued_for_deletion() and c.equipo_id == equipo_id:
			var s: ComponenteSalud = BuscadorEntornoRTS.buscar_componente_salud(c)
			if s == null or s.esta_vivo():
				return
	partida_activa = false
	victoria_jugador = (equipo_id != 0)
	get_tree().paused = true
	if EventBus != null:
		EventBus.notificar_partida_finalizada(victoria_jugador)
