class_name CargadorModelosGLB
extends RefCounted

## Carga automática de modelos .glb desde res://assets/models/ con normalización, tinte y AnimationPlayer.

const CARPETA_UNIDADES: String = "res://assets/models/units/"
const CARPETA_EDIFICIOS: String = "res://assets/models/buildings/"
const PALABRAS_TINTE: PackedStringArray = ["bando", "team", "banner", "capa", "escudo", "flag"]

const ALTURAS_OBJETIVO: Dictionary = {
	"aldeano": 1.65, "hoplita": 1.85, "arquero": 1.75, "caballeria": 2.35, "catapulta": 2.30,
	"minotauro": 2.55, "anubita": 2.45, "valquiria": 2.50,
	"centro_urbano": 4.40, "casa": 2.80, "cuartel": 3.40, "torre": 5.20, "templo": 4.20,
	"granero": 3.00, "almacen": 2.80, "granja": 0.45, "establo": 3.20, "taller_asedio": 3.30,
	"muralla": 2.40, "puerta": 3.00,
}

static var _cache_escenas: Dictionary = {}


static func obtener_ruta_esperada(clave: String, es_unidad: bool) -> String:
	return (CARPETA_UNIDADES if es_unidad else CARPETA_EDIFICIOS) + clave.to_lower() + ".glb"


static func intentar_cargar_modelo(clave: String, es_unidad: bool, equipo_id: int) -> Node3D:
	var ruta: String = obtener_ruta_esperada(clave, es_unidad)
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
	_normalizar_escala_y_base(instancia, float(ALTURAS_OBJETIVO.get(clave.to_lower(), 2.0)))
	var mat_bando: StandardMaterial3D = FabricaTexturasPBR.obtener_material_arquitectura("tela_bando", equipo_id)
	_aplicar_tinte_equipo_recursivo(instancia, mat_bando)
	var anim: AnimationPlayer = _buscar_animation_player(instancia)
	if anim != null:
		contenedor.set_meta("animation_player_glb", anim)
		if anim.has_animation("Idle"):
			anim.play("Idle")
	return contenedor


static func _obtener_escena(ruta: String) -> PackedScene:
	if _cache_escenas.has(ruta):
		return _cache_escenas[ruta] as PackedScene
	var res: PackedScene = load(ruta) as PackedScene
	if res != null:
		_cache_escenas[ruta] = res
	return res


static func _normalizar_escala_y_base(raiz: Node3D, altura_deseada: float) -> void:
	var caja: AABB = _calcular_aabb(raiz)
	if caja.size.y <= 0.001:
		return
	var factor: float = clampf(altura_deseada / caja.size.y, 0.05, 25.0)
	raiz.scale = Vector3.ONE * factor
	raiz.position.y = -caja.position.y * factor


static func _calcular_aabb(nodo: Node) -> AABB:
	var acumulado: AABB = AABB()
	var tiene_malla: bool = false
	for hijo: Node in nodo.get_children():
		if hijo is MeshInstance3D:
			var mi: MeshInstance3D = hijo as MeshInstance3D
			var aabb_local: AABB = mi.get_aabb()
			if not tiene_malla:
				acumulado = aabb_local
				tiene_malla = true
			else:
				acumulado = acumulado.merge(aabb_local)
		var sub: AABB = _calcular_aabb(hijo)
		if sub.size.length_squared() > 0.0001:
			acumulado = sub if not tiene_malla else acumulado.merge(sub)
			tiene_malla = true
	return acumulado


static func _aplicar_tinte_equipo_recursivo(nodo: Node, mat_bando: Material) -> void:
	if nodo is MeshInstance3D:
		var mi: MeshInstance3D = nodo as MeshInstance3D
		if _coincide_tinte(mi.name):
			mi.material_override = mat_bando
		elif mi.mesh != null:
			for s: int in range(mi.mesh.get_surface_count()):
				if _coincide_tinte(mi.mesh.surface_get_name(s)):
					mi.set_surface_override_material(s, mat_bando)
	for hijo: Node in nodo.get_children():
		_aplicar_tinte_equipo_recursivo(hijo, mat_bando)


static func _coincide_tinte(nombre: String) -> bool:
	var n: String = nombre.to_lower()
	for palabra: String in PALABRAS_TINTE:
		if n.contains(palabra):
			return true
	return false


static func _buscar_animation_player(nodo: Node) -> AnimationPlayer:
	if nodo is AnimationPlayer:
		return nodo as AnimationPlayer
	for hijo: Node in nodo.get_children():
		var hallado: AnimationPlayer = _buscar_animation_player(hijo)
		if hallado != null:
			return hallado
	return null
