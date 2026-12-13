class_name FabricaEfectos
extends RefCounted

## Fachada ligera de efectos de partículas y destello de daño respaldada por EfectosVisualesRTS.

static var _material_destello: StandardMaterial3D = null


static func emitir_recoleccion(arbol: SceneTree, pos: Vector3, tipo_recurso: int) -> void:
	if tipo_recurso == ResourceManager.TipoRecurso.ORO:
		EfectosVisualesRTS.emitir_chispas_oro(arbol, pos)
	elif tipo_recurso == ResourceManager.TipoRecurso.COMIDA:
		EfectosVisualesRTS.emitir_recoleccion_comida(arbol, pos)
	else:
		EfectosVisualesRTS.emitir_astillas_madera(arbol, pos)


static func emitir_construccion(arbol: SceneTree, pos: Vector3) -> void:
	EfectosVisualesRTS.emitir_polvo_obra(arbol, pos)


static func emitir_impacto_combate(arbol: SceneTree, pos: Vector3, es_asedio: bool = false) -> void:
	if es_asedio:
		EfectosVisualesRTS.emitir_explosion_asedio(arbol, pos)
	else:
		EfectosVisualesRTS.emitir_impacto_melee(arbol, pos)


static func destellar_dano(objetivo: Node3D) -> void:
	if not is_instance_valid(objetivo) or objetivo.is_queued_for_deletion():
		return
	var arbol: SceneTree = objetivo.get_tree()
	if arbol == null:
		return
	var mallas: Array[MeshInstance3D] = []
	_recolectar_mallas(objetivo, mallas)
	if mallas.is_empty():
		return
	var mat: StandardMaterial3D = _obtener_material_destello()
	for m: MeshInstance3D in mallas:
		m.material_overlay = mat
	var tw: Tween = objetivo.create_tween()
	tw.tween_interval(0.11)
	tw.tween_callback(func() -> void:
		for m: Variant in mallas:
			if is_instance_valid(m) and (m as MeshInstance3D).material_overlay == mat:
				(m as MeshInstance3D).material_overlay = null
	)


static func _recolectar_mallas(nodo: Node, salida: Array[MeshInstance3D]) -> void:
	for hijo: Node in nodo.get_children():
		if hijo.name.contains("Aro") or hijo.name.contains("Barra") or hijo.name.contains("Andamio"):
			continue
		if hijo is MeshInstance3D and (hijo as MeshInstance3D).visible:
			salida.append(hijo as MeshInstance3D)
		elif hijo is Node3D and (hijo.name == "VisualUnidad" or hijo.name == "VisualCultural"):
			_recolectar_mallas(hijo, salida)


static func _obtener_material_destello() -> StandardMaterial3D:
	if _material_destello == null:
		_material_destello = StandardMaterial3D.new()
		_material_destello.albedo_color = Color(1.0, 0.35, 0.25, 0.55)
		_material_destello.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material_destello.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _material_destello
