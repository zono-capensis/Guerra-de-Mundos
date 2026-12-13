extends Node

## Gestor de ciclo de partida: 1v1/2v2, bandos aliados, 4 colores, dificultad IA, Modo Prueba y fin.

enum DificultadIA { FACIL = 0, NORMAL = 1, DIFICIL = 2 }
enum ModoPartida { MODO_1V1 = 0, MODO_2V2 = 1 }

const RUTA_MENU_PRINCIPAL: String = "res://src/ui/menu_principal.tscn"
const COLOR_JUGADOR_0: Color = Color(0.16, 0.45, 0.92, 1.0)
const COLOR_JUGADOR_1_ALIADO: Color = Color(0.12, 0.78, 0.85, 1.0)
const COLOR_ENEMIGO_ROJO: Color = Color(0.88, 0.18, 0.18, 1.0)
const COLOR_ENEMIGO_NARANJA: Color = Color(0.92, 0.45, 0.12, 1.0)

@export var modo_prueba: bool = false
var dificultad_ia: int = DificultadIA.NORMAL
var modo_partida: int = ModoPartida.MODO_1V1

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


func establecer_modo_partida(modo: int) -> void:
	modo_partida = clampi(modo, ModoPartida.MODO_1V1, ModoPartida.MODO_2V2)


func es_modo_2v2() -> bool:
	return modo_partida == ModoPartida.MODO_2V2


func obtener_bando(jugador_id: int) -> int:
	if jugador_id < 0:
		return -1
	if es_modo_2v2():
		return 0 if jugador_id <= 1 else 1
	return 0 if jugador_id == 0 else 1


func son_aliados(jugador_a: int, jugador_b: int) -> bool:
	return jugador_a >= 0 and jugador_b >= 0 and obtener_bando(jugador_a) == obtener_bando(jugador_b)


func son_enemigos(jugador_a: int, jugador_b: int) -> bool:
	return jugador_a >= 0 and jugador_b >= 0 and obtener_bando(jugador_a) != obtener_bando(jugador_b)


func obtener_color_jugador(jugador_id: int) -> Color:
	if es_modo_2v2():
		match jugador_id:
			0: return COLOR_JUGADOR_0
			1: return COLOR_JUGADOR_1_ALIADO
			2: return COLOR_ENEMIGO_ROJO
			3: return COLOR_ENEMIGO_NARANJA
			_: return COLOR_ENEMIGO_ROJO
	return COLOR_JUGADOR_0 if jugador_id == 0 else COLOR_ENEMIGO_ROJO


func obtener_multiplicador_recoleccion_ia() -> float:
	if dificultad_ia == DificultadIA.FACIL: return 0.85
	if dificultad_ia == DificultadIA.DIFICIL: return 1.25
	return 1.0


func establecer_modo_prueba(activo: bool) -> void:
	modo_prueba = activo
	if modo_prueba and ResourceManager != null:
		ResourceManager.aplicar_modo_prueba(0)
	if EventBus != null:
		EventBus.notificar_modo_prueba_cambiado(modo_prueba)


func iniciar_partida_en_mapa(ruta_mapa: String) -> void:
	if ruta_mapa.is_empty(): return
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
	if ResourceManager != null: ResourceManager.reiniciar()
	if EdadManager != null: EdadManager.reiniciar()
	if TecnologiaManager != null: TecnologiaManager.reiniciar()
	if ResourceLoader.exists("res://src/systems/sistema_comercio_aom.gd"):
		var com: GDScript = load("res://src/systems/sistema_comercio_aom.gd") as GDScript
		if com != null: com.call("reiniciar_tasas")


func _al_destruirse_centro_urbano(equipo_id: int) -> void:
	if not partida_activa: return
	var bando_afectado: int = obtener_bando(equipo_id)
	for nodo: Node in get_tree().get_nodes_in_group(CentroUrbano.GRUPO_PUNTO_ENTREGA):
		var c: CentroUrbano = nodo as CentroUrbano
		if c != null and is_instance_valid(c) and not c.is_queued_for_deletion() and obtener_bando(c.equipo_id) == bando_afectado:
			var s: ComponenteSalud = BuscadorEntornoRTS.buscar_componente_salud(c)
			if s == null or s.esta_vivo():
				return
	partida_activa = false
	victoria_jugador = (bando_afectado != 0)
	get_tree().paused = true
	if EventBus != null:
		EventBus.notificar_partida_finalizada(victoria_jugador)
