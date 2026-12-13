class_name EfectosVisualesRTS
extends RefCounted

## Efectos visuales ligeros Mobile: astillas, chispas de oro, polvo, estelas de flecha y caída al morir.

static var _malla_cubo: BoxMesh = null
static var _cache_mat: Dictionary = {}


static func emitir_astillas_madera(arbol: SceneTree, pos: Vector3) -> void:
	_rafaga(arbol, pos, Color(0.58, 0.36, 0.16, 1.0), 7, 0.44, 2.7, 0.11, false)
	_sonido_3d(arbol, "talar_madera", pos, 0.12)


static func emitir_chispas_oro(arbol: SceneTree, pos: Vector3) -> void:
	_rafaga(arbol, pos, Color(1.0, 0.84, 0.22, 1.0), 9, 0.42, 3.1, 0.10, true)
	_sonido_3d(arbol, "picar_oro", pos, 0.12)


static func emitir_recoleccion_comida(arbol: SceneTree, pos: Vector3) -> void:
	_rafaga(arbol, pos, Color(0.88, 0.30, 0.18, 1.0), 6, 0.38, 2.2, 0.09, false)
	_sonido_3d(arbol, "recolectar_comida", pos, 0.12)


static func emitir_polvo_obra(arbol: SceneTree, pos: Vector3) -> void:
	_rafaga(arbol, pos, Color(0.78, 0.70, 0.56, 1.0), 8, 0.60, 2.0, 0.17, false)
	_sonido_3d(arbol, "construir_martillo", pos, 0.14)


static func emitir_impacto_melee(arbol: SceneTree, pos: Vector3) -> void:
	_rafaga(arbol, pos, Color(1.0, 0.88, 0.44, 1.0), 8, 0.32, 3.4, 0.10, true)
	_sonido_3d(arbol, "espada_choque", pos, 0.10)


static func emitir_explosion_asedio(arbol: SceneTree, pos: Vector3) -> void:
	_rafaga(arbol, pos, Color(1.0, 0.46, 0.12, 1.0), 15, 0.62, 4.6, 0.22, true)
	_rafaga(arbol, pos + Vector3(0.0, 0.25, 0.0), Color(0.58, 0.52, 0.44, 1.0), 11, 0.74, 3.1, 0.26, false)
	_sonido_3d(arbol, "impacto_edificio", pos, 0.14)


static func emitir_estela_proyectil(arbol: SceneTree, pos: Vector3, es_piedra: bool) -> void:
	if es_piedra:
		_rafaga(arbol, pos, Color(1.0, 0.52, 0.14, 1.0), 4, 0.28, 1.4, 0.13, true)
	else:
		_rafaga(arbol, pos, Color(0.95, 0.94, 0.86, 1.0), 2, 0.18, 0.45, 0.06, false)


static func reproducir_caida_muerte(entidad: Node3D) -> void:
	if not is_instance_valid(entidad) or not (entidad is CharacterBody3D):
		return
	var arbol: SceneTree = entidad.get_tree()
	if arbol == null or arbol.current_scene == null:
		return
	var visual: Node3D = entidad.get_node_or_null("VisualUnidad") as Node3D
	if visual == null or not is_instance_valid(visual):
		return
	var tumba: Node3D = Node3D.new()
	tumba.name = "CaidaVisualMuerte"
	arbol.current_scene.add_child(tumba)
	tumba.global_transform = entidad.global_transform
	visual.reparent(tumba, false)
	var ap: AnimationPlayer = visual.get_meta("animation_player_glb") as AnimationPlayer if visual.has_meta("animation_player_glb") else null
	if ap != null and is_instance_valid(ap) and ap.has_animation("Death_A"):
		ap.play("Death_A")
		var tw_g: Tween = tumba.create_tween()
		tw_g.tween_interval(0.95)
		tw_g.tween_callback(tumba.queue_free)
		return
	var tw: Tween = tumba.create_tween()
	tw.set_parallel(true)
	tw.tween_property(visual, "rotation_degrees:x", 84.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(visual, "position:y", -0.14, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_interval(0.22)
	tw.chain().tween_callback(tumba.queue_free)


static func _rafaga(arbol: SceneTree, pos: Vector3, color: Color, cant: int, vida: float, vel: float, esc: float, emisivo: bool) -> void:
	if arbol == null or arbol.current_scene == null:
		return
	var p: CPUParticles3D = CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.88
	p.amount = cant
	p.lifetime = vida
	p.mesh = _obtener_cubo()
	p.material_override = _obtener_material(color, emisivo)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 70.0
	p.gravity = Vector3(0.0, -7.6, 0.0)
	p.initial_velocity_min = vel * 0.55
	p.initial_velocity_max = vel
	p.scale_amount_min = esc * 0.65
	p.scale_amount_max = esc * 1.25
	arbol.current_scene.add_child(p)
	p.global_position = pos
	p.emitting = true
	var tw: Tween = p.create_tween()
	tw.tween_interval(vida + 0.18)
	tw.tween_callback(p.queue_free)


static func _obtener_cubo() -> BoxMesh:
	if _malla_cubo == null:
		_malla_cubo = BoxMesh.new()
		_malla_cubo.size = Vector3.ONE
	return _malla_cubo


static func _obtener_material(color: Color, emisivo: bool) -> StandardMaterial3D:
	var clave: String = "%s_%s" % [color.to_html(false), "e" if emisivo else "n"]
	if _cache_mat.has(clave):
		return _cache_mat[clave] as StandardMaterial3D
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	if emisivo:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.65
	else:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cache_mat[clave] = mat
	return mat


static func _sonido_3d(arbol: SceneTree, nombre: String, pos: Vector3, cd: float) -> void:
	if arbol == null or arbol.root == null: return
	var ga: Node = arbol.root.get_node_or_null("GestorAudio")
	if ga != null and ga.has_method("reproducir_3d"):
		ga.call("reproducir_3d", nombre, pos, cd)
