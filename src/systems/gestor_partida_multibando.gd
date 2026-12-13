class_name GestorPartidaMultibando
extends RefCounted

## Configura las bases iniciales (260x260 m) y despliega 2 jugadores (1v1) o 4 jugadores (2v2).

const POS_BASE_0: Vector3 = Vector3(-92.0, 0.0, 92.0)
const POS_BASE_1_ALIADO: Vector3 = Vector3(92.0, 0.0, 92.0)
const POS_BASE_2_ENEMIGO: Vector3 = Vector3(92.0, 0.0, -92.0)
const POS_BASE_3_ENEMIGO: Vector3 = Vector3(-92.0, 0.0, -92.0)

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
	var es_2v2: bool = GameState != null and GameState.es_modo_2v2()
	var id_en1: int = 2 if es_2v2 else 1

	# 1. Posicionar Jugador 0 en esquina Sur-Oeste (-92, 0, 92)
	var tc0: CentroUrbano = edificios.get_node_or_null("CentroUrbano") as CentroUrbano
	if tc0 != null:
		tc0.global_position = POS_BASE_0
		tc0.equipo_id = 0
		BuscadorEntornoRTS.aplicar_tinte_equipo(tc0, 0)
	_reubicar_aldeanos_contenedor(cont_aliados, POS_BASE_0, 0, Vector3(0.0, 0.0, -6.5))
	var cam: CamaraRTS = raiz.find_child("CamaraRTS", false, false) as CamaraRTS
	if cam != null:
		cam.enfocar_posicion(POS_BASE_0 + Vector3(0.0, 0.0, 2.0))

	# 2. Posicionar Enemigo 1 (equipo 1 en 1v1, equipo 2 en 2v2) en esquina Nor-Este (92, 0, -92)
	var tc_en: CentroUrbano = edificios.get_node_or_null("CentroUrbanoEnemigo") as CentroUrbano
	if tc_en != null:
		tc_en.global_position = POS_BASE_2_ENEMIGO
		tc_en.equipo_id = id_en1
		BuscadorEntornoRTS.aplicar_tinte_equipo(tc_en, id_en1)
		if id_en1 != 1 and ResourceManager != null:
			ResourceManager.registrar_centro_urbano(1, -1)
			ResourceManager.remover_capacidad_poblacion(10, 1)
			ResourceManager.registrar_centro_urbano(id_en1, 1)
			ResourceManager.agregar_capacidad_poblacion(10, id_en1)
	_reubicar_aldeanos_contenedor(cont_enemigos, POS_BASE_2_ENEMIGO, id_en1, Vector3(0.0, 0.0, 6.5))
	var ia_base: ControladorIA = raiz.find_child("ControladorIA", false, false) as ControladorIA
	if ia_base != null:
		ia_base.equipo_id = id_en1

	if not es_2v2:
		return

	# 3. En 2v2: desplegar Jugador 1 (IA Aliada, Cian) y Jugador 3 (IA Enemiga 2, Naranja)
	_asignar_civilizaciones_2v2()
	_crear_faccion_ia(raiz, edificios, cont_aliados if cont_aliados != null else edificios, 1, POS_BASE_1_ALIADO, Vector3(0.0, 0.0, -6.5))
	_crear_faccion_ia(raiz, edificios, cont_enemigos if cont_enemigos != null else edificios, 3, POS_BASE_3_ENEMIGO, Vector3(0.0, 0.0, 6.5))
	InicializadorNavegacion.solicitar_rehorneado_activo(raiz.get_tree())


static func _reubicar_aldeanos_contenedor(cont: Node3D, base: Vector3, nuevo_eq: int, offset_frente: Vector3) -> void:
	if cont == null:
		return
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
	if ps_tc == null or ps_ald == null:
		return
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


static func _asignar_civilizaciones_2v2() -> void:
	if CivilizacionManager == null:
		return
	var todas: Array[DatosCivilizacion] = CivilizacionManager.obtener_todas_civilizaciones()
	if todas.is_empty():
		return
	for eq: int in [1, 2, 3]:
		if CivilizacionManager.obtener_civilizacion(eq) == null or eq >= 2:
			CivilizacionManager.establecer_civilizacion(eq, todas[eq % todas.size()])
