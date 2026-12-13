class_name DespachadorContextual
extends RefCounted

## Resuelve raycasts 3D y despacha órdenes contextuales (atacar, construir, venerar, recolectar, mover).


static func lanzar_rayo(viewport: Viewport, posicion_pantalla: Vector2, distancia: float) -> Dictionary:
	var camara: Camera3D = viewport.get_camera_3d() if viewport != null else null
	var mundo: World3D = camara.get_world_3d() if camara != null else null
	if mundo == null:
		return {}
	var origen: Vector3 = camara.project_ray_origin(posicion_pantalla)
	var destino: Vector3 = origen + camara.project_ray_normal(posicion_pantalla) * distancia
	return mundo.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origen, destino))


static func despachar_sobre_objetivo(unidades: Array[Node3D], colisionador: Node3D) -> bool:
	if unidades.is_empty() or colisionador == null or CommandBus == null:
		return false
	if BuscadorEntornoRTS.obtener_equipo(colisionador) > 0 and BuscadorEntornoRTS.buscar_componente_salud(colisionador) != null:
		if _hay_con_combate(unidades):
			CommandBus.emitir_orden_atacar(unidades, colisionador)
			return true
		return false
	if colisionador is EdificioEnConstruccion and _hay_con_constructor(unidades):
		CommandBus.emitir_orden_construir(unidades, colisionador)
		return true
	if BuscadorEntornoRTS.buscar_generador_prestigio(colisionador) != null and _hay_con_venerador(unidades):
		CommandBus.emitir_orden_asignar_templo(unidades, colisionador)
		return true
	if BuscadorEntornoRTS.buscar_componente_recurso(colisionador) != null:
		CommandBus.emitir_orden_recolectar(unidades, colisionador)
		return true
	return false


static func recolectar_en_rectangulo(arbol: SceneTree, camara: Camera3D, rect: Rect2) -> Array[ComponenteSeleccionable]:
	var encontrados: Array[ComponenteSeleccionable] = []
	if arbol == null or camara == null:
		return encontrados
	for nodo: Node in arbol.get_nodes_in_group(ComponenteSeleccionable.GRUPO_SELECCIONABLES):
		var comp: ComponenteSeleccionable = nodo as ComponenteSeleccionable
		var entidad: Node3D = comp.obtener_entidad_padre() if comp != null else null
		if entidad == null or BuscadorEntornoRTS.obtener_equipo(entidad) != 0:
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
	return unidades.any(func(u: Node3D) -> bool: return BuscadorEntornoRTS.buscar_componente_constructor(u) != null)


static func _hay_con_venerador(unidades: Array[Node3D]) -> bool:
	return unidades.any(func(u: Node3D) -> bool: return BuscadorEntornoRTS.buscar_componente_venerador(u) != null)
