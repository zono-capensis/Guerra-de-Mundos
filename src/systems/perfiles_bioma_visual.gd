class_name PerfilesBiomaVisual
extends RefCounted

## Paletas, materiales MultiMesh, shaders ligeros Mobile e iluminación para Pradera, Nieve y Desierto.

const RUTA_SHADER_CUMBRE_NIEVE: String = "res://assets/materials/cumbre_nieve.gdshader"
const RUTA_SHADER_ESCARCHA_COPA: String = "res://assets/materials/escarcha_copa.gdshader"

static var _cache_mat: Dictionary = {}


static func obtener_material_loseta(clave_hex: String, bioma: int) -> Material:
	if bioma == 0: return null
	var id_cache: String = "hex_%d_%s" % [bioma, clave_hex]
	if _cache_mat.has(id_cache): return _cache_mat[id_cache] as Material
	var mat: Material = _crear_loseta_desierto(clave_hex) if bioma == 2 else (_crear_loseta_nieve(clave_hex) if bioma == 1 else null)
	if mat != null: _cache_mat[id_cache] = mat
	return mat


static func configurar_iluminacion_bioma(raiz: Node, bioma: int) -> void:
	if raiz == null: return
	var luz: DirectionalLight3D = raiz.find_child("DirectionalLight3D", false, false) as DirectionalLight3D
	if luz != null:
		luz.shadow_enabled = true; luz.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		luz.directional_shadow_blend_splits = true; luz.shadow_blur = 1.4; luz.directional_shadow_max_distance = 200.0
		if bioma == 2:
			luz.light_color = Color(1.0, 0.90, 0.66, 1.0); luz.light_energy = 1.48; luz.rotation_degrees = Vector3(-50.0, 38.0, 0.0)
		elif bioma == 1:
			luz.light_color = Color(0.90, 0.96, 1.0, 1.0); luz.light_energy = 1.36; luz.rotation_degrees = Vector3(-42.0, 28.0, 0.0)
		else:
			luz.light_color = Color(1.0, 0.91, 0.74, 1.0); luz.light_energy = 1.32; luz.rotation_degrees = Vector3(-46.0, 34.0, 0.0)
	var entorno_nodo: WorldEnvironment = raiz.find_child("WorldEnvironment", false, false) as WorldEnvironment
	if entorno_nodo == null or entorno_nodo.environment == null: return
	var env: Environment = entorno_nodo.environment
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_sky_contribution = 0.68
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 1.06
	env.glow_enabled = true; env.glow_intensity = 0.35; env.glow_bloom = 0.12; env.glow_hdr_threshold = 1.05
	env.sdfgi_enabled = false; env.ssao_enabled = false; env.ssr_enabled = false
	env.fog_enabled = bioma != 0
	if bioma == 2: env.fog_density = 0.0015; env.fog_light_color = Color(0.96, 0.84, 0.60, 1.0)
	elif bioma == 1: env.fog_density = 0.0020; env.fog_light_color = Color(0.84, 0.91, 0.98, 1.0)
	if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
		var cielo: ProceduralSkyMaterial = env.sky.sky_material as ProceduralSkyMaterial
		if bioma == 2:
			cielo.sky_top_color = Color(0.22, 0.56, 0.92, 1.0); cielo.sky_horizon_color = Color(0.98, 0.82, 0.54, 1.0)
			cielo.ground_horizon_color = Color(0.86, 0.72, 0.46, 1.0); cielo.ground_bottom_color = Color(0.42, 0.32, 0.18, 1.0)
		elif bioma == 1:
			cielo.sky_top_color = Color(0.36, 0.60, 0.86, 1.0); cielo.sky_horizon_color = Color(0.82, 0.90, 0.98, 1.0)
			cielo.ground_horizon_color = Color(0.76, 0.83, 0.92, 1.0); cielo.ground_bottom_color = Color(0.38, 0.44, 0.52, 1.0)
		else:
			cielo.sky_top_color = Color(0.22, 0.52, 0.88, 1.0); cielo.sky_horizon_color = Color(0.92, 0.79, 0.58, 1.0)
			cielo.ground_horizon_color = Color(0.68, 0.59, 0.43, 1.0); cielo.ground_bottom_color = Color(0.22, 0.25, 0.18, 1.0)


static func ajustar_agua_oasis(mat_agua: ShaderMaterial) -> void:
	if mat_agua == null: return
	mat_agua.set_shader_parameter("color_profundo", Color(0.05, 0.46, 0.58, 1.0))
	mat_agua.set_shader_parameter("color_orilla", Color(0.24, 0.82, 0.84, 1.0))
	mat_agua.set_shader_parameter("color_cielo_reflejo", Color(0.88, 0.90, 0.78, 1.0))


static func obtener_materiales_decoracion(bioma: int) -> Dictionary:
	if bioma == 2:
		return {
			"roca": _mat_mate("deco_des_roca", Color(0.76, 0.58, 0.38, 1.0), 0.93),
			"mata": _mat_mate("deco_des_mata", Color(0.56, 0.62, 0.28, 1.0), 0.92),
			"puente": _mat_mate("deco_des_puente", Color(0.78, 0.62, 0.40, 1.0), 0.90),
		}
	if bioma == 1:
		return {
			"roca": _mat_mate("deco_nie_roca", Color(0.46, 0.52, 0.60, 1.0), 0.92),
			"mata": _mat_mate("deco_nie_mata", Color(0.78, 0.88, 0.94, 1.0), 0.88),
			"puente": _mat_mate("deco_nie_puente", Color(0.62, 0.68, 0.76, 1.0), 0.90),
		}
	return {
		"roca": FabricaTexturasPBR.obtener_material_terreno("roca_montana"),
		"mata": FabricaTexturasPBR.obtener_material_terreno("cesped_rico"),
		"puente": FabricaTexturasPBR.obtener_material_terreno("roca_montana"),
	}


static func estilizar_vegetacion_bioma(arbol: SceneTree, bioma: int) -> void:
	if arbol == null or bioma == 0: return
	var overlay: Material = _obtener_overlay_vegetacion(bioma)
	if overlay == null: return
	for nodo: Node in arbol.get_nodes_in_group(ComponenteRecurso.GRUPO_RECURSO_RECOLECTABLE):
		if not is_instance_valid(nodo) or nodo is AnimalCazable or nodo is Granja: continue
		var comp: ComponenteRecurso = nodo.get_node_or_null("ComponenteRecurso") as ComponenteRecurso
		if comp == null or comp.tipo_recurso == ResourceManager.TipoRecurso.ORO: continue
		_aplicar_overlay_mallas(nodo, overlay)


static func obtener_color_minimapa(arbol: SceneTree) -> Color:
	var escena: Node = arbol.current_scene if arbol != null else null
	var amb: Node = escena.find_child("AmbientacionMapa", false, false) if escena != null else null
	var b: int = int(amb.get("bioma")) if amb != null else 0
	if b == 2: return Color(0.54, 0.44, 0.25, 1.0)
	if b == 1: return Color(0.56, 0.62, 0.70, 1.0)
	return Color(0.16, 0.27, 0.14, 1.0)


static func _crear_loseta_desierto(clave: String) -> Material:
	match clave:
		"hex_cesped": return _mat_terreno("d_arena", Color(0.88, 0.75, 0.48, 1.0), 0.94, "tierra_camino", 0.30)
		"hex_camino": return _mat_terreno("d_camino", Color(0.74, 0.52, 0.32, 1.0), 0.92, "tierra_camino", 0.35)
		"hex_montana": return _mat_terreno("d_roca", Color(0.76, 0.58, 0.38, 1.0), 0.93, "roca_montana", 0.45)
		"hex_agua": return _mat_mate("d_agua", Color(0.14, 0.68, 0.76, 1.0), 0.20, 0.06)
		"hex_puente": return _mat_mate("d_puente", Color(0.80, 0.65, 0.45, 1.0), 0.88)
	return null


static func _crear_loseta_nieve(clave: String) -> Material:
	match clave:
		"hex_cesped": return _mat_terreno("n_nieve", Color(0.90, 0.94, 0.99, 1.0), 0.86, "cesped_rico", 0.18)
		"hex_camino": return _mat_terreno("n_camino", Color(0.66, 0.73, 0.82, 1.0), 0.90, "roca_montana", 0.30)
		"hex_montana":
			var sh: Shader = load(RUTA_SHADER_CUMBRE_NIEVE) as Shader
			if sh == null: return _mat_terreno("n_roca", Color(0.42, 0.48, 0.56, 1.0), 0.92, "roca_montana", 0.35)
			var sm: ShaderMaterial = ShaderMaterial.new(); sm.shader = sh
			return sm
		"hex_agua": return _mat_mate("n_agua", Color(0.22, 0.48, 0.70, 1.0), 0.22, 0.05)
		"hex_puente": return _mat_mate("n_puente", Color(0.62, 0.69, 0.78, 1.0), 0.90)
	return null


static func _obtener_overlay_vegetacion(bioma: int) -> Material:
	var clave: String = "veg_ov_%d" % bioma
	if _cache_mat.has(clave): return _cache_mat[clave] as Material
	var mat: Material = null
	if bioma == 2:
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_color = Color(0.76, 0.74, 0.24, 0.28); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.92; m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mat = m
	elif bioma == 1:
		var sh: Shader = load(RUTA_SHADER_ESCARCHA_COPA) as Shader
		if sh != null:
			var sm: ShaderMaterial = ShaderMaterial.new(); sm.shader = sh
			mat = sm
	if mat != null: _cache_mat[clave] = mat
	return mat


static func _aplicar_overlay_mallas(nodo: Node, overlay: Material) -> void:
	for h: Node in nodo.get_children():
		if h is MeshInstance3D and not h.name.begins_with("Barra"):
			(h as MeshInstance3D).material_overlay = overlay
		_aplicar_overlay_mallas(h, overlay)


static func _mat_terreno(clave: String, color: Color, rug: float, norm_tipo: String, escala_norm: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = _mat_mate(clave, color, rug)
	var ntex: Texture2D = FabricaTexturasPBR.obtener_normal_terreno(norm_tipo)
	if ntex != null: m.normal_enabled = true; m.normal_texture = ntex; m.normal_scale = escala_norm
	return m


static func _mat_mate(clave: String, color: Color, rug: float, metal: float = 0.0) -> StandardMaterial3D:
	if _cache_mat.has(clave): return _cache_mat[clave] as StandardMaterial3D
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color; m.roughness = rug; m.metallic = metal
	_cache_mat[clave] = m
	return m
