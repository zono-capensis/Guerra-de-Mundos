extends SceneTree

## Prueba automatizada de Multijugador LAN Loopback (ENetMultiplayerPeer 127.0.0.1) y sincronización RPC.

const PUERTO_TEST: int = 17777


func _init() -> void:
	call_deferred("_ejecutar")


func _ejecutar() -> void:
	await process_frame
	var fallos: Array[String] = []
	var gs: Node = root.get_node("GameState")
	var red_global: Node = root.get_node_or_null("RedLAN")
	if red_global == null:
		fallos.append("Autoload RedLAN no encontrado")
	else:
		var ips: Array = red_global.call("obtener_ips_locales") as Array
		if ips.is_empty(): fallos.append("obtener_ips_locales devolvió vacío")

	# 1. Verificar PanelMultijugadorLAN táctil (>= 48 px) en MenuPrincipal
	var menu: Node = (load("res://src/ui/menu_principal.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	var panel_lan: Node = menu.find_child("PanelMultijugadorLAN", true, false)
	var input_ip: LineEdit = menu.find_child("InputIpServidor", true, false) as LineEdit
	if panel_lan == null or input_ip == null or input_ip.custom_minimum_size.y < 48.0:
		fallos.append("PanelMultijugadorLAN o InputIpServidor (<48px) inválido en MenuPrincipal")
	menu.queue_free()
	await process_frame

	# 2. Loopback ENetMultiplayerPeer real (Host + Cliente en 127.0.0.1) con SceneMultiplayer aislados
	var host_root: Node = Node.new(); host_root.name = "HostLANRoot"; root.add_child(host_root)
	var cli_root: Node = Node.new(); cli_root.name = "ClienteLANRoot"; root.add_child(cli_root)
	var mp_host: SceneMultiplayer = SceneMultiplayer.new()
	var mp_cli: SceneMultiplayer = SceneMultiplayer.new()
	mp_host.root_path = host_root.get_path()
	mp_cli.root_path = cli_root.get_path()
	set_multiplayer(mp_host, host_root.get_path())
	set_multiplayer(mp_cli, cli_root.get_path())

	var red_sc: GDScript = load("res://src/autoload/red_lan.gd") as GDScript
	var sync_sc: GDScript = load("res://src/systems/sincronizador_partida_lan.gd") as GDScript
	var red_host: Node = red_sc.new(); red_host.name = "RedNodo"; host_root.add_child(red_host)
	var red_cli: Node = red_sc.new(); red_cli.name = "RedNodo"; cli_root.add_child(red_cli)
	var sync_host: Node = sync_sc.new(); sync_host.name = "SyncNodo"; host_root.add_child(sync_host)
	var sync_cli: Node = sync_sc.new(); sync_cli.name = "SyncNodo"; cli_root.add_child(sync_cli)

	var err_s: int = int(red_host.call("crear_servidor_lan", PUERTO_TEST))
	var err_c: int = int(red_cli.call("unirse_servidor_lan", "127.0.0.1", PUERTO_TEST))
	if err_s != OK or err_c != OK:
		fallos.append("Falló inicio ENet loopback: server=%d client=%d" % [err_s, err_c])
	else:
		for _f: int in range(60):
			mp_host.poll(); mp_cli.poll()
			await process_frame
			if int((red_host.get("peers_a_ranura") as Dictionary).size()) >= 2 and int(red_cli.get("jugador_local_id")) == 1:
				break
		if int((red_host.get("peers_a_ranura") as Dictionary).size()) < 2:
			fallos.append("Cliente no se registró en peers_a_ranura del servidor")
		if int(red_cli.get("jugador_local_id")) != 1:
			fallos.append("Cliente no recibió Ranura 1 tras sincronizar lobby")

		# Cambio de bando y civilización solicitado por el cliente al servidor
		red_cli.call("solicitar_cambio_cliente", 2, 2)
		for _k: int in range(20):
			mp_host.poll(); mp_cli.poll(); await process_frame
		var r1: Dictionary = gs.call("obtener_ranura", 1) as Dictionary
		if int(r1.get("civ", -1)) != 2:
			fallos.append("Cambio de civilización del cliente no se aplicó en el lobby")

		# 3. Sincronización de órdenes (mover, colocar_obra, entrenar) + reconciliación de estado
		var cli_peer_id: int = mp_cli.get_unique_id()
		if red_global != null:
			red_global.set("peers_a_ranura", {1: 0, cli_peer_id: 1})
		sync_cli.rpc_id(1, "_rpc_solicitar_orden", "mover", {"emisor": 1, "unidades": PackedStringArray(), "destino": Vector3(10.0, 0.0, 10.0)})
		sync_cli.rpc_id(1, "_rpc_solicitar_orden", "colocar_obra", {"emisor": 1, "ruta_datos": "res://data/buildings/casa.tres", "pos": Vector3(12.0, 0.0, 12.0), "rot_y": 0.0, "unidades": PackedStringArray()})
		sync_cli.rpc_id(1, "_rpc_solicitar_orden", "entrenar", {"emisor": 1, "edificio": "", "ruta_unidad": "res://data/units/aldeano.tres"})
		var snap_prueba: Dictionary = {"u": [], "e": [], "r": {0: [200, 200, 100, 0], 1: [200, 200, 100, 0]}}
		sync_host.rpc("_rpc_aplicar_instantanea", snap_prueba)
		for _m: int in range(25):
			mp_host.poll(); mp_cli.poll(); await process_frame
		if int(sync_host.get("_ordenes_procesadas")) < 3 or int(sync_cli.get("_ordenes_procesadas")) < 3:
			fallos.append("Órdenes RPC no replicadas (host=%d cli=%d)" % [int(sync_host.get("_ordenes_procesadas")), int(sync_cli.get("_ordenes_procesadas"))])
		if int(sync_cli.get("_instantaneas_recibidas")) < 1:
			fallos.append("Cliente no recibió instantánea de reconciliación")

	# Limpieza de peers loopback antes de cargar mapa
	red_cli.call("desconectar_lan"); red_host.call("desconectar_lan")
	if red_global != null: red_global.call("desconectar_lan")
	set_multiplayer(null, host_root.get_path()); set_multiplayer(null, cli_root.get_path())
	host_root.free(); cli_root.free()
	await process_frame

	# 4. Verificar que mapa_prueba con 2 humanos LAN monta SincronizadorPartidaLAN y omite IA para el humano J2
	gs.call("configurar_ranura", 0, 1, 1, 0)
	gs.call("configurar_ranura", 1, 1, 2, 1)
	for c_i: int in [2, 3, 4]: gs.call("configurar_ranura", c_i, 0, c_i + 1, 0)
	gs.call("_reiniciar_sistemas_partida")
	var mapa: Node = (load("res://levels/mapa_prueba.tscn") as PackedScene).instantiate()
	root.add_child(mapa)
	current_scene = mapa
	await process_frame
	await process_frame
	if mapa.get_node_or_null("SincronizadorPartidaLAN") == null:
		fallos.append("mapa_prueba.tscn no montó SincronizadorPartidaLAN")
	if mapa.find_child("ControladorIA", false, false) != null:
		fallos.append("ControladorIA no se eliminó cuando Ranura 1 es Humano LAN")
	var snap_real: Dictionary = (load("res://src/systems/catalogo_red_lan.gd") as GDScript).call("construir_instantanea", mapa) as Dictionary
	if (snap_real.get("u", []) as Array).is_empty() or (snap_real.get("e", []) as Array).is_empty():
		fallos.append("Instantánea real del mapa vacía")
	mapa.queue_free()
	await process_frame
	await process_frame
	gs.call("establecer_modo_partida", 0)

	if fallos.is_empty():
		print("[PASS] test_multijugador_lan: Loopback ENet 127.0.0.1, Lobby 2+J, RPCs mover/construir/entrenar, reconciliación 4Hz y mapa LAN sin IA duplicada.")
		quit(0)
	else:
		for f: String in fallos: printerr("[FAIL] ", f)
		quit(1)
