class_name BuscadorEntornoRTS
extends RefCounted

## Utilidades estáticas para localizar componentes, recursos, entregas y perímetros navegables.


static func buscar_componente_seleccionable(entidad: Node3D) -> ComponenteSeleccionable:
	if entidad == null:
		return null
	for hijo: Node in entidad.get_children():
		if hijo is ComponenteSeleccionable:
			return hijo as ComponenteSeleccionable
	return null


static func buscar_componente_recurso(entidad: Node3D) -> ComponenteRecurso:
	if entidad == null:
		return null
	for hijo: Node in entidad.get_children():
		if hijo is ComponenteRecurso:
			return hijo as ComponenteRecurso
	return null


static func buscar_componente_constructor(entidad: Node3D) -> ComponenteConstructor:
	if entidad == null:
		return null
	for hijo: Node in entidad.get_children():
		if hijo is ComponenteConstructor:
			return hijo as ComponenteConstructor
	return null


static func buscar_componente_venerador(entidad: Node3D) -> ComponenteVenerador:
	if entidad == null:
		return null
	for hijo: Node in entidad.get_children():
		if hijo is ComponenteVenerador:
			return hijo as ComponenteVenerador
	return null


static func buscar_generador_prestigio(entidad: Node3D) -> ComponenteGeneradorPrestigio:
	if entidad == null:
		return null
	for hijo: Node in entidad.get_children():
		if hijo is ComponenteGeneradorPrestigio:
			return hijo as ComponenteGeneradorPrestigio
	return null


static func buscar_recurso_cercano(arbol: SceneTree, origen: Vector3, tipo_recurso: int) -> Node3D:
	if arbol == null:
		return null
	var mejor: Node3D = null
	var menor_dist_sq: float = INF
	for nodo: Node in arbol.get_nodes_in_group(ComponenteRecurso.GRUPO_RECURSO_RECOLECTABLE):
		var nodo_3d: Node3D = nodo as Node3D
		if nodo_3d == null or nodo_3d.is_queued_for_deletion():
			continue
		var comp: ComponenteRecurso = buscar_componente_recurso(nodo_3d)
		if comp == null or comp.esta_agotado() or comp.tipo_recurso != tipo_recurso:
			continue
		var d_sq: float = origen.distance_squared_to(nodo_3d.global_position)
		if d_sq < menor_dist_sq:
			menor_dist_sq = d_sq
			mejor = nodo_3d
	return mejor


static func buscar_punto_entrega_cercano(arbol: SceneTree, origen: Vector3) -> Node3D:
	if arbol == null:
		return null
	var mejor: Node3D = null
	var menor_dist_sq: float = INF
	for nodo: Node in arbol.get_nodes_in_group(CentroUrbano.GRUPO_PUNTO_ENTREGA):
		var nodo_3d: Node3D = nodo as Node3D
		if nodo_3d == null or nodo_3d.is_queued_for_deletion():
			continue
		var d_sq: float = origen.distance_squared_to(nodo_3d.global_position)
		if d_sq < menor_dist_sq:
			menor_dist_sq = d_sq
			mejor = nodo_3d
	return mejor


static func calcular_punto_perimetro(
	origen: Vector3,
	objetivo: Vector3,
	radio: float,
	indice_grupo: int,
	mapa_nav: RID
) -> Vector3:
	var dir: Vector3 = origen - objetivo
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.001 else Vector3.RIGHT
	var signo: float = -1.0 if (indice_grupo % 2) == 1 else 1.0
	var paso: int = int(ceil(float(indice_grupo) * 0.5))
	dir = dir.rotated(Vector3.UP, signo * float(paso) * 0.55)
	var candidato: Vector3 = Vector3(objetivo.x + dir.x * radio, 0.0, objetivo.z + dir.z * radio)
	if mapa_nav.is_valid():
		var ajustado: Vector3 = NavigationServer3D.map_get_closest_point(mapa_nav, candidato)
		return Vector3(ajustado.x, 0.0, ajustado.z)
	return candidato


static func distancia_horizontal(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func rotar_hacia_objetivo(cuerpo: Node3D, objetivo: Vector3, delta: float) -> void:
	var dir: Vector3 = objetivo - cuerpo.global_position
	dir.y = 0.0
	if dir.length_squared() > 0.001:
		cuerpo.rotation.y = lerp_angle(cuerpo.rotation.y, atan2(dir.x, dir.z), clampf(10.0 * delta, 0.0, 1.0))
