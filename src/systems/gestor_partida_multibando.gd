class_name GestorPartidaMultibando
extends RefCounted

## Despliega de 2 a 5 jugadores activos en las 5 bases equilibradas del mapa de 260x260 m.

const POS_BASES: Array[Vector3] = [
	Vector3(-92.0, 0.0, 92.0),   # Ranura 0 (Sur-Oeste)
	Vector3(92.0, 0.0, 92.0),    # Ranura 1 (Sur-Este)
	Vector3(92.0, 0.0, -92.0),   # Ranura 2 (Nor-Este)
	Vector3(-92.0, 0.0, -92.0),  # Ranura 3 (Nor-Oeste)
	Vector3(0.0, 0.0, -104.0),   # Ranura 4 (Norte Central)
]
const OFFSETS_ALDEANOS: Array[Vector3] = [
	Vector3(0.0, 0.0, -6.5),
	Vector3(0.0, 0.0, -6.5),
	Vector3(0.0, 0.0, 6.5),
	Vector3(0.0, 0.0, 6.5),
	Vector3(0.0, 0.0, 6.8),
]

const RUTA_CENTRO: String = "res://src/entities/centro_urbano.tscn"
const RUTA_ALDEANO: String = "res://src/entities/aldeano.tscn"


static func configurar_bases_mapa(raiz: Node) -> void:
	if raiz == null:
		return
	var edificios: Node3D = raiz.find_child("Edificios", true, false) as Node3D
	var cont_aliados: Node3D = raiz.find_child("Unidades", false, false) as Node3D
	var cont_enemigos: Node3D = raiz.find_child("Enemigos", false, false) as Node3D
	if edificios == null:
		return
	var activos: Array[int] = GameState.obtener_jugadores_activos() if GameState != null else ([0, 1] as Array[int])
	if not activos.has(0):
		activos.push_front(0)
	_sincronizar_civilizaciones_ranuras(activos)

	# 1. Posicionar Jugador 0 (Humano) en POS_BASES[0]
	var tc0: CentroUrbano = edificios.get_node_or_null("CentroUrbano") as CentroUrbano
	if tc0 != null:
		tc0.global_position = POS_BASES[0]
		tc0.equipo_id = 0
		BuscadorEntornoRTS.aplicar_tinte_equipo(tc0, 0)
	_reubicar_aldeanos_contenedor(cont_aliados, POS_BASES[0], 0, OFFSETS_ALDEANOS[0])
	var cam: CamaraRTS = raiz.find_child("CamaraRTS", false, false) as CamaraRTS
	if cam != null:
		cam.enfocar_posicion(POS_BASES[0] + Vector3(0.0, 0.0, 2.0))

	# 2. Recoger jugadores IA activos (todos los activos != 0)
	var ias: Array[int] = []
	for id_j: int in activos:
		if id_j != 0:
			ias.append(id_j)

	var tc_en: CentroUrbano = edificios.get_node_or_null("CentroUrbanoEnemigo") as CentroUrbano
	var ia_base: ControladorIA = raiz.find_child("ControladorIA", false, false) as ControladorIA
	if ias.is_empty():
		if tc_en != null: tc_en.queue_free()
		if ia_base != null: ia_base.queue_free()
		return

	# Reutilizar base enemiga de escena para el primer IA (en 1v1 va a esquina opuesta (92,0,-92))
	var primer_ia: int = ias[0]
	var pos_primero: Vector3 = POS_BASES[2] if (ias.size() == 1 and primer_ia == 1) else POS_BASES[primer_ia]
	var off_primero: Vector3 = OFFSETS_ALDEANOS[2] if (ias.size() == 1 and primer_ia == 1) else OFFSETS_ALDEANOS[primer_ia]
	if tc_en != null:
		tc_en.global_position = pos_primero
		_reasignar_tc_equipo(tc_en, primer_ia)
	_reubicar_aldeanos_contenedor(cont_enemigos, pos_primero, primer_ia, off_primero)
	if ia_base != null:
		ia_base.equipo_id = primer_ia
		if GameState != null:
			ia_base.aplicar_dificultad(GameState.obtener_dificultad_jugador(primer_ia))

	# 3. Instanciar el resto de jugadores IA activos (hasta 5 totales)
	for idx: int in range(1, ias.size()):
		var eq_id: int = ias[idx]
		var cont_u: Node3D = cont_aliados if (GameState != null and GameState.son_aliados(0, eq_id) and cont_aliados != null) else (cont_enemigos if cont_enemigos != null else edificios)
		_crear_faccion_ia(raiz, edificios, cont_u, eq_id, POS_BASES[eq_id], OFFSETS_ALDEANOS[eq_id])
	InicializadorNavegacion.solicitar_rehorneado_activo(raiz.get_tree())


static func _reasignar_tc_equipo(tc: CentroUrbano, nuevo_eq: int) -> void:
	var prev: int = tc.equipo_id
	tc.equipo_id = nuevo_eq
	BuscadorEntornoRTS.aplicar_tinte_equipo(tc, nuevo_eq)
	if prev != nuevo_eq and ResourceManager != null:
		ResourceManager.registrar_centro_urbano(prev, -1)
		ResourceManager.remover_capacidad_poblacion(10, prev)
		ResourceManager.registrar_centro_urbano(nuevo_eq, 1)
		ResourceManager.agregar_capacidad_poblacion(10, nuevo_eq)


static func _reubicar_aldeanos_contenedor(cont: Node3D, base: Vector3, nuevo_eq: int, offset_frente: Vector3) -> void:
	if cont == null: return
	var idx: int = 0
	for h: Node in cont.get_children():
		if h is Aldeano:
			var a: Aldeano = h as Aldeano
			var eq_prev: int = a.equipo_id
			a.equipo_id = nuevo_eq
			a.global_position = base + offset_frente + Vector3((float(idx) - 1.0) * 2.8, 0.0, 0.0)
			if eq_prev != nuevo_eq and ResourceManager != null:
				ResourceManager.liberar_poblacion(1, eq_prev)
				ResourceManager.agregar_poblacion(1, nuevo_eq)
			BuscadorEntornoRTS.aplicar_tinte_equipo(a, nuevo_eq)
			idx += 1


static func _crear_faccion_ia(raiz: Node, edificios: Node3D, cont_u: Node3D, eq_id: int, base: Vector3, offset_frente: Vector3) -> void:
	var ps_tc: PackedScene = load(RUTA_CENTRO) as PackedScene
	var ps_ald: PackedScene = load(RUTA_ALDEANO) as PackedScene
	if ps_tc == null or ps_ald == null: return
	var tc: CentroUrbano = ps_tc.instantiate() as CentroUrbano
	tc.name = "CentroUrbanoJ%d" % eq_id
	tc.equipo_id = eq_id
	edificios.add_child(tc)
	tc.global_position = base
	for i: int in range(3):
		var ald: Aldeano = ps_ald.instantiate() as Aldeano
		ald.name = "AldeanoJ%d_%d" % [eq_id, i + 1]
		ald.equipo_id = eq_id
		cont_u.add_child(ald)
		ald.global_position = base + offset_frente + Vector3((float(i) - 1.0) * 2.8, 0.0, 0.0)
	var ia: ControladorIA = ControladorIA.new()
	ia.name = "ControladorIA_J%d" % eq_id
	ia.equipo_id = eq_id
	ia.contenedor_edificios = edificios
	raiz.add_child(ia)


static func _sincronizar_civilizaciones_ranuras(activos: Array[int]) -> void:
	if CivilizacionManager == null or GameState == null: return
	var todas: Array[DatosCivilizacion] = CivilizacionManager.obtener_todas_civilizaciones()
	if todas.is_empty(): return
	for eq: int in activos:
		var r: Dictionary = GameState.obtener_ranura(eq)
		var c_idx: int = clampi(int(r.get("civ", eq % todas.size())), 0, todas.size() - 1)
		CivilizacionManager.establecer_civilizacion(eq, todas[c_idx])
