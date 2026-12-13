class_name DespachadorContextual
extends RefCounted

## Resuelve raycasts 3D (ignorando enemigos ocultos en niebla) y despacha órdenes contextuales.


static func lanzar_rayo(viewport: Viewport, posicion_pantalla: Vector2, distancia: float) -> Dictionary:
	var camara: Camera3D = viewport.get_camera_3d() if viewport != null else null
	var mundo: World3D = camara.get_world_3d() if camara != null else null
	if mundo == null:
		return {}
	var origen: Vector3 = camara.project_ray_origin(posicion_pantalla)
	var destino: Vector3 = origen + camara.project_ray_normal(posicion_pantalla) * distancia
	var excluidos: Array[RID] = []
	for _intento: int in range(8):
		var consulta: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origen, destino)
		consulta.exclude = excluidos
		var resultado: Dictionary = mundo.direct_space_state.intersect_ray(consulta)
		if resultado.is_empty():
			return {}
		var col: Node3D = resultado.get("collider") as Node3D
		if col != null and not col.visible and col is CollisionObject3D:
			excluidos.append((col as CollisionObject3D).get_rid())
			continue
		return resultado
	return {}


static func despachar_sobre_objetivo(unidades: Array[Node3D], colisionador: Node3D) -> bool:
	if unidades.is_empty() or colisionador == null or not colisionador.visible or CommandBus == null:
		return false
	var eq_loc: int = RedLAN.obtener_jugador_local() if RedLAN != null else 0
	var eq_col: int = BuscadorEntornoRTS.obtener_equipo(colisionador)
	var es_enemigo: bool = GameState.son_enemigos(eq_loc, eq_col) if GameState != null else (eq_col != eq_loc)
	if es_enemigo and BuscadorEntornoRTS.buscar_componente_salud(colisionador) != null:
		if _hay_con_combate(unidades):
			CommandBus.emitir_orden_atacar(unidades, colisionador)
			return true
		return false
	if colisionador is CentroUrbano and (GameState == null or GameState.son_aliados(eq_loc, eq_col)):
		var asigno_caravana: bool = false
		var sync: SincronizadorPartidaLAN = SincronizadorPartidaLAN.obtener_activo(colisionador.get_tree()) if (RedLAN != null and RedLAN.esta_en_red()) else null
		for u: Node3D in unidades:
			if u != null and u.has_method("establecer_centro_destino"):
				if sync != null: sync.enviar_ruta_caravana(u, colisionador, eq_loc)
				else: u.call("establecer_centro_destino", colisionador)
				asigno_caravana = true
		if asigno_caravana:
			return true
	if colisionador is EdificioEnConstruccion and _hay_con_constructor(unidades):
		CommandBus.emitir_orden_construir(unidades, colisionador)
		return true
	if colisionador is StaticBody3D and eq_col == eq_loc and _hay_con_constructor(unidades):
		var salud_ed: ComponenteSalud = BuscadorEntornoRTS.buscar_componente_salud(colisionador)
		if salud_ed != null and salud_ed.esta_vivo() and salud_ed.salud_actual < salud_ed.salud_maxima:
			CommandBus.emitir_orden_reparar(unidades, colisionador, eq_loc)
			return true
	if BuscadorEntornoRTS.buscar_generador_prestigio(colisionador) != null and _hay_con_venerador(unidades):
		CommandBus.emitir_orden_asignar_templo(unidades, colisionador)
		return true
	if BuscadorEntornoRTS.buscar_componente_recurso(colisionador) != null and (eq_col < 0 or eq_col == eq_loc):
		CommandBus.emitir_orden_recolectar(unidades, colisionador)
		return true
	return false


static func recolectar_en_rectangulo(arbol: SceneTree, camara: Camera3D, rect: Rect2) -> Array[ComponenteSeleccionable]:
	var encontrados: Array[ComponenteSeleccionable] = []
	if arbol == null or camara == null:
		return encontrados
	var eq_loc: int = RedLAN.obtener_jugador_local() if RedLAN != null else 0
	for nodo: Node in arbol.get_nodes_in_group(ComponenteSeleccionable.GRUPO_SELECCIONABLES):
		var comp: ComponenteSeleccionable = nodo as ComponenteSeleccionable
		var entidad: Node3D = comp.obtener_entidad_padre() if comp != null else null
		if entidad == null or not entidad.visible or BuscadorEntornoRTS.obtener_equipo(entidad) != eq_loc:
			continue
		if camara.is_position_behind(entidad.global_position):
			continue
		var pies: Vector2 = camara.unproject_position(entidad.global_position)
		var centro: Vector2 = camara.unproject_position(entidad.global_position + Vector3(0.0, 0.9, 0.0))
		if rect.has_point(pies) or rect.has_point(centro):
			encontrados.append(comp)
	return encontrados


static func _hay_con_combate(unidades: Array[Node3D]) -> bool:
	return unidades.any(func(u: Node3D) -> bool: return BuscadorEntornoRTS.buscar_componente_combate(u) != null)


static func _hay_con_constructor(unidades: Array[Node3D]) -> bool:
	return unidades.any(func(u: Node3D) -> bool:
		var comp: ComponenteConstructor = BuscadorEntornoRTS.buscar_componente_constructor(u)
		return comp != null and comp.puede_construir_actualmente()
	)


static func _hay_con_venerador(unidades: Array[Node3D]) -> bool:
	return unidades.any(func(u: Node3D) -> bool: return BuscadorEntornoRTS.buscar_componente_venerador(u) != null)
