class_name BuscadorEntornoRTS
extends RefCounted

## Utilidades estáticas para localizar componentes, equipos, puntos de entrega y perímetros navegables.

static func obtener_equipo(entidad: Node3D) -> int:
	if entidad == null: return -1
	var valor: Variant = entidad.get("equipo_id")
	if valor != null: return int(valor)
	if buscar_componente_recurso(entidad) != null: return -1
	return 0 if buscar_componente_seleccionable(entidad) != null else -1

static func buscar_componente_seleccionable(entidad: Node3D) -> ComponenteSeleccionable:
	return _buscar_hijo_tipo(entidad, ComponenteSeleccionable) as ComponenteSeleccionable

static func buscar_componente_recurso(entidad: Node3D) -> ComponenteRecurso:
	return _buscar_hijo_tipo(entidad, ComponenteRecurso) as ComponenteRecurso

static func buscar_componente_constructor(entidad: Node3D) -> ComponenteConstructor:
	return _buscar_hijo_tipo(entidad, ComponenteConstructor) as ComponenteConstructor

static func buscar_componente_venerador(entidad: Node3D) -> ComponenteVenerador:
	return _buscar_hijo_tipo(entidad, ComponenteVenerador) as ComponenteVenerador

static func buscar_generador_prestigio(entidad: Node3D) -> ComponenteGeneradorPrestigio:
	return _buscar_hijo_tipo(entidad, ComponenteGeneradorPrestigio) as ComponenteGeneradorPrestigio

static func buscar_componente_salud(entidad: Node3D) -> ComponenteSalud:
	return _buscar_hijo_tipo(entidad, ComponenteSalud) as ComponenteSalud

static func buscar_componente_combate(entidad: Node3D) -> ComponenteCombate:
	return _buscar_hijo_tipo(entidad, ComponenteCombate) as ComponenteCombate

static func buscar_componente_entrenamiento(entidad: Node3D) -> ComponenteEntrenamiento:
	return _buscar_hijo_tipo(entidad, ComponenteEntrenamiento) as ComponenteEntrenamiento

static func buscar_componente_avance_edad(entidad: Node3D) -> ComponenteAvanceEdad:
	return _buscar_hijo_tipo(entidad, ComponenteAvanceEdad) as ComponenteAvanceEdad

static func buscar_componente_investigacion(entidad: Node3D) -> ComponenteInvestigacion:
	return _buscar_hijo_tipo(entidad, ComponenteInvestigacion) as ComponenteInvestigacion

static func buscar_componente_punto_entrega(entidad: Node3D) -> ComponentePuntoEntrega:
	return _buscar_hijo_tipo(entidad, ComponentePuntoEntrega) as ComponentePuntoEntrega

static func buscar_recurso_cercano(
	arbol: SceneTree,
	origen: Vector3,
	tipo_recurso: int,
	solo_explorados: bool = false,
	equipo_solicitante: int = -1,
	solicitante: Node3D = null
) -> Node3D:
	if arbol == null: return null
	var niebla: SistemaNieblaGuerra = arbol.get_first_node_in_group(SistemaNieblaGuerra.GRUPO_NIEBLA) as SistemaNieblaGuerra if solo_explorados else null
	var mejor: Node3D = null
	var menor_dist_sq: float = INF
	for nodo: Node in arbol.get_nodes_in_group(ComponenteRecurso.GRUPO_RECURSO_RECOLECTABLE):
		var nodo_3d: Node3D = nodo as Node3D
		if nodo_3d == null or nodo_3d.is_queued_for_deletion(): continue
		if nodo_3d is Granja:
			var g: Granja = nodo_3d as Granja
			if equipo_solicitante >= 0 and g.equipo_id != equipo_solicitante: continue
			if not g.esta_libre_para(solicitante): continue
		if niebla != null and not niebla.es_posicion_explorada(nodo_3d.global_position): continue
		var comp: ComponenteRecurso = buscar_componente_recurso(nodo_3d)
		if comp == null or comp.esta_agotado() or comp.tipo_recurso != tipo_recurso: continue
		var d_sq: float = origen.distance_squared_to(nodo_3d.global_position)
		if d_sq < menor_dist_sq:
			menor_dist_sq = d_sq
			mejor = nodo_3d
	return mejor

static func buscar_punto_entrega_cercano(
	arbol: SceneTree,
	origen: Vector3,
	equipo_id: int = 0,
	tipo_recurso: int = -1
) -> Node3D:
	if arbol == null: return null
	var mejor: Node3D = null
	var menor_dist_sq: float = INF
	for nodo: Node in arbol.get_nodes_in_group(ComponentePuntoEntrega.GRUPO_PUNTO_ENTREGA):
		var nodo_3d: Node3D = nodo as Node3D
		if nodo_3d == null or nodo_3d.is_queued_for_deletion(): continue
		if obtener_equipo(nodo_3d) != equipo_id: continue
		var comp: ComponentePuntoEntrega = buscar_componente_punto_entrega(nodo_3d)
		if comp == null: continue
		if tipo_recurso >= 0 and not comp.acepta_tipo_recurso(tipo_recurso): continue
		var d_sq: float = origen.distance_squared_to(nodo_3d.global_position)
		if d_sq < menor_dist_sq:
			menor_dist_sq = d_sq
			mejor = nodo_3d
	return mejor

static func buscar_enemigo_cercano(arbol: SceneTree, origen: Vector3, mi_equipo: int, radio_max: float) -> Node3D:
	if arbol == null or mi_equipo < 0 or radio_max <= 0.0: return null
	var mejor: Node3D = null
	var menor_dist_sq: float = radio_max * radio_max
	for nodo: Node in arbol.get_nodes_in_group(ComponenteSalud.GRUPO_CON_SALUD):
		var nodo_3d: Node3D = nodo as Node3D
		if nodo_3d == null or nodo_3d.is_queued_for_deletion(): continue
		var eq: int = obtener_equipo(nodo_3d)
		if eq < 0 or eq == mi_equipo: continue
		var salud: ComponenteSalud = buscar_componente_salud(nodo_3d)
		if salud == null or not salud.esta_vivo(): continue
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
	mapa_nav: RID,
	angulo_extra: float = 0.0
) -> Vector3:
	var dir: Vector3 = origen - objetivo
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.001 else Vector3.RIGHT
	var signo: float = -1.0 if (indice_grupo % 2) == 1 else 1.0
	var paso: int = int(ceil(float(indice_grupo) * 0.5))
	dir = dir.rotated(Vector3.UP, signo * float(paso) * 0.72 + angulo_extra)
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

static func aplicar_tinte_equipo(entidad: Node3D, equipo_id: int) -> void:
	if entidad == null or equipo_id != 1: return
	var mat_rojo: StandardMaterial3D = StandardMaterial3D.new()
	mat_rojo.albedo_color = Color(0.78, 0.18, 0.18, 1.0)
	mat_rojo.roughness = 0.8
	for hijo: Node in entidad.get_children():
		if hijo is MeshInstance3D:
			var malla: MeshInstance3D = hijo as MeshInstance3D
			if malla.name.to_lower() in ["cuerpo", "mallaprovisional", "techo", "estandarte", "estructuraprogreso", "fronton"]:
				malla.set_surface_override_material(0, mat_rojo)

static func _buscar_hijo_tipo(entidad: Node3D, tipo_clase: Variant) -> Node:
	if entidad == null: return null
	for hijo: Node in entidad.get_children():
		if is_instance_of(hijo, tipo_clase): return hijo
	return null
