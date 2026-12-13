class_name QAEscenariosJuego
extends RefCounted

## Escenarios 3 y 4 de la suite QA: Economía/Construcción/Mercado y Selección Mixta/Daño Letal.


static func ejecutar_economia_construccion_mercado(arbol: SceneTree, mapa: Node) -> Array[String]:
	var fallos: Array[String] = []
	var gs: Node = arbol.root.get_node("GameState")
	var rm: Node = arbol.root.get_node("ResourceManager")
	var em: Node = arbol.root.get_node("EdadManager")
	var cm: Node = arbol.root.get_node("CivilizacionManager")
	var cb: Node = arbol.root.get_node("CommandBus")
	var edificios: Node3D = mapa.find_child("Edificios", true, false) as Node3D
	var cont_u: Node3D = mapa.find_child("Unidades", false, false) as Node3D
	var aldeanos: Array[Node3D] = _recolectar_aldeanos_equipo(cont_u, 0)
	if aldeanos.size() < 3:
		return ["Se esperaban >= 3 aldeanos aliados, hay %d" % aldeanos.size()]

	# 3a. Ordenar recolección de Madera, Oro y Comida
	var rec_mad: Node3D = _buscar_recurso(arbol, 1)
	var rec_oro: Node3D = _buscar_recurso(arbol, 2)
	var rec_com: Node3D = _buscar_recurso(arbol, 0)
	if rec_mad == null or rec_oro == null or rec_com == null:
		fallos.append("Faltan nodos de recurso (mad=%s oro=%s com=%s)" % [rec_mad != null, rec_oro != null, rec_com != null])
	else:
		cb.call("emitir_orden_recolectar", [aldeanos[0]] as Array[Node3D], rec_mad, 0)
		cb.call("emitir_orden_recolectar", [aldeanos[1]] as Array[Node3D], rec_oro, 0)
		cb.call("emitir_orden_recolectar", [aldeanos[2]] as Array[Node3D], rec_com, 0)
		for idx_a: int in range(3):
			var comp_r: Node = aldeanos[idx_a].get_node_or_null("ComponenteRecolector")
			if comp_r == null or int(comp_r.call("obtener_estado")) == 0:
				fallos.append("Aldeano %d no inició recolección tras OrdenRecolectar" % idx_a)

	# 3b. Recursos, civilización Nórdica, Edad Clásica + Ragnar (Valquiria)
	gs.call("establecer_modo_prueba", false)
	for tipo: int in [0, 1, 2, 3]: rm.call("agregar_recurso", tipo, 2500, 0)
	cm.call("establecer_civilizacion", 0, load("res://data/civilizations/nordicos.tres"))
	em.call("aplicar_patrocinador", load("res://data/ages_patrons/ragnar.tres"))
	if int(em.get("edad_actual")) < 1:
		fallos.append("EdadManager no avanzó a Edad Clásica al aplicar Ragnar")
	var btn_templo: Button = mapa.find_child("BotonTemplo", true, false) as Button
	if btn_templo != null and not btn_templo.visible:
		fallos.append("BotonTemplo no visible para civilización Nórdica")

	# 3c. Construir Centro Urbano sobre Asentamiento Neutral
	var asents: Array[Node] = arbol.get_nodes_in_group(&"asentamientos_neutrales")
	if asents.is_empty():
		fallos.append("No hay Asentamientos Neutrales en el mapa")
	else:
		var tcs_antes: int = _contar_centros_equipo(arbol, 0)
		var obra_tc: Node3D = asents[0].call("iniciar_expansion_centro", [aldeanos[0]] as Array[Node3D], 0) as Node3D
		if obra_tc == null: fallos.append("Falló iniciar_expansion_centro sobre AsentamientoNeutral")
		else:
			obra_tc.call("avanzar_construccion", 999.0)
			if _contar_centros_equipo(arbol, 0) <= tcs_antes:
				fallos.append("El Centro Urbano nuevo no se completó sobre el AsentamientoNeutral")

	# 3d. Construir Templo con Nórdicos y entrenar una Valquiria
	var templo: Node3D = (load("res://src/entities/templo_griego.tscn") as PackedScene).instantiate() as Node3D
	templo.set("equipo_id", 0)
	edificios.add_child(templo)
	templo.global_position = Vector3(-76.0, 0.0, 82.0)
	var ent_t: Node = templo.get_node_or_null("ComponenteEntrenamiento")
	if ent_t == null or not bool(ent_t.call("encolar_unidad", load("res://data/units/valquiria.tres"))):
		fallos.append("Templo Nórdico no pudo encolar Valquiria")
	else:
		for _t: int in range(30): ent_t.call("_physics_process", 1.0)
		var valq_nodo: Node3D = null
		for h: Node in cont_u.get_children():
			var du: Variant = h.get("datos_unidad")
			if du != null and String(du.get("id_unidad")) == "valquiria": valq_nodo = h as Node3D; break
		if valq_nodo == null:
			fallos.append("La Valquiria no apareció tras completar entrenamiento")
		else:
			var enemigo: Node3D = (load("res://src/entities/hoplita.tscn") as PackedScene).instantiate() as Node3D
			enemigo.set("equipo_id", 1); mapa.find_child("Enemigos", false, false).add_child(enemigo)
			enemigo.global_position = valq_nodo.global_position + Vector3(1.2, 0.0, 0.0)
			var s_en: Node = enemigo.get_node_or_null("ComponenteSalud")
			var hp_antes: float = float(s_en.get("salud_actual")) if s_en != null else 0.0
			var comb_v: Node = valq_nodo.get_node_or_null("ComponenteCombate")
			if comb_v != null:
				comb_v.call("_asignar_objetivo", enemigo)
				comb_v.call("_physics_process", 0.1)
				comb_v.call("_physics_process", 0.1)
			if s_en == null or float(s_en.get("salud_actual")) >= hp_antes:
				fallos.append("Combate real de Valquiria no aplicó daño al enemigo")
			enemigo.queue_free()

	# 3e. Construir Mercado, probar SistemaComercioAoM y viaje de Caravana de Llama
	var mercado: Node3D = (load("res://src/entities/mercado.tscn") as PackedScene).instantiate() as Node3D
	mercado.set("equipo_id", 0)
	edificios.add_child(mercado)
	mercado.global_position = Vector3(-66.0, 0.0, 88.0)
	var com_cls: GDScript = load("res://src/systems/sistema_comercio_aom.gd") as GDScript
	if int(com_cls.call("vender_recurso", 0, 0)) <= 0 or int(com_cls.call("comprar_recurso", 1, 0)) <= 0:
		fallos.append("SistemaComercioAoM falló al vender/comprar recursos")
	var llama: Node3D = (load("res://src/entities/caravana_llama.tscn") as PackedScene).instantiate() as Node3D
	llama.set("equipo_id", 0)
	llama.call("establecer_mercado_origen", mercado)
	cont_u.add_child(llama)
	llama.global_position = mercado.global_position + Vector3(3.0, 0.0, 0.0)
	var tc0: Node3D = edificios.get_node_or_null("CentroUrbano") as Node3D
	llama.call("establecer_centro_destino", tc0)
	if llama.get("centro_destino") != tc0:
		fallos.append("CaravanaLlama no inició ruta hacia CentroUrbano aliado")
	else:
		var oro_antes: int = int(rm.call("obtener_recurso", 2, 0))
		llama.global_position = tc0.global_position + Vector3(2.0, 0.0, 0.0)
		llama.call("_physics_process", 0.1)
		llama.global_position = mercado.global_position + Vector3(2.0, 0.0, 0.0)
		llama.call("_physics_process", 0.1)
		if int(rm.call("obtener_recurso", 2, 0)) <= oro_antes:
			fallos.append("CaravanaLlama no sumó Oro al completar trayecto")
	return fallos


static func ejecutar_seleccion_y_destruccion(mapa: Node) -> Array[String]:
	var fallos: Array[String] = []
	var sis_sel: Node = mapa.find_child("SistemaSeleccion", true, false)
	var panel_agrup: Node = mapa.find_child("PanelSeleccionAgrupada", true, false)
	var edificios: Node3D = mapa.find_child("Edificios", true, false) as Node3D
	var cont_u: Node3D = mapa.find_child("Unidades", false, false) as Node3D
	if sis_sel == null: return ["SistemaSeleccion no encontrado"]

	var hop1: Node3D = (load("res://src/entities/hoplita.tscn") as PackedScene).instantiate() as Node3D
	hop1.set("equipo_id", 0); cont_u.add_child(hop1); hop1.global_position = Vector3(-84.0, 0.0, 76.0)
	var casa1: Node3D = (load("res://src/entities/casa.tscn") as PackedScene).instantiate() as Node3D
	casa1.set("equipo_id", 0); edificios.add_child(casa1); casa1.global_position = Vector3(-80.0, 0.0, 72.0)

	var aldeanos: Array[Node3D] = _recolectar_aldeanos_equipo(cont_u, 0)
	sis_sel.call("seleccionar_lista", [aldeanos[0], aldeanos[1], hop1, casa1] as Array[Node3D])
	if panel_agrup != null and panel_agrup.get_child_count() < 3:
		fallos.append("PanelSeleccionAgrupada no agrupó los 3 tipos (hijos=%d)" % panel_agrup.get_child_count())
	var btn_ald: Button = panel_agrup.get_node_or_null("Grupo_aldeano") as Button if panel_agrup != null else null
	if btn_ald != null: btn_ald.pressed.emit()
	else: sis_sel.call("filtrar_por_tipo", "aldeano")
	if (sis_sel.call("obtener_unidades_seleccionadas") as Array).size() != 2:
		fallos.append("Filtrado de aldeanos no dejó exactamente 2 unidades")

	# Daño letal sobre unidades seleccionadas y destrucción de edificio
	sis_sel.call("seleccionar_lista", [aldeanos[0], hop1, casa1] as Array[Node3D])
	for victima: Node3D in [aldeanos[0], hop1, casa1]:
		var salud: Node = victima.get_node_or_null("ComponenteSalud")
		if salud != null: salud.call("recibir_dano", 99999.0, -1)
	if not (sis_sel.call("obtener_unidades_seleccionadas") as Array).is_empty():
		fallos.append("SistemaSeleccion retuvo entidades destruidas")
	var ia: Node = mapa.find_child("ControladorIA", false, false)
	if ia != null and ia.has_method("_evaluar_decisiones"): ia.call("_evaluar_decisiones")
	return fallos


static func _recolectar_aldeanos_equipo(cont: Node3D, equipo: int) -> Array[Node3D]:
	var res: Array[Node3D] = []
	if cont == null: return res
	for h: Node in cont.get_children():
		if is_instance_valid(h) and not h.is_queued_for_deletion() and h is CharacterBody3D and h.get_node_or_null("ComponenteRecolector") != null:
			if int(h.get("equipo_id")) == equipo: res.append(h as Node3D)
	return res


static func _buscar_recurso(arbol: SceneTree, tipo: int) -> Node3D:
	for n: Node in arbol.get_nodes_in_group(&"recurso_recolectable"):
		if not (n is Node3D) or not is_instance_valid(n): continue
		var comp: Node = n.get_node_or_null("ComponenteRecurso")
		if comp != null and int(comp.get("tipo_recurso")) == tipo: return n as Node3D
	return null


static func _contar_centros_equipo(arbol: SceneTree, equipo: int) -> int:
	var total: int = 0
	for n: Node in arbol.get_nodes_in_group(&"punto_entrega_recursos"):
		if is_instance_valid(n) and not n.is_queued_for_deletion() and n.get_script() != null:
			if String(n.get_script().resource_path).ends_with("centro_urbano.gd") and int(n.get("equipo_id")) == equipo:
				total += 1
	return total
