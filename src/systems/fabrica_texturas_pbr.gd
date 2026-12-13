class_name FabricaTexturasPBR
extends RefCounted

## Fábrica estática de materiales mate KayKit (forest_texture.png) y PBR cacheados para Mobile.

const RUTA_TEXTURA_FOREST: String = "res://assets/models/resources/forest_texture.png"

static var _cache_materiales: Dictionary = {}
static var _cache_texturas: Dictionary = {}
static var _paleta_kaykit: Dictionary = {}


static func obtener_paleta_kaykit_terreno() -> Dictionary:
	if not _paleta_kaykit.is_empty():
		return _paleta_kaykit
	var verde_claro: Color = Color(0.41, 0.68, 0.24)
	var verde_oscuro: Color = Color(0.14, 0.50, 0.22)
	var ocre: Color = Color(0.86, 0.44, 0.20)
	var tierra_oscura: Color = Color(0.63, 0.29, 0.16)
	var roca_clara: Color = Color(0.61, 0.65, 0.68)
	var roca_oscura: Color = Color(0.41, 0.44, 0.46)
	if ResourceLoader.exists(RUTA_TEXTURA_FOREST):
		var tex: Texture2D = load(RUTA_TEXTURA_FOREST) as Texture2D
		var img: Image = tex.get_image() if tex != null else null
		if img != null and not img.is_empty():
			if img.is_compressed():
				img.decompress()
			var w: int = img.get_width()
			var h: int = img.get_height()
			var x_muestra: int = clampi(w / 16, 0, w - 1)
			verde_claro = img.get_pixel(x_muestra, clampi(h / 16, 0, h - 1))
			verde_oscuro = img.get_pixel(x_muestra, clampi((h * 3) / 16, 0, h - 1))
			ocre = img.get_pixel(x_muestra, clampi((h * 5) / 16, 0, h - 1))
			tierra_oscura = img.get_pixel(x_muestra, clampi((h * 7) / 16, 0, h - 1))
			roca_clara = img.get_pixel(x_muestra, clampi((h * 9) / 16, 0, h - 1))
			roca_oscura = img.get_pixel(x_muestra, clampi((h * 11) / 16, 0, h - 1))
	_paleta_kaykit = {
		"cesped": verde_oscuro.lerp(verde_claro, 0.62),
		"pradera": verde_claro.lerp(Color(0.50, 0.64, 0.26), 0.35),
		"tierra": tierra_oscura.lerp(ocre, 0.42).lerp(Color(0.55, 0.44, 0.28), 0.45),
		"arena": ocre.lerp(Color(0.80, 0.72, 0.48), 0.68),
		"roca_clara": roca_clara,
		"roca_oscura": roca_oscura,
	}
	return _paleta_kaykit


static func obtener_material_terreno(clave: String) -> StandardMaterial3D:
	var id_c: String = "terreno_" + clave
	if _cache_materiales.has(id_c):
		return _cache_materiales[id_c] as StandardMaterial3D
	var pal: Dictionary = obtener_paleta_kaykit_terreno()
	var mat: StandardMaterial3D = null
	match clave:
		"cesped_rico":
			var c: Color = pal["cesped"] as Color
			var p: Color = pal["pradera"] as Color
			mat = _pbr(id_c, [c.darkened(0.08), c, p], 0.95, 0.0, 0.32, 0.035, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3, Vector3(0.14, 0.14, 0.14))
		"tierra_camino":
			var t: Color = pal["tierra"] as Color
			mat = _pbr(id_c, [t.darkened(0.12), t, t.lightened(0.10)], 0.95, 0.0, 0.40, 0.05, FastNoiseLite.TYPE_PERLIN, 3, Vector3(0.22, 0.22, 0.22))
		"roca_montana":
			var ro: Color = pal["roca_oscura"] as Color
			var rc: Color = pal["roca_clara"] as Color
			mat = _pbr(id_c, [ro.darkened(0.10), ro.lerp(rc, 0.5), rc], 0.95, 0.0, 0.85, 0.045, FastNoiseLite.TYPE_CELLULAR, 3, Vector3(0.18, 0.18, 0.18))
		"arena_ribera":
			var a: Color = pal["arena"] as Color
			mat = _pbr(id_c, [a.darkened(0.10), a, a.lightened(0.08)], 0.95, 0.0, 0.30, 0.055, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3, Vector3(0.20, 0.20, 0.20))
		_:
			return obtener_material_terreno("cesped_rico")
	mat.metallic_specular = 0.04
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
			mat = _pbr(id_c, [Color(0.82, 0.80, 0.75), Color(0.92, 0.90, 0.85), Color(0.97, 0.95, 0.91)], 0.74, 0.0, 0.40, 0.04, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3, Vector3(0.45, 0.45, 0.45))
		"arenisca_egipcia":
			mat = _pbr(id_c, [Color(0.72, 0.59, 0.37), Color(0.84, 0.72, 0.48), Color(0.92, 0.82, 0.58)], 0.90, 0.0, 0.70, 0.05, FastNoiseLite.TYPE_PERLIN, 3, Vector3(0.42, 0.42, 0.42))
		"madera_nordica":
			mat = _pbr(id_c, [Color(0.32, 0.21, 0.12), Color(0.44, 0.29, 0.16), Color(0.54, 0.37, 0.21)], 0.90, 0.0, 0.75, 0.06, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3, Vector3(0.55, 0.25, 0.55))
		"teja_terracota":
			mat = _pbr(id_c, [Color(0.62, 0.26, 0.16), Color(0.76, 0.34, 0.21), Color(0.84, 0.42, 0.26)], 0.86, 0.0, 0.65, 0.07, FastNoiseLite.TYPE_CELLULAR, 2, Vector3(0.65, 0.65, 0.65))
		"metal_bronce":
			mat = _pbr(id_c, [Color(0.66, 0.48, 0.18), Color(0.82, 0.64, 0.24), Color(0.94, 0.78, 0.34)], 0.32, 0.75, 0.30, 0.08, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3, Vector3(0.60, 0.60, 0.60))
		_:
			return obtener_material_arquitectura("marmol_griego")
	_cache_materiales[id_c] = mat
	return mat


static func obtener_normal_terreno(clave: String = "cesped_rico") -> NoiseTexture2D:
	var id_norm: String = "norm_terreno_" + clave
	if _cache_texturas.has(id_norm):
		return _cache_texturas[id_norm] as NoiseTexture2D
	return _crear_ruido(id_norm, 0.036, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 3, null, true, 4.5)


static func _obtener_tela_bando(equipo_id: int) -> StandardMaterial3D:
	var base: Color = GameState.obtener_color_jugador(equipo_id) if GameState != null else (Color(0.88, 0.18, 0.18, 1.0) if equipo_id >= 1 else Color(0.16, 0.45, 0.92, 1.0))
	var id_c: String = "arq_tela_bando_%s" % base.to_html(false)
	if _cache_materiales.has(id_c):
		return _cache_materiales[id_c] as StandardMaterial3D
	var mat: StandardMaterial3D = _pbr("tela_base", [base.darkened(0.16), base, base.lightened(0.12)], 0.82, 0.0, 0.42, 0.09, FastNoiseLite.TYPE_PERLIN, 2, Vector3(0.8, 0.8, 0.8), id_c)
	_cache_materiales[id_c] = mat
	return mat


static func _pbr(clave_r: String, colores: Array[Color], rug: float, met: float, n_esc: float, freq: float, tipo: int, oct: int, uv_esc: Vector3, clave_alb: String = "") -> StandardMaterial3D:
	var grad: Gradient = Gradient.new()
	grad.colors = PackedColorArray(colores)
	grad.offsets = PackedFloat32Array([0.0, 0.52, 1.0])
	var id_a: String = "alb_" + (clave_alb if not clave_alb.is_empty() else clave_r)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.albedo_texture = _crear_ruido(id_a, freq, tipo, oct, grad, false, 3.0)
	mat.roughness = rug
	mat.metallic = met
	mat.normal_enabled = true
	mat.normal_texture = _crear_ruido("norm_" + clave_r, freq * 1.3, tipo, oct, null, true, 4.5)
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
	tex.width = 256; tex.height = 256; tex.seamless = true; tex.seamless_blend_skirt = 0.25
	tex.as_normal_map = como_normal
	if como_normal: tex.bump_strength = bump
	if grad != null: tex.color_ramp = grad
	tex.noise = ruido
	_cache_texturas[clave] = tex
	return tex
