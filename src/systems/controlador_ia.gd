class_name ControladorIA
extends Node

## IA rival adaptativa (Fácil/Normal/Difícil) por prioridades: Economía -> Obra/Defensa -> Contra-Ejército -> Ataque.

@export var equipo_id: int = 1
@export var edad_ia: int = 0
@export var intervalo_evaluacion: float = 2.5
@export var maximo_aldeanos: int = 12
@export var tamano_oleada_ataque: int = 6
@export var escena_obra: PackedScene
@export var contenedor_edificios: Node3D

var _activo: bool = true
var _acumulador: float = 0.0
var _tiempo_partida: float = 0.0
var _turno_recurso: int = 0
var _alternar_arquero: bool = false
var _perfil: Dictionary = {}
var _d_casa: DatosEdificio = null; var _d_cuartel: DatosEdificio = null; var _d_establo: DatosEdificio = null
var _d_taller: DatosEdificio = null; var _d_granero: DatosEdificio = null; var _d_almacen: DatosEdificio = null
var _d_granja: DatosEdificio = null; var _d_torre: DatosEdificio = null; var _d_templo: DatosEdificio = null
var _d_aldeano: DatosUnidad = null; var _d_hoplita: DatosUnidad = null; var _d_arquero: DatosUnidad = null
var _d_caballeria: DatosUnidad = null; var _d_catapulta: DatosUnidad = null; var _d_mitica: DatosUnidad = null

func _ready() -> void:
	_cargar_fichas()
	var dif: int = GameState.obtener_dificultad_jugador(equipo_id) if GameState != null else 1
	aplicar_dificultad(dif)

func aplicar_dificultad(dificultad: int) -> void:
	_perfil = TacticaIA.obtener_perfil(dificultad)
	intervalo_evaluacion = float(_perfil["intervalo"])
	maximo_aldeanos = int(_perfil["max_aldeanos"])
	tamano_oleada_ataque = int(_perfil["oleada"])

func _cargar_fichas() -> void:
	_d_casa = load("res://data/buildings/casa.tres") as DatosEdificio
	_d_cuartel = load("res://data/buildings/cuartel.tres") as DatosEdificio
	_d_establo = load("res://data/buildings/establo.tres") as DatosEdificio
	_d_taller = load("res://data/buildings/taller_asedio.tres") as DatosEdificio
	_d_granero = load("res://data/buildings/granero.tres") as DatosEdificio
	_d_almacen = load("res://data/buildings/almacen.tres") as DatosEdificio
	_d_granja = load("res://data/buildings/granja.tres") as DatosEdificio
	_d_torre = load("res://data/buildings/torre_vigilancia.tres") as DatosEdificio
	_d_templo = load("res://data/buildings/templo_griego.tres") as DatosEdificio
	_d_aldeano = load("res://data/units/aldeano.tres") as DatosUnidad
	_d_hoplita = load("res://data/units/hoplita.tres") as DatosUnidad
	_d_arquero = load("res://data/units/arquero.tres") as DatosUnidad
	_d_caballeria = load("res://data/units/caballeria.tres") as DatosUnidad
	_d_catapulta = load("res://data/units/catapulta.tres") as DatosUnidad
	_d_mitica = TacticaIA.obtener_unidad_mitica_equipo(equipo_id)

func _process(delta: float) -> void:
	if not _activo or (RedLAN != null and RedLAN.esta_en_red() and not RedLAN.es_servidor()): return
	_tiempo_partida += delta
	_acumulador += delta
	if _acumulador < maxf(intervalo_evaluacion, 0.1): return
	_acumulador = 0.0
	evaluar_ciclo()

func evaluar_ciclo() -> void:
	var centro: CentroUrbano = AsistenteEspacialIA.buscar_centro_urbano_equipo(get_tree(), equipo_id)
	if centro == null: _activo = false; return
	if edad_ia < 1 and _tiempo_partida >= float(_perfil.get("t_clasica", 140.0)): edad_ia = 1
	if edad_ia < 2 and _tiempo_partida >= float(_perfil.get("t_heroica", 280.0)): edad_ia = 2
	if EdadManager != null and EdadManager.edad_actual > edad_ia and bool(_perfil.get("usa_asedio", true)):
		edad_ia = EdadManager.edad_actual
	_ejecutar_economia(centro)
	_ejecutar_construccion(centro)
	_ejecutar_ejercito()
	_ejecutar_ataque(centro)

func _ejecutar_economia(centro: CentroUrbano) -> void:
	for aldeano: Aldeano in AsistenteEspacialIA.obtener_aldeanos_ociosos(get_tree(), equipo_id):
		var rec: Node3D = AsistenteEspacialIA.buscar_recurso_prioritario(get_tree(), centro.global_position, equipo_id, _turno_recurso, aldeano)
		_turno_recurso += 1
		if rec != null and CommandBus != null:
			var grp: Array[Node3D] = [aldeano]; CommandBus.emitir_orden_recolectar(grp, rec, equipo_id)
	var ent: ComponenteEntrenamiento = centro.obtener_componente_entrenamiento()
	if ent == null or _d_aldeano == null or ResourceManager == null or CommandBus == null: return
	var tot: int = AsistenteEspacialIA.obtener_aldeanos_equipo(get_tree(), equipo_id).size() + ent.cola.size()
	if tot < maximo_aldeanos and ResourceManager.hay_espacio_poblacion(_d_aldeano.costo_poblacion, equipo_id) and ResourceManager.tiene_recursos(_d_aldeano.obtener_diccionario_costos(), equipo_id):
		CommandBus.emitir_orden_entrenar(centro, _d_aldeano, equipo_id)

func _ejecutar_construccion(centro: CentroUrbano) -> void:
	if ResourceManager == null or CommandBus == null: return
	_reasignar_obras_sin_constructores()
	if ResourceManager.obtener_poblacion_actual(equipo_id) >= ResourceManager.obtener_poblacion_maxima(equipo_id) - 1 and ResourceManager.obtener_poblacion_maxima(equipo_id) < ResourceManager.obtener_tope_poblacion(equipo_id):
		if _obra_unica(centro, _d_casa): return
	if AsistenteEspacialIA.buscar_cuartel_equipo(get_tree(), equipo_id) == null and _obra_unica(centro, _d_cuartel): return
	if bool(_perfil.get("economia_avanzada", true)):
		if not AsistenteEspacialIA.tiene_granero_equipo(get_tree(), equipo_id) and _obra_unica(centro, _d_granero): return
		if not TacticaIA.tiene_almacen_equipo(get_tree(), equipo_id) and _obra_unica(centro, _d_almacen): return
		if AsistenteEspacialIA.contar_granjas_equipo(get_tree(), equipo_id) < 3 and _obra_unica(centro, _d_granja): return
	if edad_ia >= 1 and AsistenteEspacialIA.buscar_edificio_entrenador_por_unidad(get_tree(), equipo_id, "caballeria") == null and _obra_unica(centro, _d_establo): return
	if edad_ia >= 1 and bool(_perfil.get("usa_miticas", false)) and TacticaIA.buscar_templo_equipo(get_tree(), equipo_id) == null and _obra_unica(centro, _d_templo): return
	if edad_ia >= 2 and bool(_perfil.get("usa_asedio", true)) and AsistenteEspacialIA.buscar_edificio_entrenador_por_unidad(get_tree(), equipo_id, "catapulta") == null and _obra_unica(centro, _d_taller): return
	var max_t: int = int(_perfil.get("max_torres", 1))
	if edad_ia >= 1 and AsistenteEspacialIA.contar_torres_equipo(get_tree(), equipo_id) < max_t and not AsistenteEspacialIA.hay_obra_de_tipo(get_tree(), equipo_id, _d_torre.id_edificio):
		var cj: CentroUrbano = AsistenteEspacialIA.buscar_centro_urbano_equipo(get_tree(), 0)
		_intentar_iniciar_obra(centro, _d_torre, cj.global_position if cj != null else Vector3.ZERO)

func _ejecutar_ejercito() -> void:
	if ResourceManager == null or CommandBus == null: return
	if bool(_perfil.get("usa_asedio", true)):
		var taller: Node3D = AsistenteEspacialIA.buscar_edificio_entrenador_por_unidad(get_tree(), equipo_id, "catapulta")
		if taller != null: _intentar_entrenar_en(taller, [_d_catapulta])
	if bool(_perfil.get("usa_miticas", false)) and _d_mitica != null:
		var templo: TemploGriego = TacticaIA.buscar_templo_equipo(get_tree(), equipo_id)
		if templo != null:
			var ent_t: ComponenteEntrenamiento = BuscadorEntornoRTS.buscar_componente_entrenamiento(templo)
			if ent_t != null and not ent_t.unidades_entrenables.has(_d_mitica): ent_t.unidades_entrenables.append(_d_mitica)
			_intentar_entrenar_en(templo, [_d_mitica])
	var establo: Node3D = AsistenteEspacialIA.buscar_edificio_entrenador_por_unidad(get_tree(), equipo_id, "caballeria")
	var cuartel: Cuartel = AsistenteEspacialIA.buscar_cuartel_equipo(get_tree(), equipo_id)
	var contra: DatosUnidad = TacticaIA.elegir_contra_unidad(get_tree(), _d_hoplita, _d_arquero, _d_caballeria) if bool(_perfil.get("usa_contra", false)) else null
	if establo != null and (contra == null or contra == _d_caballeria): _intentar_entrenar_en(establo, [_d_caballeria])
	if cuartel != null:
		var p1: DatosUnidad = contra if (contra == _d_hoplita or contra == _d_arquero) else (_d_arquero if _alternar_arquero else _d_hoplita)
		var p2: DatosUnidad = _d_hoplita if p1 == _d_arquero else _d_arquero
		if _intentar_entrenar_en(cuartel, [p1, p2]): _alternar_arquero = not _alternar_arquero

func _intentar_entrenar_en(edificio: Node3D, opciones: Array[DatosUnidad]) -> bool:
	var ent: ComponenteEntrenamiento = BuscadorEntornoRTS.buscar_componente_entrenamiento(edificio)
	if ent == null or ent.cola.size() >= 2: return false
	for d: DatosUnidad in opciones:
		if d != null and ResourceManager.hay_espacio_poblacion(d.costo_poblacion, equipo_id) and ResourceManager.tiene_recursos(d.obtener_diccionario_costos(), equipo_id):
			CommandBus.emitir_orden_entrenar(edificio, d, equipo_id); return true
	return false

func _ejecutar_ataque(centro: CentroUrbano) -> void:
	if CommandBus == null: return
	var tropas: Array[Node3D] = AsistenteEspacialIA.obtener_tropas_ociosas(get_tree(), equipo_id)
	if tropas.size() < tamano_oleada_ataque: return
	var obj: Node3D = AsistenteEspacialIA.buscar_objetivo_jugador(get_tree(), centro.global_position, equipo_id)
	if obj != null: CommandBus.emitir_orden_atacar(tropas, obj, equipo_id)

func _obra_unica(centro: CentroUrbano, datos: DatosEdificio) -> bool:
	return datos != null and not AsistenteEspacialIA.hay_obra_de_tipo(get_tree(), equipo_id, datos.id_edificio) and _intentar_iniciar_obra(centro, datos)

func _intentar_iniciar_obra(centro: CentroUrbano, datos: DatosEdificio, sesgo: Vector3 = Vector3.INF) -> bool:
	var costos: Dictionary = CivilizacionManager.obtener_costo_edificio_ajustado(datos, equipo_id) if CivilizacionManager != null else datos.obtener_diccionario_costos()
	if escena_obra == null or not ResourceManager.tiene_recursos(costos, equipo_id): return false
	var cons: Array[Node3D] = _seleccionar_constructores(2)
	if cons.is_empty(): return false
	var ub: Dictionary = AsistenteEspacialIA.buscar_posicion_construccion_libre(centro.get_world_3d(), centro.global_position, datos.tamano_huella, sesgo)
	if not bool(ub.get("valido", false)) or not ResourceManager.gastar_recursos(costos, equipo_id): return false
	var obra: EdificioEnConstruccion = escena_obra.instantiate() as EdificioEnConstruccion
	var padre: Node = contenedor_edificios if contenedor_edificios != null else centro.get_parent()
	if obra == null or padre == null: return false
	obra.equipo_id = equipo_id; padre.add_child(obra); obra.global_position = ub["posicion"] as Vector3; obra.configurar(datos, equipo_id)
	if not datos.es_granja_cultivable: InicializadorNavegacion.solicitar_rehorneado_activo(get_tree())
	CommandBus.emitir_orden_construir(cons, obra, equipo_id)
	return true

func _reasignar_obras_sin_constructores() -> void:
	var obras: Array[EdificioEnConstruccion] = AsistenteEspacialIA.buscar_obras_equipo(get_tree(), equipo_id)
	if obras.is_empty(): return
	for a: Aldeano in AsistenteEspacialIA.obtener_aldeanos_equipo(get_tree(), equipo_id):
		var c: ComponenteConstructor = a.obtener_componente_constructor()
		if c != null and c.obtener_estado() != ComponenteConstructor.Estado.INACTIVO: return
	var cons: Array[Node3D] = _seleccionar_constructores(2)
	if not cons.is_empty(): CommandBus.emitir_orden_construir(cons, obras[0], equipo_id)

func _seleccionar_constructores(cantidad: int) -> Array[Node3D]:
	var elegidos: Array[Node3D] = []
	for a: Aldeano in AsistenteEspacialIA.obtener_aldeanos_ociosos(get_tree(), equipo_id):
		elegidos.append(a)
		if elegidos.size() >= cantidad: return elegidos
	for a: Aldeano in AsistenteEspacialIA.obtener_aldeanos_equipo(get_tree(), equipo_id):
		var c: ComponenteConstructor = a.obtener_componente_constructor()
		if not elegidos.has(a) and (c == null or c.obtener_estado() == ComponenteConstructor.Estado.INACTIVO):
			elegidos.append(a)
			if elegidos.size() >= cantidad: return elegidos
	return elegidos
