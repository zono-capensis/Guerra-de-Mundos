class_name RenderizadorIconosKayKit
extends RefCounted

## Renderiza retratos 3D de unidades/edificios KayKit en SubViewport 96x96 y los cachea en memoria.

const TAMANO_ICONO: int = 96
const CLAVES_UNIDADES: PackedStringArray = [
	"aldeano", "hoplita", "arquero", "caballeria", "catapulta",
	"minotauro", "anubita", "valquiria", "caravana_llama",
]
const CLAVES_EDIFICIOS: PackedStringArray = [
	"centro_urbano", "casa", "granero", "almacen", "granja",
	"cuartel", "establo", "taller_asedio", "templo", "mercado",
	"torre", "muralla", "puerta",
]

static var _cache: Dictionary = {}
static var _pendientes: Array[String] = []
static var _procesando: bool = false


static func es_clave_3d(clave: String) -> bool:
	var c: String = clave.to_lower()
	return CLAVES_UNIDADES.has(c) or CLAVES_EDIFICIOS.has(c)


static func obtener_icono(clave: String, arbol: SceneTree = null) -> Texture2D:
	var c: String = clave.to_lower()
	if c == "unidad_mitica":
		c = _resolver_mitica_jugador()
	if not es_clave_3d(c):
		return GeneradorIconosAoM.obtener_icono(clave)
	if _cache.has(c):
		return _cache[c] as Texture2D
	var respaldo: Texture2D = GeneradorIconosAoM.obtener_icono(c)
	var img_base: Image = respaldo.get_image() if respaldo != null else Image.create(TAMANO_ICONO, TAMANO_ICONO, false, Image.FORMAT_RGBA8)
	var tex: ImageTexture = ImageTexture.create_from_image(img_base)
	_cache[c] = tex
	if arbol != null and arbol.root != null and not _pendientes.has(c):
		_pendientes.append(c)
		if not _procesando:
			_procesando = true
			_procesar_cola(arbol)
	return tex


static func _procesar_cola(arbol: SceneTree) -> void:
	if arbol == null or arbol.root == null or DisplayServer.get_name() == "headless":
		_pendientes.clear()
		_procesando = false
		return
	var sv: SubViewport = _crear_subviewport_estudio()
	arbol.root.add_child.call_deferred(sv)
	await arbol.process_frame
	if not is_instance_valid(sv):
		_procesando = false
		return
	var camara: Camera3D = sv.get_node("RaizEstudio/CamaraEstudio") as Camera3D
	var soporte: Node3D = sv.get_node("RaizEstudio/SoporteModelo") as Node3D
	while not _pendientes.is_empty():
		var clave: String = _pendientes.pop_front()
		for h: Node in soporte.get_children():
			h.queue_free()
		var modelo: Node3D = _instanciar_modelo_retrato(clave)
		if modelo == null:
			continue
		soporte.add_child(modelo)
		_encuadrar_camara(camara, modelo, CLAVES_UNIDADES.has(clave))
		sv.render_target_update_mode = SubViewport.UPDATE_ONCE
		await arbol.process_frame
		await arbol.process_frame
		var vp_tex: ViewportTexture = sv.get_texture()
		var img: Image = vp_tex.get_image() if vp_tex != null else null
		if img != null and not img.is_empty() and _tiene_contenido_visible(img):
			var tex_destino: ImageTexture = _cache.get(clave) as ImageTexture
			if tex_destino != null:
				tex_destino.set_image(img)
	if is_instance_valid(sv):
		sv.queue_free()
	_procesando = false


static func _crear_subviewport_estudio() -> SubViewport:
	var sv: SubViewport = SubViewport.new()
	sv.name = "EstudioIconosKayKit"
	sv.size = Vector2i(TAMANO_ICONO, TAMANO_ICONO)
	sv.transparent_bg = true
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var raiz: Node3D = Node3D.new()
	raiz.name = "RaizEstudio"
	sv.add_child(raiz)
	var soporte: Node3D = Node3D.new()
	soporte.name = "SoporteModelo"
	raiz.add_child(soporte)
	var cam: Camera3D = Camera3D.new()
	cam.name = "CamaraEstudio"
	cam.fov = 34.0
	cam.current = true
	raiz.add_child(cam)
	var luz: DirectionalLight3D = DirectionalLight3D.new()
	luz.light_color = Color(1.0, 0.94, 0.82, 1.0)
	luz.light_energy = 1.65
	luz.rotation_degrees = Vector3(-42.0, 38.0, 0.0)
	raiz.add_child(luz)
	var we: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.0, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.82, 0.76, 1.0)
	env.ambient_light_energy = 0.78
	we.environment = env
	raiz.add_child(we)
	return sv


static func _instanciar_modelo_retrato(clave: String) -> Node3D:
	var cat: String = "units" if CLAVES_UNIDADES.has(clave) else "buildings"
	var modelo: Node3D = CargadorModelosGLB.intentar_cargar_modelo(clave, cat, 0, null)
	if modelo != null:
		return modelo
	var respaldo: Node3D = Node3D.new()
	var paleta: Dictionary = PaletasCulturales.obtener_paleta(0)
	if cat == "buildings":
		ModelosEdificiosAoM.construir(clave, respaldo, paleta)
	else:
		ConstructorVisualUnidades._catapulta(respaldo, paleta)
	return respaldo


static func _encuadrar_camara(cam: Camera3D, modelo: Node3D, es_unidad: bool) -> void:
	var caja: AABB = CargadorModelosGLB._calcular_aabb(modelo)
	if caja.size.length_squared() < 0.01:
		caja = AABB(Vector3(-0.8, 0.0, -0.8), Vector3(1.6, 2.0, 1.6))
	var centro: Vector3 = caja.get_center()
	var radio: float = maxf(caja.size.length() * 0.55, 0.9)
	var dist: float = radio * (2.15 if es_unidad else 2.25)
	var dir: Vector3 = Vector3(0.75, 0.62, 0.92).normalized()
	cam.position = centro + dir * dist
	cam.look_at(centro, Vector3.UP)


static func _tiene_contenido_visible(img: Image) -> bool:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y: int in range(h / 4, (h * 3) / 4, 8):
		for x: int in range(w / 4, (w * 3) / 4, 8):
			if img.get_pixel(x, y).a > 0.08:
				return true
	return false


static func _resolver_mitica_jugador() -> String:
	var civ: DatosCivilizacion = CivilizacionManager.obtener_civilizacion(0) if CivilizacionManager != null else null
	var id_c: String = civ.id_civilizacion.to_lower() if civ != null else "griegos"
	if id_c == "egipcios": return "anubita"
	if id_c == "nordicos": return "valquiria"
	return "minotauro"
