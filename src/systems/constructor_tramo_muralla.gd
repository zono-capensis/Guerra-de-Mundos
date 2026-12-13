class_name ConstructorTramoMuralla
extends RefCounted

## Trazado de murallas en 2 puntos (inicio -> fin) con fantasmas alineados, validación y costo total.

const LONGITUD_SEGMENTO: float = 3.5
const MAX_SEGMENTOS: int = 20
const COLOR_VALIDO: Color = Color(0.20, 0.95, 0.35, 0.48)
const COLOR_INVALIDO: Color = Color(0.95, 0.22, 0.22, 0.48)

var _padre: Node = null; var _datos: DatosEdificio = null; var _tiene_inicio: bool = false
var _punto_inicio: Vector3 = Vector3.ZERO; var _rotacion_base_rad: float = 0.0; var _contenedor: Node3D = null
var _segmentos: Array[Dictionary] = []; var _mat_verde: StandardMaterial3D = null; var _mat_rojo: StandardMaterial3D = null
var _forma_check: BoxShape3D = null

func iniciar(padre: Node, datos: DatosEdificio) -> void:
	limpiar(); _padre = padre; _datos = datos; _tiene_inicio = false; _rotacion_base_rad = 0.0
	if _padre == null or _datos == null: return
	_mat_verde = _crear_mat(COLOR_VALIDO); _mat_rojo = _crear_mat(COLOR_INVALIDO)
	_forma_check = BoxShape3D.new()
	_forma_check.size = Vector3(maxf(_datos.tamano_huella.x - 0.25, 0.5), maxf(_datos.tamano_huella.y - 0.2, 0.5), maxf(_datos.tamano_huella.z - 0.15, 0.4))
	_contenedor = Node3D.new(); _contenedor.name = "FantasmasMuralla"; _padre.add_child(_contenedor)

func esta_fijado_inicio() -> bool: return _tiene_inicio
func rotar_90() -> void: _rotacion_base_rad = fmod(_rotacion_base_rad + PI * 0.5, TAU)
func fijar_inicio(pos_suelo: Vector3) -> void:
	_punto_inicio = Vector3(pos_suelo.x, 0.0, pos_suelo.z); _tiene_inicio = true; actualizar_cursor(_punto_inicio)


func actualizar_cursor(pos_suelo: Vector3) -> void:
	if not is_instance_valid(_contenedor) or _datos == null: return
	var fin: Vector3 = Vector3(pos_suelo.x, 0.0, pos_suelo.z)
	if not _tiene_inicio:
		_reconstruir_fantasmas([{"pos": fin, "rot": _rotacion_base_rad}])
		return
	var delta: Vector3 = fin - _punto_inicio
	delta.y = 0.0
	var dist: float = delta.length()
	var lista: Array[Dictionary] = []
	if dist < 0.8:
		lista.append({"pos": _punto_inicio, "rot": _rotacion_base_rad})
	else:
		var dir: Vector3 = delta / dist
		var rot_y: float = atan2(-dir.z, dir.x)
		var cantidad: int = clampi(int(floor(dist / LONGITUD_SEGMENTO)) + 1, 1, MAX_SEGMENTOS)
		for i: int in range(cantidad):
			lista.append({"pos": _punto_inicio + dir * (float(i) * LONGITUD_SEGMENTO), "rot": rot_y})
	_reconstruir_fantasmas(lista)


func obtener_segmentos_validos() -> Array[Dictionary]:
	var validos: Array[Dictionary] = []
	for s: Dictionary in _segmentos:
		if bool(s.get("valido", false)):
			validos.append(s)
	return validos


func confirmar(escena_obra: PackedScene, constructores: Array[Node3D]) -> Array[Node3D]:
	var creados: Array[Node3D] = []
	if _datos == null or _padre == null: return creados
	var validos: Array[Dictionary] = obtener_segmentos_validos()
	if validos.is_empty(): return creados
	var costo_total: Dictionary = _calcular_costo_total(validos.size())
	if ResourceManager == null or not ResourceManager.gastar_recursos(costo_total, 0):
		return creados
	var es_qa: bool = GameState != null and GameState.modo_prueba
	var primera_obra: EdificioEnConstruccion = null
	for s: Dictionary in validos:
		var pos: Vector3 = s["pos"] as Vector3
		var rot_y: float = float(s["rot"])
		if es_qa and _datos.escena_final != null:
			var muro: Node3D = _datos.escena_final.instantiate() as Node3D
			if muro != null:
				muro.set("equipo_id", 0)
				_padre.add_child(muro)
				muro.global_position = pos
				muro.rotation.y = rot_y
				creados.append(muro)
		elif escena_obra != null:
			var obra: EdificioEnConstruccion = escena_obra.instantiate() as EdificioEnConstruccion
			if obra != null:
				_padre.add_child(obra)
				obra.global_position = pos
				obra.rotation.y = rot_y
				obra.configurar(_datos, 0)
				if primera_obra == null: primera_obra = obra
				creados.append(obra)
	if not creados.is_empty():
		InicializadorNavegacion.solicitar_rehorneado_activo(_padre.get_tree())
		if primera_obra != null and not constructores.is_empty() and CommandBus != null:
			CommandBus.emitir_orden_construir(constructores, primera_obra, 0)
	limpiar()
	return creados


func limpiar() -> void:
	if is_instance_valid(_contenedor): _contenedor.queue_free()
	_contenedor = null; _segmentos.clear(); _tiene_inicio = false
	if EventBus != null: EventBus.notificar_tooltip_ocultar()


func _reconstruir_fantasmas(specs: Array[Dictionary]) -> void:
	for h: Node in _contenedor.get_children(): h.queue_free()
	_segmentos.clear()
	var validos_espaciales: int = 0
	for sp: Dictionary in specs:
		var ok: bool = _validar_espacio(sp["pos"] as Vector3, float(sp["rot"]))
		if ok: validos_espaciales += 1
		_segmentos.append({"pos": sp["pos"], "rot": sp["rot"], "espacial": ok, "valido": false})
	var costo_total: Dictionary = _calcular_costo_total(maxi(validos_espaciales, 1))
	var alcanza: bool = ResourceManager != null and ResourceManager.tiene_recursos(costo_total, 0)
	var caja_m: BoxMesh = BoxMesh.new()
	caja_m.size = _datos.tamano_huella
	for s: Dictionary in _segmentos:
		s["valido"] = bool(s["espacial"]) and alcanza
		var m: MeshInstance3D = MeshInstance3D.new()
		m.mesh = caja_m
		m.material_override = _mat_verde if bool(s["valido"]) else _mat_rojo
		m.position = (s["pos"] as Vector3) + Vector3(0.0, _datos.tamano_huella.y * 0.5, 0.0)
		m.rotation.y = float(s["rot"])
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_contenedor.add_child(m)
	if EventBus != null and _tiene_inicio:
		EventBus.notificar_tooltip_accion({
			"titulo": "Tramo de Muralla (%d segmentos)" % validos_espaciales,
			"descripcion": "Pulsa para construir el tramo continuo. Clic derecho o Cancelar para anular.",
			"costos": costo_total,
			"aviso": "Sin recursos suficientes para todo el tramo." if not alcanza else "",
		})


func _calcular_costo_total(cantidad: int) -> Dictionary:
	var base: Dictionary = CivilizacionManager.obtener_costo_edificio_ajustado(_datos, 0) if CivilizacionManager != null else _datos.obtener_diccionario_costos()
	var total: Dictionary = {}
	for k: Variant in base.keys():
		total[int(k)] = int(base[k]) * maxi(cantidad, 1)
	return total


func _validar_espacio(pos: Vector3, rot_y: float) -> bool:
	var mundo: World3D = _contenedor.get_world_3d()
	if mundo == null or _forma_check == null: return false
	var q_ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(pos + Vector3(0.0, 5.0, 0.0), pos + Vector3(0.0, -5.0, 0.0))
	var col_suelo: Node = mundo.direct_space_state.intersect_ray(q_ray).get("collider") as Node
	if col_suelo == null or not col_suelo.is_in_group("terreno"): return false
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	q.shape = _forma_check
	q.transform = Transform3D(Basis(Vector3.UP, rot_y), pos + Vector3(0.0, _datos.tamano_huella.y * 0.5 + 0.15, 0.0))
	q.collide_with_bodies = true; q.collide_with_areas = false
	for hit: Dictionary in mundo.direct_space_state.intersect_shape(q, 12):
		var c: Node = hit.get("collider") as Node
		if c != null and not c.is_in_group("terreno"): return false
	return true


func _crear_mat(color: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	return m
