class_name GeneradorTerrenoHexKayKit
extends RefCounted

## Genera la rejilla hexagonal KayKit (260x260 m) mediante MultiMeshInstance3D a Y=0.0 para Mobile.

const CARPETA_TERRENO: String = "res://assets/models/terrain/"
const ESCALA_HEX: float = 2.6
const LIMITE_MAPA: float = 132.0
const LIMITE_PERIMETRO: float = 125.5
const PASO_ROT_HEX: float = PI / 3.0

static var _cache_mallas: Dictionary = {}
static var _cache_aabb: Dictionary = {}


static func generar_en_escena(raiz: Node3D, bioma: int, centros_plaza: Array[Vector3]) -> Node3D:
	if raiz == null:
		return null
	var malla_cesped: Mesh = _obtener_malla("hex_cesped")
	if malla_cesped == null:
		return null
	var aabb_base: AABB = _cache_aabb.get("hex_cesped", AABB(Vector3(-1.0, -1.0, -1.1547), Vector3(2.0, 1.0, 2.3094))) as AABB
	var ancho: float = maxf(aabb_base.size.x, 0.5) * ESCALA_HEX
	var paso_z: float = maxf(aabb_base.size.z, 0.5) * ESCALA_HEX * 0.75
	var y_tope: float = -aabb_base.end.y * ESCALA_HEX

	var listas: Dictionary = {
		"hex_cesped": [] as Array[Transform3D],
		"hex_camino": [] as Array[Transform3D],
		"hex_agua": [] as Array[Transform3D],
		"hex_puente": [] as Array[Transform3D],
		"hex_montana": [] as Array[Transform3D],
	}
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9073 + bioma * 131
	var filas: int = int(ceil((LIMITE_MAPA * 2.0) / paso_z)) + 2
	var cols: int = int(ceil((LIMITE_MAPA * 2.0) / ancho)) + 2
	for r: int in range(filas):
		var z: float = -LIMITE_MAPA - paso_z * 0.5 + float(r) * paso_z
		var desfase_x: float = ancho * 0.5 if (r % 2) == 1 else 0.0
		for c: int in range(cols):
			var x: float = -LIMITE_MAPA - ancho * 0.5 + float(c) * ancho + desfase_x
			_clasificar_celda(Vector2(x, z), bioma, centros_plaza, y_tope, rng, listas)

	var contenedor: Node3D = Node3D.new()
	contenedor.name = "TerrenoHexKayKit"
	raiz.add_child(contenedor)
	for clave: String in ["hex_cesped", "hex_camino", "hex_agua", "hex_puente", "hex_montana"]:
		var xfms: Array[Transform3D] = listas[clave] as Array[Transform3D]
		if xfms.is_empty(): continue
		var mm_node: MultiMeshInstance3D = _crear_multimesh(clave, xfms, clave == "hex_montana", bioma)
		if mm_node != null: contenedor.add_child(mm_node)
	_ocultar_plano_terreno_antiguo(raiz)
	return contenedor


static func _clasificar_celda(p: Vector2, bioma: int, plazas: Array[Vector3], y_tope: float, rng: RandomNumberGenerator, listas: Dictionary) -> void:
	var rot_azar: float = float(rng.randi_range(0, 5)) * PASO_ROT_HEX
	var es_borde: bool = absf(p.x) >= LIMITE_PERIMETRO or absf(p.y) >= LIMITE_PERIMETRO
	if bioma == 2 and absf(p.y) <= 5.4 and not es_borde:
		if absf(p.x + 42.0) <= 10.6 or absf(p.x - 42.0) <= 10.6:
			(listas["hex_puente"] as Array[Transform3D]).append(_xfm(p.x, y_tope, p.y, 0.0, ESCALA_HEX * 1.006, ESCALA_HEX))
		else:
			(listas["hex_agua"] as Array[Transform3D]).append(_xfm(p.x, y_tope, p.y, rot_azar, ESCALA_HEX * 1.006, ESCALA_HEX))
		return
	var en_barrera: bool = bioma == 1 and absf(p.y) <= 6.2 and absf(p.x) >= 19.5 and absf(p.x) <= 105.0
	if es_borde or en_barrera:
		(listas["hex_cesped"] as Array[Transform3D]).append(_xfm(p.x, y_tope, p.y, rot_azar, ESCALA_HEX * 1.006, ESCALA_HEX))
		var esc_m_y: float = rng.randf_range(2.6, 3.9) if en_barrera else rng.randf_range(2.0, 3.2)
		(listas["hex_montana"] as Array[Transform3D]).append(_xfm(p.x, 0.0, p.y, rot_azar, ESCALA_HEX * 1.02, esc_m_y))
		return
	if _es_camino_o_plaza(p, bioma, plazas):
		(listas["hex_camino"] as Array[Transform3D]).append(_xfm(p.x, y_tope, p.y, rot_azar, ESCALA_HEX * 1.006, ESCALA_HEX))
	else:
		(listas["hex_cesped"] as Array[Transform3D]).append(_xfm(p.x, y_tope, p.y, rot_azar, ESCALA_HEX * 1.006, ESCALA_HEX))


static func _es_camino_o_plaza(p: Vector2, bioma: int, plazas: Array[Vector3]) -> bool:
	for centro: Vector3 in plazas:
		var es_base: bool = (absf(centro.x) > 75.0 and absf(centro.z) > 75.0) or centro.z < -95.0
		if p.distance_to(Vector2(centro.x, centro.z)) <= (11.5 if es_base else 7.2):
			return true
	if bioma == 2:
		return (
			_dist_segmento(p, Vector2(-92.0, 92.0), Vector2(-42.0, 7.0)) <= 4.0
			or _dist_segmento(p, Vector2(-42.0, -7.0), Vector2(-92.0, -92.0)) <= 4.0
			or _dist_segmento(p, Vector2(92.0, 92.0), Vector2(42.0, 7.0)) <= 4.0
			or _dist_segmento(p, Vector2(42.0, -7.0), Vector2(92.0, -92.0)) <= 4.0
			or _dist_segmento(p, Vector2(-42.0, -7.0), Vector2(92.0, -92.0)) <= 3.6
		)
	return (
		_dist_segmento(p, Vector2(-92.0, 92.0), Vector2(92.0, -92.0)) <= 4.2
		or _dist_segmento(p, Vector2(-92.0, -92.0), Vector2(92.0, 92.0)) <= 3.8
	)


static func _dist_segmento(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var l2: float = ab.length_squared()
	if l2 <= 0.0001: return p.distance_to(a)
	return p.distance_to(a + ab * clampf((p - a).dot(ab) / l2, 0.0, 1.0))


static func _xfm(x: float, y: float, z: float, rot_y: float, esc_xz: float, esc_y: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(esc_xz, esc_y, esc_xz)), Vector3(x, y, z))


static func _crear_multimesh(clave: String, xfms: Array[Transform3D], con_sombra: bool, bioma: int = 0) -> MultiMeshInstance3D:
	var malla: Mesh = _obtener_malla(clave)
	if malla == null: return null
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malla
	mm.instance_count = xfms.size()
	for i: int in range(xfms.size()): mm.set_instance_transform(i, xfms[i])
	var nodo: MultiMeshInstance3D = MultiMeshInstance3D.new()
	nodo.name = "MultiMesh_" + clave
	nodo.multimesh = mm
	var mat_bioma: Material = PerfilesBiomaVisual.obtener_material_loseta(clave, bioma)
	if mat_bioma != null: nodo.material_override = mat_bioma
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if con_sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return nodo


static func _obtener_malla(clave: String) -> Mesh:
	if _cache_mallas.has(clave): return _cache_mallas[clave] as Mesh
	var ruta: String = CARPETA_TERRENO + clave + ".glb"
	if not ResourceLoader.exists(ruta): return null
	var ps: PackedScene = load(ruta) as PackedScene
	if ps == null: return null
	var inst: Node3D = ps.instantiate() as Node3D
	var mi: MeshInstance3D = _buscar_primera_malla(inst)
	var malla: Mesh = mi.mesh if mi != null else null
	if mi != null and malla != null:
		_cache_mallas[clave] = malla
		_cache_aabb[clave] = mi.get_aabb()
	inst.free()
	return malla


static func _buscar_primera_malla(nodo: Node) -> MeshInstance3D:
	if nodo is MeshInstance3D: return nodo as MeshInstance3D
	for h: Node in nodo.get_children():
		var m: MeshInstance3D = _buscar_primera_malla(h)
		if m != null: return m
	return null


static func _ocultar_plano_terreno_antiguo(raiz: Node3D) -> void:
	for nodo: Node in raiz.get_tree().get_nodes_in_group("terreno"):
		var malla: MeshInstance3D = nodo.find_child("MallaTerreno", true, false) as MeshInstance3D
		if malla != null: malla.visible = false
