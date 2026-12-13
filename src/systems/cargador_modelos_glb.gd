class_name CargadorModelosGLB
extends RefCounted

## Carga modelos KayKit .glb (units/buildings/resources), normaliza escala y conecta animaciones Rig_Medium.

const BASE_MODELOS: String = "res://assets/models/"
const RUTA_RIG_GENERAL: String = "res://assets/models/units/rig_general.glb"
const RUTA_RIG_MOVIMIENTO: String = "res://assets/models/units/rig_movement.glb"
const CLIPS_LOOP: PackedStringArray = ["Idle_A", "Idle_B", "Walking_A", "Walking_B", "Running_A", "Running_B", "Interact", "Use_Item", "Throw"]

const ALTURAS_OBJ: Dictionary = {
	"aldeano": 1.65, "hoplita": 1.85, "arquero": 1.75, "caballeria": 2.30, "catapulta": 2.25,
	"minotauro": 2.45, "anubita": 2.25, "valquiria": 2.35,
	"centro_urbano": 4.40, "casa": 2.75, "cuartel": 3.30, "torre": 5.20, "templo": 3.90,
	"granero": 3.40, "almacen": 2.80, "granja": 0.45, "establo": 3.00, "taller_asedio": 3.30,
	"muralla": 2.40, "puerta": 3.00, "arbol": 4.20, "mina_oro": 1.55, "arbusto": 1.25,
}

static var _cache_escenas: Dictionary = {}
static var _biblioteca_rig: AnimationLibrary = null


static func obtener_ruta_esperada(clave: String, categoria: String) -> String:
	return "%s%s/%s.glb" % [BASE_MODELOS, categoria, clave.to_lower()]


static func intentar_cargar_modelo(clave: String, categoria: String, equipo_id: int = -1, entidad_ref: Node3D = null) -> Node3D:
	var ruta: String = obtener_ruta_esperada(clave, categoria)
	if not ResourceLoader.exists(ruta):
		return null
	var escena: PackedScene = _obtener_escena(ruta)
	if escena == null:
		return null
	var instancia: Node3D = escena.instantiate() as Node3D
	if instancia == null:
		return null
	var contenedor: Node3D = Node3D.new()
	contenedor.name = "ModeloGLB_" + clave
	contenedor.add_child(instancia)
	var aabb_norm: AABB = _normalizar_escala_y_base(instancia, clave.to_lower(), categoria, entidad_ref)
	if categoria == "units":
		_conectar_animaciones_rig(contenedor, instancia)
		if equipo_id >= 0:
			DecoradorModelosGLB.aplicar_indicador_unidad(contenedor, instancia, equipo_id, aabb_norm)
	elif categoria == "buildings" and equipo_id >= 0:
		DecoradorModelosGLB.agregar_estandarte_edificio(contenedor, equipo_id, aabb_norm, clave.to_lower() == "granja")
	elif categoria == "resources":
		DecoradorModelosGLB.agregar_detalles_recurso(contenedor, clave.to_lower())
	return contenedor


static func vestir_recurso(entidad: Node3D, tipo_recurso: int) -> bool:
	if entidad == null or entidad is AnimalCazable or entidad is Granja:
		return false
	var clave: String = "arbol" if tipo_recurso == ResourceManager.TipoRecurso.MADERA else ("mina_oro" if tipo_recurso == ResourceManager.TipoRecurso.ORO else "arbusto")
	var modelo: Node3D = intentar_cargar_modelo(clave, "resources", -1, entidad)
	if modelo == null:
		return false
	for hijo: Node in entidad.get_children():
		if hijo is MeshInstance3D and not hijo.name.begins_with("Barra"):
			(hijo as MeshInstance3D).visible = false
	modelo.name = "VisualRecursoGLB"
	entidad.add_child.call_deferred(modelo)
	return true


static func _obtener_escena(ruta: String) -> PackedScene:
	if _cache_escenas.has(ruta):
		return _cache_escenas[ruta] as PackedScene
	var res: PackedScene = load(ruta) as PackedScene
	if res != null:
		_cache_escenas[ruta] = res
	return res


static func _normalizar_escala_y_base(raiz: Node3D, clave: String, categoria: String, entidad_ref: Node3D) -> AABB:
	var caja: AABB = _calcular_aabb(raiz)
	if caja.size.y <= 0.001:
		return AABB(Vector3(-0.5, 0.0, -0.5), Vector3(1.0, 1.8, 1.0))
	var factor: float = float(ALTURAS_OBJ.get(clave, 2.0)) / caja.size.y
	var tam_col: Vector3 = DecoradorModelosGLB.obtener_tamano_colision(entidad_ref)
	if categoria == "buildings" and tam_col.x > 0.2 and tam_col.z > 0.2 and clave != "granja":
		var fx: float = (tam_col.x * 0.96) / maxf(caja.size.x, 0.1)
		var fz: float = (tam_col.z * 0.96) / maxf(caja.size.z, 0.1)
		factor = minf(fx, fz) if clave != "torre" else minf(factor, maxf(fx, fz) * 1.15)
	factor = clampf(factor, 0.08, 18.0)
	raiz.scale = Vector3.ONE * factor
	raiz.position.y = -caja.position.y * factor
	return AABB(caja.position * factor + Vector3(0.0, raiz.position.y, 0.0), caja.size * factor)


static func _conectar_animaciones_rig(contenedor: Node3D, instancia: Node3D) -> void:
	var ap: AnimationPlayer = instancia.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap == null and instancia.find_child("Skeleton3D", true, false) != null:
		var lib: AnimationLibrary = _obtener_biblioteca_rig()
		if lib != null:
			ap = AnimationPlayer.new()
			ap.name = "AnimationPlayer"
			instancia.add_child(ap)
			ap.add_animation_library("", lib)
	if ap != null:
		contenedor.set_meta("animation_player_glb", ap)
		for clip: String in ["Idle", "Idle_A", "Idle_B"]:
			if ap.has_animation(clip):
				ap.play(clip)
				break


static func _obtener_biblioteca_rig() -> AnimationLibrary:
	if _biblioteca_rig != null:
		return _biblioteca_rig
	var lib: AnimationLibrary = AnimationLibrary.new()
	for ruta: String in [RUTA_RIG_GENERAL, RUTA_RIG_MOVIMIENTO]:
		if not ResourceLoader.exists(ruta): continue
		var ps: PackedScene = _obtener_escena(ruta)
		if ps == null: continue
		var tmp: Node3D = ps.instantiate() as Node3D
		var ap: AnimationPlayer = tmp.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap != null:
			for nom: String in ap.get_animation_list():
				if lib.has_animation(nom): continue
				var anim: Animation = ap.get_animation(nom).duplicate() as Animation
				if CLIPS_LOOP.has(nom): anim.loop_mode = Animation.LOOP_LINEAR
				lib.add_animation(nom, anim)
		tmp.free()
	_biblioteca_rig = lib if not lib.get_animation_list().is_empty() else null
	return _biblioteca_rig


static func _calcular_aabb(nodo: Node) -> AABB:
	var ac: AABB = AABB()
	var ok: bool = false
	for hijo: Node in nodo.get_children():
		if hijo is MeshInstance3D:
			var a: AABB = (hijo as MeshInstance3D).get_aabb()
			ac = a if not ok else ac.merge(a)
			ok = true
		var sub: AABB = _calcular_aabb(hijo)
		if sub.size.length_squared() > 0.0001:
			ac = sub if not ok else ac.merge(sub)
			ok = true
	return ac
