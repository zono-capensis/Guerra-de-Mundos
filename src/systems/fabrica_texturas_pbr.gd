class_name FabricaTexturasPBR
extends RefCounted

## Fábrica estática de materiales PBR con NoiseTexture2D (albedo + normal + rugosidad) para Mobile.

static var _cache_materiales: Dictionary = {}
static var _cache_texturas: Dictionary = {}


static func obtener_material_terreno(clave: String) -> StandardMaterial3D:
	var id_c: String = "terreno_" + clave
	if _cache_materiales.has(id_c):
		return _cache_materiales[id_c] as StandardMaterial3D
	var mat: StandardMaterial3D = null
	match clave:
		"cesped_rico":
			mat = _pbr(id_c, [Color(0.24, 0.40, 0.16), Color(0.34, 0.50, 0.21), Color(0.45, 0.55, 0.25)], 0.88, 0.0, 0.65, 0.035, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 4, Vector3(0.14, 0.14, 0.14))
		"tierra_camino":
			mat = _pbr(id_c, [Color(0.38, 0.29, 0.18), Color(0.50, 0.39, 0.25), Color(0.60, 0.48, 0.31)], 0.92, 0.0, 0.85, 0.055, FastNoiseLite.TYPE_PERLIN, 4, Vector3(0.24, 0.24, 0.24))
		"roca_montana":
			mat = _pbr(id_c, [Color(0.32, 0.32, 0.31), Color(0.49, 0.48, 0.45), Color(0.66, 0.64, 0.59)], 0.92, 0.0, 1.25, 0.045, FastNoiseLite.TYPE_CELLULAR, 3, Vector3(0.18, 0.18, 0.18))
		"arena_ribera":
			mat = _pbr(id_c, [Color(0.64, 0.54, 0.35), Color(0.76, 0.67, 0.46), Color(0.84, 0.76, 0.55)], 0.90, 0.0, 0.55, 0.06, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3, Vector3(0.20, 0.20, 0.20))
		_:
			return obtener_material_terreno("cesped_rico")
	_cache_materiales[id_c] = mat
	return mat


static func obtener_material_arquitectura(clave: String, equipo_id: int = 0) -> StandardMaterial3D:
	if clave == "tela_bando":
		return _obtener_tela_bando(equipo_id)
	var id_c: String = "arq_" + clave
	if _cache_materiales.has(id_c):
		return _cache_materiales[id_c] as StandardMaterial3D
	var mat: StandardMaterial3D = null
	match clave:
		"marmol_griego":
			mat = _pbr(id_c, [Color(0.82, 0.80, 0.75), Color(0.92, 0.90, 0.85), Color(0.97, 0.95, 0.91)], 0.68, 0.0, 0.45, 0.04, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 4, Vector3(0.45, 0.45, 0.45))
		"arenisca_egipcia":
			mat = _pbr(id_c, [Color(0.72, 0.59, 0.37), Color(0.84, 0.72, 0.48), Color(0.92, 0.82, 0.58)], 0.88, 0.0, 0.85, 0.05, FastNoiseLite.TYPE_PERLIN, 4, Vector3(0.42, 0.42, 0.42))
		"madera_nordica":
			mat = _pbr(id_c, [Color(0.28, 0.18, 0.10), Color(0.40, 0.26, 0.14), Color(0.50, 0.34, 0.19)], 0.86, 0.0, 0.90, 0.065, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3, Vector3(0.55, 0.25, 0.55))
		"teja_terracota":
			mat = _pbr(id_c, [Color(0.62, 0.26, 0.16), Color(0.76, 0.34, 0.21), Color(0.84, 0.42, 0.26)], 0.82, 0.0, 0.80, 0.075, FastNoiseLite.TYPE_CELLULAR, 2, Vector3(0.65, 0.65, 0.65))
		"metal_bronce":
			mat = _pbr(id_c, [Color(0.66, 0.48, 0.18), Color(0.82, 0.64, 0.24), Color(0.94, 0.78, 0.34)], 0.32, 0.75, 0.35, 0.08, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3, Vector3(0.60, 0.60, 0.60))
		_:
			return obtener_material_arquitectura("marmol_griego")
	_cache_materiales[id_c] = mat
	return mat


static func obtener_normal_terreno(clave: String = "cesped_rico") -> NoiseTexture2D:
	var id_norm: String = "norm_terreno_" + clave
	if _cache_texturas.has(id_norm):
		return _cache_texturas[id_norm] as NoiseTexture2D
	var freq: float = 0.045 if clave == "roca_montana" else 0.038
	var tipo: int = FastNoiseLite.TYPE_CELLULAR if clave == "roca_montana" else FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	return _crear_ruido(id_norm, freq, tipo, 4, null, true, 6.5)


static func _obtener_tela_bando(equipo_id: int) -> StandardMaterial3D:
	var civ_idx: int = PaletasCulturales.obtener_indice_civilizacion(equipo_id)
	var id_c: String = "arq_tela_bando_%d_%d" % [equipo_id, civ_idx]
	if _cache_materiales.has(id_c):
		return _cache_materiales[id_c] as StandardMaterial3D
	var base: Color = PaletasCulturales.obtener_color_bando(equipo_id, civ_idx)
	var mat: StandardMaterial3D = _pbr("tela_base", [base.darkened(0.22), base, base.lightened(0.14)], 0.78, 0.0, 0.55, 0.09, FastNoiseLite.TYPE_PERLIN, 3, Vector3(0.8, 0.8, 0.8), id_c)
	_cache_materiales[id_c] = mat
	return mat


static func _pbr(clave_r: String, colores: Array[Color], rug: float, met: float, n_esc: float, freq: float, tipo: int, oct: int, uv_esc: Vector3, clave_alb: String = "") -> StandardMaterial3D:
	var grad: Gradient = Gradient.new()
	grad.colors = PackedColorArray(colores)
	grad.offsets = PackedFloat32Array([0.0, 0.52, 1.0])
	var id_a: String = "alb_" + (clave_alb if not clave_alb.is_empty() else clave_r)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.albedo_texture = _crear_ruido(id_a, freq, tipo, oct, grad, false, 4.0)
	mat.roughness = rug
	mat.roughness_texture = _crear_ruido("rough_" + clave_r, freq * 1.1, tipo, 2, null, false, 2.0)
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat.metallic = met
	mat.normal_enabled = true
	mat.normal_texture = _crear_ruido("norm_" + clave_r, freq * 1.35, tipo, oct, null, true, 6.0)
	mat.normal_scale = n_esc
	mat.uv1_triplanar = true
	mat.uv1_scale = uv_esc
	return mat


static func _crear_ruido(clave: String, freq: float, tipo: int, oct: int, grad: Gradient, como_normal: bool, bump: float) -> NoiseTexture2D:
	if _cache_texturas.has(clave):
		return _cache_texturas[clave] as NoiseTexture2D
	var ruido: FastNoiseLite = FastNoiseLite.new()
	ruido.noise_type = tipo as FastNoiseLite.NoiseType
	ruido.frequency = freq
	ruido.fractal_octaves = oct
	ruido.seed = absi(clave.hash()) % 100000
	var tex: NoiseTexture2D = NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.seamless_blend_skirt = 0.25
	tex.as_normal_map = como_normal
	if como_normal:
		tex.bump_strength = bump
	if grad != null:
		tex.color_ramp = grad
	tex.noise = ruido
	_cache_texturas[clave] = tex
	return tex
