extends Node

## Gestor de partida: sala flexible hasta 5 jugadores, bandos/alianzas, 5 colores, QA y fin de partida.

enum DificultadIA { FACIL = 0, NORMAL = 1, DIFICIL = 2 }
enum ModoPartida { MODO_1V1 = 0, MODO_2V2 = 1 }
enum ControlRanura { CERRADO = 0, HUMANO = 1, IA_FACIL = 2, IA_NORMAL = 3, IA_DIFICIL = 4 }

const MAX_JUGADORES: int = 5
const RUTA_MENU_PRINCIPAL: String = "res://src/ui/menu_principal.tscn"
const COLORES_JUGADORES: Array[Color] = [
	Color(0.16, 0.45, 0.92, 1.0), # 0: Azul Real
	Color(0.88, 0.18, 0.18, 1.0), # 1: Rojo Carmesí
	Color(0.16, 0.72, 0.36, 1.0), # 2: Verde Esmeralda
	Color(0.62, 0.24, 0.86, 1.0), # 3: Púrpura Imperial
	Color(0.92, 0.62, 0.12, 1.0), # 4: Ámbar Dorado
]

@export var modo_prueba: bool = false
var dificultad_ia: int = DificultadIA.NORMAL
var modo_partida: int = ModoPartida.MODO_1V1
var ranuras_jugadores: Array[Dictionary] = []

var partida_activa: bool = true
var victoria_jugador: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_inicializar_ranuras_por_defecto()
	if EventBus != null:
		EventBus.centro_urbano_destruido.connect(_al_destruirse_centro_urbano)


func _exit_tree() -> void:
	if EventBus != null and EventBus.centro_urbano_destruido.is_connected(_al_destruirse_centro_urbano):
		EventBus.centro_urbano_destruido.disconnect(_al_destruirse_centro_urbano)


func _inicializar_ranuras_por_defecto() -> void:
	if ranuras_jugadores.size() == MAX_JUGADORES:
		return
	ranuras_jugadores = [
		{"control": ControlRanura.HUMANO, "bando": 1, "civ": 0},
		{"control": ControlRanura.IA_NORMAL, "bando": 2, "civ": 1},
		{"control": ControlRanura.CERRADO, "bando": 3, "civ": 2},
		{"control": ControlRanura.CERRADO, "bando": 4, "civ": 0},
		{"control": ControlRanura.CERRADO, "bando": 5, "civ": 1},
	]


func configurar_ranura(indice: int, control: int, bando: int, civ_idx: int) -> void:
	_inicializar_ranuras_por_defecto()
	if indice < 0 or indice >= MAX_JUGADORES: return
	var ctrl: int = ControlRanura.HUMANO if indice == 0 else clampi(control, ControlRanura.CERRADO, ControlRanura.IA_DIFICIL)
	ranuras_jugadores[indice] = {"control": ctrl, "bando": clampi(bando, 1, MAX_JUGADORES), "civ": clampi(civ_idx, 0, 2)}


func obtener_ranura(indice: int) -> Dictionary:
	_inicializar_ranuras_por_defecto()
	return ranuras_jugadores[clampi(indice, 0, MAX_JUGADORES - 1)] as Dictionary


func obtener_jugadores_activos() -> Array[int]:
	_inicializar_ranuras_por_defecto()
	var activos: Array[int] = []
	for i: int in range(MAX_JUGADORES):
		if int(ranuras_jugadores[i]["control"]) != ControlRanura.CERRADO:
			activos.append(i)
	return activos


func obtener_dificultad_jugador(jugador_id: int) -> int:
	var ctrl: int = int(obtener_ranura(jugador_id)["control"])
	if ctrl == ControlRanura.IA_FACIL: return DificultadIA.FACIL
	if ctrl == ControlRanura.IA_DIFICIL: return DificultadIA.DIFICIL
	if ctrl == ControlRanura.IA_NORMAL: return DificultadIA.NORMAL
	return dificultad_ia


func establecer_dificultad_ia(dificultad: int) -> void:
	dificultad_ia = clampi(dificultad, DificultadIA.FACIL, DificultadIA.DIFICIL)


func establecer_modo_partida(modo: int) -> void:
	_inicializar_ranuras_por_defecto()
	modo_partida = clampi(modo, ModoPartida.MODO_1V1, ModoPartida.MODO_2V2)
	if modo_partida == ModoPartida.MODO_2V2:
		configurar_ranura(0, ControlRanura.HUMANO, 1, int(ranuras_jugadores[0]["civ"]))
		configurar_ranura(1, ControlRanura.IA_NORMAL, 1, 1)
		configurar_ranura(2, ControlRanura.IA_NORMAL, 2, 2)
		configurar_ranura(3, ControlRanura.IA_NORMAL, 2, 0)
		configurar_ranura(4, ControlRanura.CERRADO, 5, 1)
	else:
		configurar_ranura(0, ControlRanura.HUMANO, 1, int(ranuras_jugadores[0]["civ"]))
		configurar_ranura(1, ControlRanura.IA_NORMAL, 2, int(ranuras_jugadores[1]["civ"]))
		for i: int in [2, 3, 4]:
			configurar_ranura(i, ControlRanura.CERRADO, i + 1, i % 3)


func es_modo_2v2() -> bool:
	return obtener_jugadores_activos().size() > 2


func obtener_bando(jugador_id: int) -> int:
	if jugador_id < 0 or jugador_id >= MAX_JUGADORES:
		return -1
	return int(obtener_ranura(jugador_id)["bando"])


func son_aliados(jugador_a: int, jugador_b: int) -> bool:
	return jugador_a >= 0 and jugador_b >= 0 and obtener_bando(jugador_a) == obtener_bando(jugador_b)


func son_enemigos(jugador_a: int, jugador_b: int) -> bool:
	return jugador_a >= 0 and jugador_b >= 0 and obtener_bando(jugador_a) != obtener_bando(jugador_b)


func obtener_color_jugador(jugador_id: int) -> Color:
	return COLORES_JUGADORES[clampi(jugador_id, 0, COLORES_JUGADORES.size() - 1)]


func obtener_multiplicador_recoleccion_ia(jugador_id: int = 1) -> float:
	var dif: int = obtener_dificultad_jugador(jugador_id)
	if dif == DificultadIA.FACIL: return 0.85
	if dif == DificultadIA.DIFICIL: return 1.25
	return 1.0


func establecer_modo_prueba(activo: bool) -> void:
	modo_prueba = activo
	if modo_prueba and ResourceManager != null: ResourceManager.aplicar_modo_prueba(0)
	if EventBus != null: EventBus.notificar_modo_prueba_cambiado(modo_prueba)


func iniciar_partida_en_mapa(ruta_mapa: String) -> void:
	if ruta_mapa.is_empty(): return
	_reiniciar_sistemas_partida()
	get_tree().change_scene_to_file(ruta_mapa)


func reiniciar_partida() -> void:
	_reiniciar_sistemas_partida()
	get_tree().reload_current_scene()


func ir_a_menu_principal() -> void:
	_reiniciar_sistemas_partida()
	if CivilizacionManager != null: CivilizacionManager.civilizacion_preseleccionada = false
	get_tree().change_scene_to_file(RUTA_MENU_PRINCIPAL)


func _reiniciar_sistemas_partida() -> void:
	get_tree().paused = false; partida_activa = true; victoria_jugador = false
	if ResourceManager != null: ResourceManager.reiniciar()
	if EdadManager != null: EdadManager.reiniciar()
	if TecnologiaManager != null: TecnologiaManager.reiniciar()
	if ResourceLoader.exists("res://src/systems/sistema_comercio_aom.gd"):
		var com: GDScript = load("res://src/systems/sistema_comercio_aom.gd") as GDScript
		if com != null: com.call("reiniciar_tasas")


func _al_destruirse_centro_urbano(_equipo_id: int) -> void:
	if not partida_activa: return
	var bando_humano: int = obtener_bando(RedLAN.obtener_jugador_local() if RedLAN != null else 0)
	var aliados_vivos: bool = false
	var enemigos_vivos: bool = false
	for nodo: Node in get_tree().get_nodes_in_group(CentroUrbano.GRUPO_PUNTO_ENTREGA):
		var c: CentroUrbano = nodo as CentroUrbano
		if c == null or not is_instance_valid(c) or c.is_queued_for_deletion(): continue
		var s: ComponenteSalud = BuscadorEntornoRTS.buscar_componente_salud(c)
		if s != null and not s.esta_vivo(): continue
		if obtener_bando(c.equipo_id) == bando_humano: aliados_vivos = true
		else: enemigos_vivos = true
	if aliados_vivos and enemigos_vivos:
		return
	partida_activa = false
	victoria_jugador = aliados_vivos
	get_tree().paused = true
	if EventBus != null: EventBus.notificar_partida_finalizada(victoria_jugador)
