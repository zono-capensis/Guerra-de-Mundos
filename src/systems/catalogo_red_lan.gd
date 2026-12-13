class_name CatalogoRedLAN
extends RefCounted

## Utilidades compactas de red LAN: IDs estables por ruta, validación de propiedad e instantáneas 4 Hz.


static func obtener_id_entidad(raiz: Node, entidad: Node) -> String:
	if raiz == null or not is_instance_valid(entidad) or not entidad.is_inside_tree():
		return ""
	return String(raiz.get_path_to(entidad))


static func buscar_entidad(raiz: Node, id_ruta: String) -> Node3D:
	if raiz == null or id_ruta.is_empty():
		return null
	var n: Node = raiz.get_node_or_null(NodePath(id_ruta))
	return n as Node3D if is_instance_valid(n) and not n.is_queued_for_deletion() else null


static func extraer_ids_unidades(raiz: Node, unidades: Array[Node3D]) -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray()
	for u: Node3D in unidades:
		var id_u: String = obtener_id_entidad(raiz, u)
		if not id_u.is_empty(): ids.append(id_u)
	return ids


static func resolver_unidades(raiz: Node, ids: PackedStringArray, equipo_esperado: int = -1) -> Array[Node3D]:
	var res: Array[Node3D] = []
	for id_u: String in ids:
		var u: Node3D = buscar_entidad(raiz, id_u)
		if u == null: continue
		if equipo_esperado >= 0 and BuscadorEntornoRTS.obtener_equipo(u) != equipo_esperado: continue
		res.append(u)
	return res


static func construir_instantanea(raiz: Node) -> Dictionary:
	var unidades: Array = []
	var edificios: Array = []
	var recursos: Dictionary = {}
	if raiz == null or raiz.get_tree() == null:
		return {"u": unidades, "e": edificios, "r": recursos}
	for n: Node in raiz.get_tree().get_nodes_in_group(ComponenteSalud.GRUPO_CON_SALUD):
		if not is_instance_valid(n) or n.is_queued_for_deletion() or not (n is Node3D): continue
		var id_n: String = obtener_id_entidad(raiz, n)
		if id_n.is_empty(): continue
		var s: ComponenteSalud = BuscadorEntornoRTS.buscar_componente_salud(n as Node3D)
		var hp: int = int(round(s.salud_actual)) if s != null else 0
		if n is CharacterBody3D:
			var p: Vector3 = (n as Node3D).global_position
			unidades.append([id_n, snappedf(p.x, 0.05), snappedf(p.z, 0.05), hp])
		elif n is StaticBody3D:
			edificios.append([id_n, hp])
	var rm: Node = raiz.get_tree().root.get_node_or_null("ResourceManager")
	var gs: Node = raiz.get_tree().root.get_node_or_null("GameState")
	if rm != null and gs != null:
		for eq: int in gs.call("obtener_jugadores_activos") as Array:
			var d: Dictionary = rm.call("obtener_todos", eq) as Dictionary
			recursos[eq] = [int(d.get(0, 0)), int(d.get(1, 0)), int(d.get(2, 0)), int(d.get(3, 0))]
	return {"u": unidades, "e": edificios, "r": recursos}


static func aplicar_instantanea(raiz: Node, snap: Dictionary) -> void:
	if raiz == null or snap.is_empty(): return
	for item: Variant in snap.get("u", []) as Array:
		var arr: Array = item as Array
		if arr.size() < 4: continue
		var u: Node3D = buscar_entidad(raiz, String(arr[0]))
		if u == null: continue
		var objetivo: Vector3 = Vector3(float(arr[1]), u.global_position.y, float(arr[2]))
		var dist: float = u.global_position.distance_to(objetivo)
		if dist > 4.0: u.global_position = objetivo
		elif dist > 0.65: u.global_position = u.global_position.lerp(objetivo, 0.35)
		_sincronizar_hp(u, float(arr[3]))
	for item_e: Variant in snap.get("e", []) as Array:
		var arr_e: Array = item_e as Array
		if arr_e.size() < 2: continue
		var ed: Node3D = buscar_entidad(raiz, String(arr_e[0]))
		if ed != null: _sincronizar_hp(ed, float(arr_e[1]))
	var rm: Node = raiz.get_tree().root.get_node_or_null("ResourceManager")
	var recs: Dictionary = snap.get("r", {}) as Dictionary
	if rm != null and not recs.is_empty():
		for eq_var: Variant in recs.keys():
			var eq: int = int(eq_var)
			var vals: Array = recs[eq_var] as Array
			if vals.size() < 4: continue
			for tipo: int in range(4):
				var actual: int = int(rm.call("obtener_recurso", tipo, eq))
				var delta: int = int(vals[tipo]) - actual
				if delta > 0: rm.call("agregar_recurso", tipo, delta, eq)
				elif delta < 0: rm.call("gastar_recursos", {tipo: -delta}, eq)


static func _sincronizar_hp(entidad: Node3D, hp_servidor: float) -> void:
	var s: ComponenteSalud = BuscadorEntornoRTS.buscar_componente_salud(entidad)
	if s == null or not s.esta_vivo(): return
	if hp_servidor <= 0.0:
		s.recibir_dano(s.salud_actual + 10.0, -1)
	elif absf(s.salud_actual - hp_servidor) >= 2.0:
		s.salud_actual = clampf(hp_servidor, 1.0, s.salud_maxima)
		s.salud_cambiada.emit(s.salud_actual, s.salud_maxima)
