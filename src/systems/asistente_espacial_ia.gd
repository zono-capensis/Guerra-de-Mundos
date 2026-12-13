class_name AsistenteEspacialIA
extends RefCounted

## Consultas espaciales y de inventario de entidades para la toma de decisiones de la IA.

static func buscar_centro_urbano_equipo(arbol: SceneTree, equipo_id: int) -> CentroUrbano:
	if arbol == null: return null
	for nodo: Node in arbol.get_nodes_in_group(CentroUrbano.GRUPO_PUNTO_ENTREGA):
		var centro: CentroUrbano = nodo as CentroUrbano
		if centro != null and not centro.is_queued_for_deletion() and centro.equipo_id == equipo_id: return centro
	return null

static func obtener_aldeanos_equipo(arbol: SceneTree, equipo_id: int) -> Array[Aldeano]:
	var resultado: Array[Aldeano] = []
	if arbol == null: return resultado
	for nodo: Node in arbol.get_nodes_in_group(ComponenteSalud.GRUPO_CON_SALUD):
		var aldeano: Aldeano = nodo as Aldeano
		if aldeano != null and not aldeano.is_queued_for_deletion() and aldeano.equipo_id == equipo_id:
			resultado.append(aldeano)
	return resultado

static func obtener_aldeanos_ociosos(arbol: SceneTree, equipo_id: int) -> Array[Aldeano]:
	var ociosos: Array[Aldeano] = []
	for aldeano: Aldeano in obtener_aldeanos_equipo(arbol, equipo_id):
		if _esta_aldeano_ocioso(aldeano): ociosos.append(aldeano)
	return ociosos

static func obtener_tropas_ociosas(arbol: SceneTree, equipo_id: int) -> Array[Node3D]:
	var tropas: Array[Node3D] = []
	if arbol == null: return tropas
	for nodo: Node in arbol.get_nodes_in_group(ComponenteSalud.GRUPO_CON_SALUD):
		var u: UnidadMilitar = nodo as UnidadMilitar
		if u == null or u.is_queued_for_deletion() or u.equipo_id != equipo_id: continue
		var combate: ComponenteCombate = u.obtener_componente_combate()
		var mov: ComponenteMovimiento3D = u.obtener_componente_movimiento()
		if combate != null and combate.obtener_estado() == ComponenteCombate.Estado.INACTIVO and (mov == null or not mov.esta_en_movimiento()):
			tropas.append(u)
	return tropas

static func buscar_cuartel_equipo(arbol: SceneTree, equipo_id: int) -> Cuartel:
	if arbol == null: return null
	for nodo: Node in arbol.get_nodes_in_group(ComponenteSalud.GRUPO_CON_SALUD):
		var cuartel: Cuartel = nodo as Cuartel
		if cuartel != null and not cuartel.is_queued_for_deletion() and cuartel.equipo_id == equipo_id: return cuartel
	return null

static func buscar_edificio_entrenador_por_unidad(arbol: SceneTree, equipo_id: int, id_unidad: String) -> Node3D:
	if arbol == null: return null
	for nodo: Node in arbol.get_nodes_in_group(ComponenteSalud.GRUPO_CON_SALUD):
		var n3: Node3D = nodo as Node3D
		if n3 == null or n3.is_queued_for_deletion() or BuscadorEntornoRTS.obtener_equipo(n3) != equipo_id: continue
		var ent: ComponenteEntrenamiento = BuscadorEntornoRTS.buscar_componente_entrenamiento(n3)
		if ent == null: continue
		for u: DatosUnidad in ent.unidades_entrenables:
			if u != null and u.id_unidad == id_unidad: return n3
	return null

static func contar_torres_equipo(arbol: SceneTree, equipo_id: int) -> int:
	if arbol == null: return 0
	var total: int = 0
	for nodo: Node in arbol.get_nodes_in_group(ComponenteSalud.GRUPO_CON_SALUD):
		var n3: Node3D = nodo as Node3D
		if n3 == null or n3.is_queued_for_deletion() or BuscadorEntornoRTS.obtener_equipo(n3) != equipo_id: continue
		var com: ComponenteCombate = BuscadorEntornoRTS.buscar_componente_combate(n3)
		if com != null and com.es_estructura_defensiva: total += 1
	return total

static func buscar_obras_equipo(arbol: SceneTree, equipo_id: int) -> Array[EdificioEnConstruccion]:
	var obras: Array[EdificioEnConstruccion] = []
	if arbol == null: return obras
	for nodo: Node in arbol.get_nodes_in_group(EdificioEnConstruccion.GRUPO_EN_CONSTRUCCION):
		var obra: EdificioEnConstruccion = nodo as EdificioEnConstruccion
		if obra != null and not obra.is_queued_for_deletion() and not obra.esta_completado() and obra.equipo_id == equipo_id:
			obras.append(obra)
	return obras

static func hay_obra_de_tipo(arbol: SceneTree, equipo_id: int, id_edificio: String) -> bool:
	for obra: EdificioEnConstruccion in buscar_obras_equipo(arbol, equipo_id):
		if obra.datos_edificio != null and obra.datos_edificio.id_edificio == id_edificio: return true
	return false

static func buscar_recurso_prioritario(arbol: SceneTree, origen: Vector3, equipo_id: int, turno_reparto: int, solicitante: Node3D = null) -> Node3D:
	var tipos: Array[int] = [ResourceManager.TipoRecurso.COMIDA, ResourceManager.TipoRecurso.MADERA, ResourceManager.TipoRecurso.ORO]
	tipos.sort_custom(func(a: int, b: int) -> bool:
		var ca: int = ResourceManager.obtener_recurso(a, equipo_id) if ResourceManager != null else 0
		var cb: int = ResourceManager.obtener_recurso(b, equipo_id) if ResourceManager != null else 0
		return ca < cb
	)
	for tipo: int in [tipos[turno_reparto % 3], tipos[(turno_reparto + 1) % 3], tipos[(turno_reparto + 2) % 3]]:
		var nodo: Node3D = BuscadorEntornoRTS.buscar_recurso_cercano(arbol, origen, tipo, false, equipo_id, solicitante)
		if nodo != null: return nodo
	return null

static func hay_arbusto_cercano(arbol: SceneTree, origen: Vector3, radio: float = 28.0) -> bool:
	if arbol == null: return false
	var r_sq: float = radio * radio
	for nodo: Node in arbol.get_nodes_in_group(ComponenteRecurso.GRUPO_RECURSO_RECOLECTABLE):
		var n3: Node3D = nodo as Node3D
		if n3 == null or n3.is_queued_for_deletion() or n3 is Granja: continue
		var comp: ComponenteRecurso = BuscadorEntornoRTS.buscar_componente_recurso(n3)
		if comp != null and not comp.esta_agotado() and comp.tipo_recurso == ResourceManager.TipoRecurso.COMIDA and origen.distance_squared_to(n3.global_position) <= r_sq:
			return true
	return false

static func contar_granjas_equipo(arbol: SceneTree, equipo_id: int) -> int:
	if arbol == null: return 0
	var total: int = 0
	for nodo: Node in arbol.get_nodes_in_group(Granja.GRUPO_GRANJAS):
		var g: Granja = nodo as Granja
		if g != null and not g.is_queued_for_deletion() and g.equipo_id == equipo_id: total += 1
	return total

static func tiene_granero_equipo(arbol: SceneTree, equipo_id: int) -> bool:
	if arbol == null: return false
	for nodo: Node in arbol.get_nodes_in_group(ComponentePuntoEntrega.GRUPO_PUNTO_ENTREGA):
		var e: EdificioEconomico = nodo as EdificioEconomico
		if e != null and not e.is_queued_for_deletion() and e.equipo_id == equipo_id:
			var p: ComponentePuntoEntrega = BuscadorEntornoRTS.buscar_componente_punto_entrega(e)
			if p != null and p.acepta_comida and not p.acepta_madera: return true
	return false

static func buscar_posicion_construccion_libre(mundo: World3D, centro: Vector3, huella: Vector3, sesgo_hacia: Vector3 = Vector3.INF) -> Dictionary:
	if mundo == null: return {"valido": false, "posicion": Vector3.ZERO}
	var forma: BoxShape3D = BoxShape3D.new()
	forma.size = huella + Vector3(1.0, 0.0, 1.0)
	var ang_base: float = 0.0
	if sesgo_hacia.is_finite():
		ang_base = atan2(sesgo_hacia.z - centro.z, sesgo_hacia.x - centro.x)
	for radio: float in [9.0, 12.0, 15.0, 18.0]:
		for paso: int in range(12):
			var signo: float = 1.0 if (paso % 2) == 0 else -1.0
			var angulo: float = ang_base + signo * float(int(ceil(float(paso) * 0.5))) * (TAU / 12.0)
			var pos: Vector3 = Vector3(centro.x + cos(angulo) * radio, 0.0, centro.z + sin(angulo) * radio)
			if absf(pos.x) > 120.0 or absf(pos.z) > 120.0: continue
			if _es_punto_construible(mundo, pos, forma, huella.y): return {"valido": true, "posicion": pos}
	return {"valido": false, "posicion": Vector3.ZERO}

static func buscar_objetivo_jugador(arbol: SceneTree, origen_ia: Vector3, equipo_ia: int) -> Node3D:
	var amenaza: Node3D = BuscadorEntornoRTS.buscar_enemigo_cercano(arbol, origen_ia, equipo_ia, 32.0)
	if amenaza != null: return amenaza
	var mejor_tc: CentroUrbano = null
	var menor_d: float = INF
	for nodo: Node in arbol.get_nodes_in_group(CentroUrbano.GRUPO_PUNTO_ENTREGA):
		var c: CentroUrbano = nodo as CentroUrbano
		if c == null or c.is_queued_for_deletion(): continue
		var es_en: bool = GameState.son_enemigos(equipo_ia, c.equipo_id) if GameState != null else (c.equipo_id != equipo_ia)
		if not es_en: continue
		var d: float = origen_ia.distance_squared_to(c.global_position)
		if d < menor_d:
			menor_d = d; mejor_tc = c
	if mejor_tc != null: return mejor_tc
	return BuscadorEntornoRTS.buscar_enemigo_cercano(arbol, origen_ia, equipo_ia, 380.0)

static func _es_punto_construible(mundo: World3D, pos: Vector3, forma: BoxShape3D, altura: float) -> bool:
	var rayo: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(pos + Vector3(0.0, 5.0, 0.0), pos + Vector3(0.0, -5.0, 0.0))
	var col_suelo: Node = mundo.direct_space_state.intersect_ray(rayo).get("collider") as Node
	if col_suelo == null or not col_suelo.is_in_group("terreno"): return false
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.transform = Transform3D(Basis.IDENTITY, pos + Vector3(0.0, altura * 0.5 + 0.2, 0.0))
	q.collide_with_bodies = true; q.collide_with_areas = false
	for hit: Dictionary in mundo.direct_space_state.intersect_shape(q, 16):
		var col: Node = hit.get("collider") as Node
		if col != null and not col.is_in_group("terreno"): return false
	return true

static func _esta_aldeano_ocioso(aldeano: Aldeano) -> bool:
	var rec: ComponenteRecolector = aldeano.obtener_componente_recolector()
	var con: ComponenteConstructor = aldeano.obtener_componente_constructor()
	var ven: ComponenteVenerador = aldeano.obtener_componente_venerador()
	var mov: ComponenteMovimiento3D = aldeano.obtener_componente_movimiento()
	if rec != null and rec.obtener_estado() != ComponenteRecolector.Estado.INACTIVO: return false
	if con != null and con.obtener_estado() != ComponenteConstructor.Estado.INACTIVO: return false
	if ven != null and ven.obtener_estado() != ComponenteVenerador.Estado.INACTIVO: return false
	return mov == null or not mov.esta_en_movimiento()
