extends SceneTree

## Suite automatizada de QA (5 escenarios reales) ejecutable con: godot --headless --path . --script res://tests/test_qa_completo.gd

const MAPAS_BIOMAS: Array[Dictionary] = [
	{"nombre": "Pradera", "ruta": "res://levels/mapa_prueba.tscn", "bioma": 0},
	{"nombre": "Paso de Montaña", "ruta": "res://levels/mapa_paso_montana.tscn", "bioma": 1},
	{"nombre": "Valle del Río", "ruta": "res://levels/mapa_valle_rio.tscn", "bioma": 2},
]

var _total_pass: int = 0
var _total_fail: int = 0


func _init() -> void:
	call_deferred("_ejecutar_suite")


func _ejecutar_suite() -> void:
	await process_frame
	await _escenario_1_menu_y_sala_5j()
	await _escenario_2_tres_biomas_5j()
	await _escenario_3_y_4_juego_completo()
	await _escenario_5_audio_y_pausa()
	print("RESUMEN_QA: PASS=%d FAIL=%d" % [_total_pass, _total_fail])
	quit(0 if _total_fail == 0 else 1)


func _reportar(nombre: String, fallos: Array[String]) -> void:
	if fallos.is_empty():
		_total_pass += 1
		print("[PASS] %s" % nombre)
	else:
		_total_fail += 1
		printerr("[FAIL] %s -> %s" % [nombre, " | ".join(fallos)])


func _escenario_1_menu_y_sala_5j() -> void:
	var fallos: Array[String] = []
	var gs: Node = root.get_node("GameState")
	var ps_menu: PackedScene = load("res://src/ui/menu_principal.tscn") as PackedScene
	var menu: Node = ps_menu.instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	# Probar configuración 1v2 y 2v2
	gs.call("establecer_modo_partida", 1)
	if (gs.call("obtener_jugadores_activos") as Array).size() != 4:
		fallos.append("Modo 2v2 no configuró 4 jugadores")
	gs.call("configurar_ranura", 0, 1, 1, 0)
	gs.call("configurar_ranura", 1, 3, 2, 1)
	gs.call("configurar_ranura", 2, 4, 2, 2)
	gs.call("configurar_ranura", 3, 0, 4, 0)
	gs.call("configurar_ranura", 4, 0, 5, 1)
	if (gs.call("obtener_jugadores_activos") as Array).size() != 3 or not bool(gs.call("son_aliados", 1, 2)):
		fallos.append("Configuración 1v2 inválida")
	# Configurar sala completa de 5 jugadores mezclando Griegos/Egipcios/Nórdicos
	gs.call("configurar_ranura", 0, 1, 1, 0)
	gs.call("configurar_ranura", 1, 2, 1, 1)
	gs.call("configurar_ranura", 2, 3, 2, 2)
	gs.call("configurar_ranura", 3, 4, 2, 0)
	gs.call("configurar_ranura", 4, 3, 3, 1)
	var activos: Array = gs.call("obtener_jugadores_activos") as Array
	if activos.size() != 5:
		fallos.append("Esperados 5 jugadores activos, actual=%d" % activos.size())
	var panel_ranuras: Node = menu.find_child("PanelRanuras", true, false)
	if panel_ranuras != null:
		panel_ranuras.call("refrescar")
	menu.queue_free()
	await process_frame
	_reportar("Escenario 1: Menú Principal y Sala de 5 Jugadores (1v2/2v2/5J)", fallos)


func _escenario_2_tres_biomas_5j() -> void:
	var fallos: Array[String] = []
	var gs: Node = root.get_node("GameState")
	for info: Dictionary in MAPAS_BIOMAS:
		gs.call("_reiniciar_sistemas_partida")
		var ps: PackedScene = load(String(info["ruta"])) as PackedScene
		var mapa: Node = ps.instantiate()
		root.add_child(mapa)
		current_scene = mapa
		await process_frame
		await process_frame
		var nombre_m: String = String(info["nombre"])
		var bioma: int = int(info["bioma"])
		var tcs: Array[Node] = get_nodes_in_group(&"punto_entrega_recursos")
		var centros_vivos: Array[Node3D] = []
		for n: Node in tcs:
			if n is Node3D and n.get_script() != null and String(n.get_script().resource_path).ends_with("centro_urbano.gd"):
				centros_vivos.append(n as Node3D)
		if centros_vivos.size() != 5:
			fallos.append("%s: esperados 5 Centros Urbanos, encontrados %d" % [nombre_m, centros_vivos.size()])
		for tc: Node3D in centros_vivos:
			var p: Vector3 = tc.global_position
			if bioma == 2 and absf(p.z) <= 8.0:
				fallos.append("%s: TC solapa con río en %s" % [nombre_m, str(p)])
			if bioma == 1 and absf(p.z) <= 8.5 and absf(p.x) >= 18.0 and absf(p.x) <= 106.0:
				fallos.append("%s: TC solapa con cordillera en %s" % [nombre_m, str(p)])
		var terreno_hex: Node = mapa.find_child("TerrenoHexKayKit", true, false)
		if terreno_hex == null or terreno_hex.get_child_count() == 0:
			fallos.append("%s: falta TerrenoHexKayKit MultiMeshInstance3D" % nombre_m)
		var asents: Array[Node] = get_nodes_in_group(&"asentamientos_neutrales")
		if asents.size() < 4:
			fallos.append("%s: esperados >=4 Asentamientos Neutrales, hay %d" % [nombre_m, asents.size()])
		mapa.queue_free()
		await process_frame
		await process_frame
	_reportar("Escenario 2: Carga de los 3 Biomas 260x260m con 5 Jugadores", fallos)


func _escenario_3_y_4_juego_completo() -> void:
	var gs: Node = root.get_node("GameState")
	gs.call("establecer_modo_partida", 0)
	gs.call("_reiniciar_sistemas_partida")
	var ps: PackedScene = load("res://levels/mapa_prueba.tscn") as PackedScene
	var mapa: Node = ps.instantiate()
	root.add_child(mapa)
	current_scene = mapa
	await process_frame
	await process_frame
	var qa_cls: GDScript = load("res://tests/qa_escenarios_juego.gd") as GDScript
	var res_3: Variant = qa_cls.call("ejecutar_economia_construccion_mercado", self, mapa)
	var fallos_3: Array[String] = res_3 as Array[String] if res_3 is Array else ["Error de ejecución en Escenario 3"]
	await process_frame
	_reportar("Escenario 3: Economía, Construcción, Templo Nórdico+Valquiria y Mercado+Llama", fallos_3)
	var res_4: Variant = qa_cls.call("ejecutar_seleccion_y_destruccion", mapa)
	var fallos_4: Array[String] = res_4 as Array[String] if res_4 is Array else ["Error de ejecución en Escenario 4"]
	await process_frame
	_reportar("Escenario 4: Selección Mixta, Filtrado HUD y Destrucción Segura", fallos_4)
	mapa.queue_free()
	await process_frame
	await process_frame


func _escenario_5_audio_y_pausa() -> void:
	var fallos: Array[String] = []
	var ga: Node = root.get_node_or_null("GestorAudio")
	if ga == null:
		fallos.append("GestorAudio no disponible")
	else:
		ga.call("establecer_silenciado", false)
		ga.call("establecer_volumen_musica", 0.45)
		ga.call("establecer_volumen_sfx", 0.70)
		if not bool(ga.call("reproducir_ui", "ui_clic", 0.01)):
			fallos.append("GestorAudio.reproducir_ui falló")
		if not bool(ga.call("reproducir_3d", "espada_choque", Vector3(10.0, 0.0, 10.0), 0.08)):
			fallos.append("GestorAudio.reproducir_3d falló")
		ga.call("alternar_silencio")
		if not AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")):
			fallos.append("Bus Master no se silenció")
		ga.call("alternar_silencio")
		ga.call("establecer_volumen_musica", 0.65)
		ga.call("establecer_volumen_sfx", 0.85)
	var ps_pausa: PackedScene = load("res://src/ui/modal_pausa_partida.tscn") as PackedScene
	var pausa: Node = ps_pausa.instantiate()
	root.add_child(pausa)
	await process_frame
	pausa.call("abrir")
	if not bool(pausa.call("esta_abierto")) or not paused:
		fallos.append("ModalPausaPartida no pausó el árbol al abrir")
	pausa.call("cerrar")
	if bool(pausa.call("esta_abierto")) or paused:
		fallos.append("ModalPausaPartida no reanudó al cerrar")
	pausa.queue_free()
	await process_frame
	_reportar("Escenario 5: Audio 2D/3D, Buses y Menú de Pausa", fallos)
