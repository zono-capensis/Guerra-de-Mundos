extends Node

## Autoload de red LAN (PC y Android) con ENetMultiplayerPeer, lobby de 5 ranuras y arranque sincronizado.

signal estado_red_cambiado(estado: String)
signal lobby_sincronizado()
signal partida_lan_iniciada(ruta_mapa: String)

enum ModoRed { LOCAL = 0, HOST = 1, CLIENTE = 2 }

const PUERTO_DEFECTO: int = 7777
const MAX_CLIENTES: int = 4

var modo_red: int = ModoRed.LOCAL
var jugador_local_id: int = 0
var indice_mapa_lobby: int = 0
var modo_qa_lobby: bool = false
var estado_texto: String = "Modo local (sin red)"
var peers_a_ranura: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_al_conectar_peer)
	multiplayer.peer_disconnected.connect(_al_desconectar_peer)
	multiplayer.connected_to_server.connect(_al_conectar_a_servidor)
	multiplayer.connection_failed.connect(_al_fallar_conexion)
	multiplayer.server_disconnected.connect(_al_desconectar_servidor)

func _exit_tree() -> void: desconectar_lan()
func esta_en_red() -> bool: return modo_red != ModoRed.LOCAL
func es_servidor() -> bool: return modo_red == ModoRed.LOCAL or (multiplayer.multiplayer_peer != null and multiplayer.is_server())
func obtener_jugador_local() -> int: return jugador_local_id if esta_en_red() else 0

func obtener_ips_locales() -> Array[String]:
	var ips: Array[String] = []
	for dir: String in IP.get_local_addresses():
		if dir.contains(":") or dir == "127.0.0.1" or dir == "0.0.0.0" or dir.begins_with("169.254.") or dir.begins_with("172.17."):
			continue
		if not ips.has(dir): ips.append(dir)
	if ips.is_empty(): ips.append("127.0.0.1")
	return ips

func crear_servidor_lan(puerto: int = PUERTO_DEFECTO) -> Error:
	desconectar_lan()
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(puerto, MAX_CLIENTES)
	if err != OK: _fijar_estado("Error al abrir puerto %d (código %d)" % [puerto, int(err)]); return err
	multiplayer.multiplayer_peer = peer
	modo_red = ModoRed.HOST; jugador_local_id = 0; peers_a_ranura = {1: 0}
	if GameState != null:
		var r0: Dictionary = GameState.obtener_ranura(0)
		GameState.configurar_ranura(0, GameState.ControlRanura.HUMANO, int(r0["bando"]), int(r0["civ"]))
	_fijar_estado("Sala LAN activa en %s:%d (1 humano)" % [obtener_ips_locales()[0], puerto])
	lobby_sincronizado.emit()
	return OK

func unirse_servidor_lan(ip: String, puerto: int = PUERTO_DEFECTO) -> Error:
	desconectar_lan()
	var destino: String = ip.strip_edges()
	if destino.is_empty(): _fijar_estado("Introduce una IP válida del anfitrión."); return ERR_INVALID_PARAMETER
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(destino, puerto)
	if err != OK: _fijar_estado("No se pudo conectar a %s:%d" % [destino, puerto]); return err
	multiplayer.multiplayer_peer = peer
	modo_red = ModoRed.CLIENTE; jugador_local_id = 1
	_fijar_estado("Conectando a %s:%d..." % [destino, puerto])
	return OK

func desconectar_lan() -> void:
	if multiplayer != null and multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close(); multiplayer.multiplayer_peer = null
	modo_red = ModoRed.LOCAL; jugador_local_id = 0; peers_a_ranura.clear()
	_fijar_estado("Modo local (sin red)"); lobby_sincronizado.emit()

func difundir_lobby_desde_host(indice_mapa: int = -1, modo_qa: Variant = null) -> void:
	if modo_red != ModoRed.HOST or not multiplayer.is_server(): return
	if indice_mapa >= 0: indice_mapa_lobby = indice_mapa
	if modo_qa is bool: modo_qa_lobby = bool(modo_qa)
	_rpc_recibir_lobby.rpc(_empaquetar_lobby())

func solicitar_cambio_cliente(nuevo_bando: int, nueva_civ: int) -> void:
	if modo_red == ModoRed.CLIENTE and multiplayer.multiplayer_peer != null:
		_rpc_solicitar_cambio_cliente.rpc_id(1, nuevo_bando, nueva_civ)

func iniciar_partida_lan(ruta_mapa: String) -> void:
	if modo_red != ModoRed.HOST or not multiplayer.is_server(): return
	_rpc_iniciar_partida.rpc(ruta_mapa, _empaquetar_lobby())

func obtener_peer_de_ranura(ranura: int) -> int:
	for pid_var: Variant in peers_a_ranura.keys():
		if int(peers_a_ranura[pid_var]) == ranura: return int(pid_var)
	return -1

func _empaquetar_lobby() -> Dictionary:
	var ranuras: Array[Dictionary] = []
	if GameState != null:
		for i: int in range(GameState.MAX_JUGADORES): ranuras.append(GameState.obtener_ranura(i).duplicate())
	return {"mapa": indice_mapa_lobby, "qa": modo_qa_lobby, "ranuras": ranuras, "peers": peers_a_ranura.duplicate()}

func _aplicar_lobby(payload: Dictionary) -> void:
	indice_mapa_lobby = int(payload.get("mapa", indice_mapa_lobby))
	modo_qa_lobby = bool(payload.get("qa", modo_qa_lobby))
	peers_a_ranura = (payload.get("peers", {}) as Dictionary).duplicate()
	var mi_id: int = multiplayer.get_unique_id() if multiplayer.multiplayer_peer != null else 1
	if peers_a_ranura.has(mi_id): jugador_local_id = int(peers_a_ranura[mi_id])
	if GameState != null:
		var lista: Array = payload.get("ranuras", []) as Array
		for i: int in range(mini(lista.size(), GameState.MAX_JUGADORES)):
			var r: Dictionary = lista[i] as Dictionary
			GameState.configurar_ranura(i, int(r["control"]), int(r["bando"]), int(r["civ"]))
		GameState.establecer_modo_prueba(modo_qa_lobby)
	if modo_red == ModoRed.CLIENTE: _fijar_estado("Conectado en Ranura J%d" % (jugador_local_id + 1))
	elif modo_red == ModoRed.HOST: _fijar_estado("Sala LAN activa (%d humanos)" % peers_a_ranura.size())
	lobby_sincronizado.emit()

@rpc("authority", "call_local", "reliable")
func _rpc_recibir_lobby(payload: Dictionary) -> void: _aplicar_lobby(payload)

@rpc("any_peer", "reliable")
func _rpc_solicitar_cambio_cliente(nuevo_bando: int, nueva_civ: int) -> void:
	if not multiplayer.is_server() or GameState == null: return
	var sender: int = multiplayer.get_remote_sender_id()
	if not peers_a_ranura.has(sender): return
	GameState.configurar_ranura(int(peers_a_ranura[sender]), GameState.ControlRanura.HUMANO, nuevo_bando, nueva_civ)
	difundir_lobby_desde_host()

@rpc("authority", "call_local", "reliable")
func _rpc_iniciar_partida(ruta_mapa: String, payload: Dictionary) -> void:
	_aplicar_lobby(payload)
	if CivilizacionManager != null and GameState != null:
		var civs: Array[DatosCivilizacion] = CivilizacionManager.obtener_todas_civilizaciones()
		for id_j: int in GameState.obtener_jugadores_activos():
			var c_idx: int = clampi(int(GameState.obtener_ranura(id_j)["civ"]), 0, maxi(civs.size() - 1, 0))
			if not civs.is_empty(): CivilizacionManager.establecer_civilizacion(id_j, civs[c_idx])
		CivilizacionManager.civilizacion_preseleccionada = true
	partida_lan_iniciada.emit(ruta_mapa)
	if GameState != null: GameState.iniciar_partida_en_mapa(ruta_mapa)
	else: get_tree().change_scene_to_file(ruta_mapa)

func _al_conectar_peer(peer_id: int) -> void:
	if not multiplayer.is_server() or GameState == null: return
	var libre: int = -1
	for i: int in range(1, GameState.MAX_JUGADORES):
		if obtener_peer_de_ranura(i) == -1: libre = i; break
	if libre == -1: return
	peers_a_ranura[peer_id] = libre
	var r: Dictionary = GameState.obtener_ranura(libre)
	GameState.configurar_ranura(libre, GameState.ControlRanura.HUMANO, int(r["bando"]), int(r["civ"]))
	difundir_lobby_desde_host()

func _al_desconectar_peer(peer_id: int) -> void:
	if not multiplayer.is_server() or not peers_a_ranura.has(peer_id): return
	var idx: int = int(peers_a_ranura[peer_id])
	peers_a_ranura.erase(peer_id)
	if GameState != null:
		var r: Dictionary = GameState.obtener_ranura(idx)
		var nuevo_ctrl: int = GameState.ControlRanura.CERRADO if get_tree().current_scene is MenuPrincipal else GameState.ControlRanura.IA_NORMAL
		GameState.configurar_ranura(idx, nuevo_ctrl, int(r["bando"]), int(r["civ"]))
	difundir_lobby_desde_host()

func _al_conectar_a_servidor() -> void: _fijar_estado("Conectado. Esperando datos de sala...")
func _al_fallar_conexion() -> void: desconectar_lan(); _fijar_estado("Error: no se pudo conectar con el anfitrión.")
func _al_desconectar_servidor() -> void:
	var en_juego: bool = get_tree().current_scene != null and not (get_tree().current_scene is MenuPrincipal)
	desconectar_lan(); _fijar_estado("Anfitrión desconectado.")
	if en_juego and GameState != null: GameState.ir_a_menu_principal()
func _fijar_estado(txt: String) -> void: estado_texto = txt; estado_red_cambiado.emit(txt)
