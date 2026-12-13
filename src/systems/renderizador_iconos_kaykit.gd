class_name RenderizadorIconosKayKit
extends RefCounted

## Renderiza retratos 3D de unidades/edificios KayKit en SubViewport 96x96 con encuadre ortogonal completo.

const TAMANO_ICONO: int = 96
const ANGULO_PITCH_DEG: float = -32.0
const ANGULO_YAW_DEG: float = 35.0
const MARGEN_ORTogonal: float = 1.35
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


static func limpiar_cache() -> void:
	_cache.clear()
	_pendientes.clear()


static func regenerar_todos(arbol: SceneTree) -> void:
	limpiar_cache()
	if arbol == null: return
	for c: String in CLAVES_EDIFICIOS: obtener_icono(c, arbol)
	for u: String in CLAVES_UNIDADES: obtener_icono(u, arbol)


static func obtener_icono(clave: String, arbol: SceneTree = null) -> Texture2D:
	var c: String = clave.to_lower()
	if c == "unidad_mitica": c = _resolver_mitica_jugador()
	if not es_clave_3d(c): return GeneradorIconosAoM.obtener_icono(clave)
	if _cache.has(c): return _cache[c] as Texture2D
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
		_pendientes.clear(); _procesando = false; return
	var sv: SubViewport = _crear_subviewport_estudio()
	arbol.root.add_child.call_deferred(sv)
	await arbol.process_frame
	if not is_instance_valid(sv): _procesando = false; return
	var camara: Camera3D = sv.get_node("RaizEstudio/CamaraEstudio") as Camera3D
	var soporte: Node3D = sv.get_node("RaizEstudio/SoporteModelo") as Node3D
	while not _pendientes.is_empty():
		var clave: String = _pendientes.pop_front()
		for h: Node in soporte.get_children(): h.free()
		var modelo: Node3D = _instanciar_modelo_retrato(clave)
		if modelo == null: continue
		soporte.add_child(modelo)
		_encuadrar_camara(camara, modelo)
		sv.render_target_update_mode = SubViewport.UPDATE_ONCE
		await arbol.process_frame
		await arbol.process_frame
		var vp_tex: ViewportTexture = sv.get_texture()
		var img: Image = vp_tex.get_image() if vp_tex != null else null
		if img != null and not img.is_empty() and _tiene_contenido_visible(img):
			var tex_destino: ImageTexture = _cache.get(clave) as ImageTexture
			if tex_destino != null: tex_destino.set_image(img)
	if is_instance_valid(sv): sv.queue_free()
	_procesando = false


static func _crear_subviewport_estudio() -> SubViewport:
	var sv: SubViewport = SubViewport.new()
	sv.name = "EstudioIconosKayKit"
	sv.size = Vector2i(TAMANO_ICONO, TAMANO_ICONO)
	sv.transparent_bg = true; sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var raiz: Node3D = Node3D.new(); raiz.name = "RaizEstudio"; sv.add_child(raiz)
	var soporte: Node3D = Node3D.new(); soporte.name = "SoporteModelo"; raiz.add_child(soporte)
	var cam: Camera3D = Camera3D.new()
	cam.name = "CamaraEstudio"
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 0.05; cam.far = 120.0; cam.current = true
	raiz.add_child(cam)
	var luz_calida: DirectionalLight3D = DirectionalLight3D.new()
	luz_calida.light_color = Color(1.0, 0.94, 0.80, 1.0); luz_calida.light_energy = 1.65
	luz_calida.rotation_degrees = Vector3(-42.0, 38.0, 0.0)
	raiz.add_child(luz_calida)
	var luz_relleno: DirectionalLight3D = DirectionalLight3D.new()
	luz_relleno.light_color = Color(0.78, 0.88, 1.0, 1.0); luz_relleno.light_energy = 0.58
	luz_relleno.shadow_enabled = false
	luz_relleno.rotation_degrees = Vector3(-18.0, -142.0, 0.0)
	raiz.add_child(luz_relleno)
	var we: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.0, 0.0, 0.0, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.88, 0.86, 0.82, 1.0); env.ambient_light_energy = 0.82
	we.environment = env; raiz.add_child(we)
	return sv


static func _instanciar_modelo_retrato(clave: String) -> Node3D:
	var cat: String = "units" if CLAVES_UNIDADES.has(clave) else "buildings"
	var modelo: Node3D = CargadorModelosGLB.intentar_cargar_modelo(clave, cat, 0, null)
	if modelo != null: return modelo
	var respaldo: Node3D = Node3D.new()
	var paleta: Dictionary = PaletasCulturales.obtener_paleta(0)
	if cat == "buildings": ModelosEdificiosAoM.construir(clave, respaldo, paleta)
	else: ConstructorVisualUnidades._catapulta(respaldo, paleta)
	return respaldo


static func _encuadrar_camara(cam: Camera3D, modelo: Node3D) -> void:
	var res: Dictionary = _calcular_aabb_total(modelo, Transform3D.IDENTITY)
	var aabb_total: AABB = res["aabb"] as AABB if bool(res["ok"]) else AABB(Vector3(-0.8, 0.0, -0.8), Vector3(1.6, 2.0, 1.6))
	var centro: Vector3 = aabb_total.get_center()
	var base_cam: Basis = Basis.from_euler(Vector3(deg_to_rad(ANGULO_PITCH_DEG), deg_to_rad(ANGULO_YAW_DEG), 0.0))
	var distancia: float = maxf(aabb_total.size.length() * 2.2, 8.0)
	cam.position = centro + base_cam.z * distancia
	cam.look_at(centro, Vector3.UP)
	var max_ext: float = 0.0
	for i: int in range(8):
		var v: Vector3 = aabb_total.get_endpoint(i) - centro
		max_ext = maxf(max_ext, maxf(absf(v.dot(cam.basis.x)), absf(v.dot(cam.basis.y))))
	var tam_eje: float = maxf(aabb_total.get_longest_axis_size(), 0.5) * MARGEN_ORTogonal
	cam.size = maxf(tam_eje, max_ext * 2.0 * 1.24)


static func _calcular_aabb_total(nodo: Node, xfm_padre: Transform3D) -> Dictionary:
	var xfm: Transform3D = xfm_padre * (nodo as Node3D).transform if nodo is Node3D else xfm_padre
	var ac: AABB = AABB()
	var ok: bool = false
	if nodo is VisualInstance3D and (nodo as Node3D).visible:
		var a_local: AABB = (nodo as VisualInstance3D).get_aabb()
		if a_local.size.length_squared() > 0.0001:
			ac = xfm * a_local
			ok = true
	for hijo: Node in nodo.get_children():
		var sub: Dictionary = _calcular_aabb_total(hijo, xfm)
		if bool(sub["ok"]):
			var a_sub: AABB = sub["aabb"] as AABB
			ac = a_sub if not ok else ac.merge(a_sub)
			ok = true
	return {"aabb": ac, "ok": ok}


static func _tiene_contenido_visible(img: Image) -> bool:
	var w: int = img.get_width(); var h: int = img.get_height()
	for y: int in range(h / 4, (h * 3) / 4, 8):
		for x: int in range(w / 4, (w * 3) / 4, 8):
			if img.get_pixel(x, y).a > 0.08: return true
	return false


static func _resolver_mitica_jugador() -> String:
	var civ: DatosCivilizacion = CivilizacionManager.obtener_civilizacion(0) if CivilizacionManager != null else null
	var id_c: String = civ.id_civilizacion.to_lower() if civ != null else "griegos"
	if id_c == "egipcios": return "anubita"
	if id_c == "nordicos": return "valquiria"
	return "minotauro"
