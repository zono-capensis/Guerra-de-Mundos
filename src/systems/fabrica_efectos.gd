class_name FabricaEfectos
extends RefCounted

## Fábrica ligera de efectos CPUParticles3D y destello de daño 100% compatible con Mobile/Android.

static var _malla_particula: BoxMesh = null
static var _materiales_cache: Dictionary = {}
static var _material_destello: StandardMaterial3D = null


static func emitir_recoleccion(arbol: SceneTree, pos: Vector3, tipo_recurso: int) -> void:
	var color: Color = Color(0.56, 0.35, 0.16, 1.0)
	var cantidad: int = 6
	if tipo_recurso == ResourceManager.TipoRecurso.ORO:
		color = Color(0.98, 0.84, 0.22, 1.0)
		cantidad = 8
	elif tipo_recurso == ResourceManager.TipoRecurso.COMIDA:
		color = Color(0.88, 0.28, 0.18, 1.0)
		cantidad = 6
	_emitir_rafaga(arbol, pos, color, cantidad, 0.42, 2.6, 0.11)


static func emitir_construccion(arbol: SceneTree, pos: Vector3) -> void:
	_emitir_rafaga(arbol, pos, Color(0.78, 0.71, 0.58, 1.0), 8, 0.58, 2.1, 0.16)


static func emitir_impacto_combate(arbol: SceneTree, pos: Vector3, es_asedio: bool = false) -> void:
	if es_asedio:
		_emitir_rafaga(arbol, pos, Color(0.96, 0.48, 0.16, 1.0), 14, 0.62, 4.4, 0.22)
		_emitir_rafaga(arbol, pos + Vector3(0.0, 0.2, 0.0), Color(0.66, 0.60, 0.50, 1.0), 10, 0.72, 3.0, 0.24)
	else:
		_emitir_rafaga(arbol, pos, Color(1.0, 0.86, 0.38, 1.0), 7, 0.32, 3.2, 0.10)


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
	var temporizador: SceneTreeTimer = arbol.create_timer(0.11)
	temporizador.timeout.connect(func() -> void:
		for m: MeshInstance3D in mallas:
			if is_instance_valid(m) and m.material_overlay == mat:
				m.material_overlay = null
	)


static func _recolectar_mallas(nodo: Node, salida: Array[MeshInstance3D]) -> void:
	for hijo: Node in nodo.get_children():
		if hijo.name.contains("Aro") or hijo.name.contains("Barra") or hijo.name.contains("Andamio"):
			continue
		if hijo is MeshInstance3D and (hijo as MeshInstance3D).visible:
			salida.append(hijo as MeshInstance3D)
		elif hijo is Node3D and (hijo.name == "VisualUnidad" or hijo.name == "VisualCultural"):
			_recolectar_mallas(hijo, salida)


static func _emitir_rafaga(
	arbol: SceneTree,
	pos: Vector3,
	color: Color,
	cantidad: int,
	vida: float,
	velocidad: float,
	escala: float
) -> void:
	if arbol == null or arbol.current_scene == null:
		return
	var p: CPUParticles3D = CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.88
	p.amount = cantidad
	p.lifetime = vida
	p.mesh = _obtener_malla_particula()
	p.material_override = _obtener_material_color(color)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 72.0
	p.gravity = Vector3(0.0, -7.8, 0.0)
	p.initial_velocity_min = velocidad * 0.55
	p.initial_velocity_max = velocidad
	p.scale_amount_min = escala * 0.65
	p.scale_amount_max = escala * 1.25
	arbol.current_scene.add_child(p)
	p.global_position = pos
	p.emitting = true
	var temporizador: SceneTreeTimer = arbol.create_timer(vida + 0.18)
	temporizador.timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free()
	)


static func _obtener_malla_particula() -> BoxMesh:
	if _malla_particula == null:
		_malla_particula = BoxMesh.new()
		_malla_particula.size = Vector3.ONE
	return _malla_particula


static func _obtener_material_color(color: Color) -> StandardMaterial3D:
	var clave: String = color.to_html(false)
	if _materiales_cache.has(clave):
		return _materiales_cache[clave] as StandardMaterial3D
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_materiales_cache[clave] = mat
	return mat


static func _obtener_material_destello() -> StandardMaterial3D:
	if _material_destello == null:
		_material_destello = StandardMaterial3D.new()
		_material_destello.albedo_color = Color(1.0, 0.35, 0.25, 0.55)
		_material_destello.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material_destello.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _material_destello
