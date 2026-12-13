class_name CooperacionMovimiento3D
extends RefCounted

## Cooperación entre aliados: acción activa, cesión lateral de paso, esquiva tangencial y formación.

const GRUPO_MOVILES: StringName = &"unidades_moviles_rts"
const RADIO_PROXIMIDAD_FRONTAL: float = 1.4
const DISTANCIA_CESION: float = 1.6
const UMBRAL_DOT_FRONTAL: float = 0.25

static func tiene_accion_activa(cuerpo: CharacterBody3D, mov: ComponenteMovimiento3D) -> bool:
	if cuerpo == null: return false
	if mov != null and mov.esta_en_movimiento_activo(): return true
	var rec: ComponenteRecolector = _buscar_recolector(cuerpo)
	if rec != null and rec.obtener_estado() != ComponenteRecolector.Estado.INACTIVO: return true
	var con: ComponenteConstructor = BuscadorEntornoRTS.buscar_componente_constructor(cuerpo)
	if con != null and con.obtener_estado() != ComponenteConstructor.Estado.INACTIVO: return true
	var com: ComponenteCombate = BuscadorEntornoRTS.buscar_componente_combate(cuerpo)
	if com != null and com.obtener_estado() != ComponenteCombate.Estado.INACTIVO: return true
	var ven: ComponenteVenerador = BuscadorEntornoRTS.buscar_componente_venerador(cuerpo)
	if ven != null and ven.obtener_estado() != ComponenteVenerador.Estado.INACTIVO: return true
	return false

static func calcular_destino_formacion(centro: Vector3, indice: int, total: int, separacion: float) -> Vector3:
	if total <= 1 or indice == 0 and total > 2: return centro
	if total == 2: return centro + Vector3((-0.5 if indice == 0 else 0.5) * separacion, 0.0, 0.0)
	var restante: int = indice - 1
	var anillo: int = 1
	while restante >= anillo * 6:
		restante -= anillo * 6
		anillo += 1
	var en_anillo: int = mini(anillo * 6, total - 1 - (anillo - 1) * anillo * 3)
	var angulo: float = (TAU / float(maxi(en_anillo, 1))) * float(restante)
	return centro + Vector3(cos(angulo) * float(anillo) * separacion, 0.0, sin(angulo) * float(anillo) * separacion)

static func calcular_punto_desvio(origen: Vector3, destino: Vector3, lado: float, mapa_nav: RID) -> Vector3:
	var dir: Vector3 = Vector3(destino.x - origen.x, 0.0, destino.z - origen.z)
	dir = dir.normalized() if dir.length_squared() > 0.001 else Vector3.RIGHT
	var candidato: Vector3 = origen + dir.rotated(Vector3.UP, lado * PI * 0.45) * 2.2
	var punto: Vector3 = NavigationServer3D.map_get_closest_point(mapa_nav, candidato) if mapa_nav.is_valid() else candidato
	return Vector3(punto.x, 0.0, punto.z)

static func elegir_punto_cesion(
	cuerpo: CharacterBody3D,
	mapa_nav: RID,
	direccion_bloqueador: Vector3,
	posicion_bloqueador: Vector3 = Vector3.INF,
	distancia: float = DISTANCIA_CESION
) -> Dictionary:
	if cuerpo == null: return { "valido": false }
	var dir: Vector3 = Vector3(direccion_bloqueador.x, 0.0, direccion_bloqueador.z)
	dir = dir.normalized() if dir.length_squared() > 0.001 else Vector3.FORWARD
	var lateral: Vector3 = dir.cross(Vector3.UP).normalized()
	var pref: float = _signo_preferido(cuerpo, lateral, posicion_bloqueador)
	var candidatos_dir: Array[Vector3] = [
		lateral * pref,
		-lateral * pref,
		(lateral * pref * 0.8 + dir * 0.6).normalized(),
		(-lateral * pref * 0.8 + dir * 0.6).normalized(),
	]
	var mejor_punto: Vector3 = Vector3.ZERO
	var mejor_error: float = INF
	var encontrado: bool = false
	for i: int in range(candidatos_dir.size()):
		var objetivo: Vector3 = cuerpo.global_position + candidatos_dir[i] * distancia
		var punto: Vector3 = NavigationServer3D.map_get_closest_point(mapa_nav, objetivo) if mapa_nav.is_valid() else objetivo
		punto.y = 0.0
		if BuscadorEntornoRTS.distancia_horizontal(cuerpo.global_position, punto) < 0.65: continue
		if _hay_edificio_encima(cuerpo.get_world_3d(), punto): continue
		var error: float = BuscadorEntornoRTS.distancia_horizontal(objetivo, punto) + (0.0 if i < 2 else 0.4)
		if error < mejor_error:
			mejor_error = error
			mejor_punto = punto
			encontrado = true
	return { "valido": encontrado, "punto": mejor_punto }

static func evaluar_aliados_frontales(cuerpo: CharacterBody3D, mov: ComponenteMovimiento3D, dir_avance: Vector3) -> Vector3:
	if cuerpo == null or dir_avance.length_squared() <= 0.001 or cuerpo.get_tree() == null:
		return Vector3.ZERO
	var mi_equipo: int = BuscadorEntornoRTS.obtener_equipo(cuerpo)
	var mas_cercano_ocupado: Vector3 = Vector3.ZERO
	var menor_dist_ocupado: float = INF
	for nodo: Node in cuerpo.get_tree().get_nodes_in_group(GRUPO_MOVILES):
		var aliado_mov: ComponenteMovimiento3D = nodo as ComponenteMovimiento3D
		if aliado_mov == null or aliado_mov == mov or not is_instance_valid(aliado_mov): continue
		var aliado: CharacterBody3D = aliado_mov.get_parent() as CharacterBody3D
		if aliado == null or aliado == cuerpo or not is_instance_valid(aliado): continue
		if BuscadorEntornoRTS.obtener_equipo(aliado) != mi_equipo: continue
		var hacia: Vector3 = Vector3(aliado.global_position.x - cuerpo.global_position.x, 0.0, aliado.global_position.z - cuerpo.global_position.z)
		var dist: float = hacia.length()
		if dist <= 0.001 or dist > RADIO_PROXIMIDAD_FRONTAL: continue
		var hacia_norm: Vector3 = hacia / dist
		if dir_avance.dot(hacia_norm) <= UMBRAL_DOT_FRONTAL: continue
		if not aliado_mov.tiene_accion_activa():
			var dest: Vector3 = mov.obtener_destino_actual()
			var en_paso: bool = BuscadorEntornoRTS.distancia_horizontal(cuerpo.global_position, dest) > 1.25
			var tapa_destino: bool = BuscadorEntornoRTS.distancia_horizontal(aliado.global_position, dest) < 0.85
			if en_paso or tapa_destino:
				aliado_mov.ceder_paso(dir_avance, cuerpo.global_position)
		elif dist < menor_dist_ocupado:
			var marcha_igual: bool = aliado_mov.esta_en_movimiento_activo() and dir_avance.dot(aliado_mov.obtener_direccion_deseada()) >= 0.6
			if not marcha_igual:
				menor_dist_ocupado = dist
				mas_cercano_ocupado = hacia_norm
	if menor_dist_ocupado < INF:
		var derecha: Vector3 = dir_avance.cross(Vector3.UP).normalized()
		var lateral: Vector3 = -derecha if mas_cercano_ocupado.dot(derecha) > 0.15 else derecha
		return (lateral * 0.75 + dir_avance * 0.55).normalized()
	return Vector3.ZERO

static func calcular_separacion_lateral(cuerpo: CharacterBody3D, mov: ComponenteMovimiento3D) -> Vector3:
	if cuerpo == null or cuerpo.get_tree() == null: return Vector3.ZERO
	var mi_equipo: int = BuscadorEntornoRTS.obtener_equipo(cuerpo)
	var empuje: Vector3 = Vector3.ZERO
	for nodo: Node in cuerpo.get_tree().get_nodes_in_group(GRUPO_MOVILES):
		var otro_mov: ComponenteMovimiento3D = nodo as ComponenteMovimiento3D
		if otro_mov == null or otro_mov == mov or not is_instance_valid(otro_mov) or not otro_mov.esta_en_movimiento_activo(): continue
		var otro: CharacterBody3D = otro_mov.get_parent() as CharacterBody3D
		if otro == null or otro == cuerpo or BuscadorEntornoRTS.obtener_equipo(otro) != mi_equipo: continue
		var delta: Vector3 = Vector3(cuerpo.global_position.x - otro.global_position.x, 0.0, cuerpo.global_position.z - otro.global_position.z)
		var dist: float = delta.length()
		if dist > 0.01 and dist < 1.15:
			empuje += (delta / dist) * (1.15 - dist)
	return empuje.normalized() if empuje.length_squared() > 0.001 else Vector3.ZERO


static func _signo_preferido(cuerpo: CharacterBody3D, lateral: Vector3, pos_bloqueador: Vector3) -> float:
	if pos_bloqueador.is_finite():
		var proy: float = Vector3(cuerpo.global_position.x - pos_bloqueador.x, 0.0, cuerpo.global_position.z - pos_bloqueador.z).dot(lateral)
		if absf(proy) > 0.12: return 1.0 if proy >= 0.0 else -1.0
	return 1.0 if (cuerpo.get_instance_id() % 2) == 0 else -1.0

static func _hay_edificio_encima(mundo: World3D, punto: Vector3) -> bool:
	if mundo == null: return false
	var esfera: SphereShape3D = SphereShape3D.new()
	esfera.radius = 0.42
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	q.shape = esfera
	q.transform = Transform3D(Basis.IDENTITY, Vector3(punto.x, 0.9, punto.z))
	q.collision_mask = 1
	q.collide_with_bodies = true
	q.collide_with_areas = false
	for hit: Dictionary in mundo.direct_space_state.intersect_shape(q, 8):
		var col: Node = hit.get("collider") as Node
		if col != null and not col.is_in_group("terreno"): return true
	return false

static func _buscar_recolector(entidad: Node3D) -> ComponenteRecolector:
	for hijo: Node in entidad.get_children():
		if hijo is ComponenteRecolector: return hijo as ComponenteRecolector
	return null
