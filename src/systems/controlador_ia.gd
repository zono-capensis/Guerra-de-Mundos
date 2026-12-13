class_name ControladorIA
extends Node

## IA rival por prioridades (Economía -> Construcción/Defensa -> Ejército/Caballería/Asedio -> Ataque).

@export var equipo_id: int = 1
@export var edad_ia: int = 0
@export var intervalo_evaluacion: float = 2.0
@export var maximo_aldeanos: int = 5
@export var tamano_oleada_ataque: int = 4
@export var escena_obra: PackedScene
@export var contenedor_edificios: Node3D

var _activo: bool = true
var _acumulador: float = 0.0
var _turno_recurso: int = 0
var _alternar_arquero: bool = false
var _datos_casa: DatosEdificio = null
var _datos_cuartel: DatosEdificio = null
var _datos_establo: DatosEdificio = null
var _datos_taller: DatosEdificio = null
var _datos_granero: DatosEdificio = null
var _datos_granja: DatosEdificio = null
var _datos_torre: DatosEdificio = null
var _datos_aldeano: DatosUnidad = null
var _datos_hoplita: DatosUnidad = null
var _datos_arquero: DatosUnidad = null
var _datos_caballeria: DatosUnidad = null
var _datos_catapulta: DatosUnidad = null

func _ready() -> void:
	_datos_casa = load("res://data/buildings/casa.tres") as DatosEdificio
	_datos_cuartel = load("res://data/buildings/cuartel.tres") as DatosEdificio
	_datos_establo = load("res://data/buildings/establo.tres") as DatosEdificio
	_datos_taller = load("res://data/buildings/taller_asedio.tres") as DatosEdificio
	_datos_granero = load("res://data/buildings/granero.tres") as DatosEdificio
	_datos_granja = load("res://data/buildings/granja.tres") as DatosEdificio
	_datos_torre = load("res://data/buildings/torre_vigilancia.tres") as DatosEdificio
	_datos_aldeano = load("res://data/units/aldeano.tres") as DatosUnidad
	_datos_hoplita = load("res://data/units/hoplita.tres") as DatosUnidad
	_datos_arquero = load("res://data/units/arquero.tres") as DatosUnidad
	_datos_caballeria = load("res://data/units/caballeria.tres") as DatosUnidad
	_datos_catapulta = load("res://data/units/catapulta.tres") as DatosUnidad

func _process(delta: float) -> void:
	if not _activo: return
	_acumulador += delta
	if _acumulador < maxf(intervalo_evaluacion, 0.1): return
	_acumulador = 0.0
	evaluar_ciclo()

func evaluar_ciclo() -> void:
	var centro: CentroUrbano = AsistenteEspacialIA.buscar_centro_urbano_equipo(get_tree(), equipo_id)
	if centro == null: _activo = false; return
	if EdadManager != null and EdadManager.edad_actual > edad_ia: edad_ia = EdadManager.edad_actual
	_ejecutar_prioridad_economia(centro)
	_ejecutar_prioridad_construccion(centro)
	_ejecutar_prioridad_ejercito()
	_ejecutar_prioridad_ataque(centro)

func _ejecutar_prioridad_economia(centro: CentroUrbano) -> void:
	for aldeano: Aldeano in AsistenteEspacialIA.obtener_aldeanos_ociosos(get_tree(), equipo_id):
		var recurso: Node3D = AsistenteEspacialIA.buscar_recurso_prioritario(get_tree(), centro.global_position, equipo_id, _turno_recurso, aldeano)
		_turno_recurso += 1
		if recurso != null and CommandBus != null:
			var grupo: Array[Node3D] = [aldeano]
			CommandBus.emitir_orden_recolectar(grupo, recurso, equipo_id)
	var entrenador: ComponenteEntrenamiento = centro.obtener_componente_entrenamiento()
	if entrenador == null or _datos_aldeano == null or ResourceManager == null or CommandBus == null: return
	var total_a: int = AsistenteEspacialIA.obtener_aldeanos_equipo(get_tree(), equipo_id).size() + entrenador.cola.size()
	if total_a < maximo_aldeanos and ResourceManager.hay_espacio_poblacion(_datos_aldeano.costo_poblacion, equipo_id):
		if ResourceManager.tiene_recursos(_datos_aldeano.obtener_diccionario_costos(), equipo_id):
			CommandBus.emitir_orden_entrenar(centro, _datos_aldeano, equipo_id)

func _ejecutar_prioridad_construccion(centro: CentroUrbano) -> void:
	if ResourceManager == null or CommandBus == null: return
	_reasignar_obras_sin_constructores()
	var pob_act: int = ResourceManager.obtener_poblacion_actual(equipo_id)
	var pob_max: int = ResourceManager.obtener_poblacion_maxima(equipo_id)
	if pob_act >= pob_max - 1 and pob_max < ResourceManager.tope_poblacion_global:
		if _datos_casa != null and not AsistenteEspacialIA.hay_obra_de_tipo(get_tree(), equipo_id, _datos_casa.id_edificio):
			if _intentar_iniciar_obra(centro, _datos_casa): return
	if AsistenteEspacialIA.buscar_cuartel_equipo(get_tree(), equipo_id) == null:
		if _datos_cuartel != null and not AsistenteEspacialIA.hay_obra_de_tipo(get_tree(), equipo_id, _datos_cuartel.id_edificio):
			if _intentar_iniciar_obra(centro, _datos_cuartel): return
	if edad_ia >= 1 and _datos_establo != null and AsistenteEspacialIA.buscar_edificio_entrenador_por_unidad(get_tree(), equipo_id, "caballeria") == null:
		if not AsistenteEspacialIA.hay_obra_de_tipo(get_tree(), equipo_id, _datos_establo.id_edificio):
			if _intentar_iniciar_obra(centro, _datos_establo): return
	if edad_ia >= 2 and _datos_taller != null and AsistenteEspacialIA.buscar_edificio_entrenador_por_unidad(get_tree(), equipo_id, "catapulta") == null:
		if not AsistenteEspacialIA.hay_obra_de_tipo(get_tree(), equipo_id, _datos_taller.id_edificio):
			if _intentar_iniciar_obra(centro, _datos_taller): return
	if edad_ia >= 1 and _datos_torre != null and AsistenteEspacialIA.contar_torres_equipo(get_tree(), equipo_id) < 2:
		if not AsistenteEspacialIA.hay_obra_de_tipo(get_tree(), equipo_id, _datos_torre.id_edificio):
			var centro_j: CentroUrbano = AsistenteEspacialIA.buscar_centro_urbano_equipo(get_tree(), 0)
			if _intentar_iniciar_obra(centro, _datos_torre, centro_j.global_position if centro_j != null else Vector3.ZERO): return
	if not AsistenteEspacialIA.hay_arbusto_cercano(get_tree(), centro.global_position):
		if _datos_granero != null and not AsistenteEspacialIA.tiene_granero_equipo(get_tree(), equipo_id) and not AsistenteEspacialIA.hay_obra_de_tipo(get_tree(), equipo_id, _datos_granero.id_edificio):
			if _intentar_iniciar_obra(centro, _datos_granero): return
		if _datos_granja != null and AsistenteEspacialIA.contar_granjas_equipo(get_tree(), equipo_id) < 3 and not AsistenteEspacialIA.hay_obra_de_tipo(get_tree(), equipo_id, _datos_granja.id_edificio):
			_intentar_iniciar_obra(centro, _datos_granja)

func _ejecutar_prioridad_ejercito() -> void:
	if ResourceManager == null or CommandBus == null: return
	var taller: Node3D = AsistenteEspacialIA.buscar_edificio_entrenador_por_unidad(get_tree(), equipo_id, "catapulta")
	if taller != null: _intentar_entrenar_en(taller, [_datos_catapulta])
	var establo: Node3D = AsistenteEspacialIA.buscar_edificio_entrenador_por_unidad(get_tree(), equipo_id, "caballeria")
	if establo != null: _intentar_entrenar_en(establo, [_datos_caballeria])
	var cuartel: Cuartel = AsistenteEspacialIA.buscar_cuartel_equipo(get_tree(), equipo_id)
	if cuartel != null:
		var primero: DatosUnidad = _datos_arquero if _alternar_arquero else _datos_hoplita
		var segundo: DatosUnidad = _datos_hoplita if _alternar_arquero else _datos_arquero
		if _intentar_entrenar_en(cuartel, [primero, segundo]): _alternar_arquero = not _alternar_arquero

func _intentar_entrenar_en(edificio: Node3D, opciones: Array[DatosUnidad]) -> bool:
	var ent: ComponenteEntrenamiento = BuscadorEntornoRTS.buscar_componente_entrenamiento(edificio)
	if ent == null or ent.cola.size() >= 2: return false
	for datos: DatosUnidad in opciones:
		if datos != null and ResourceManager.hay_espacio_poblacion(datos.costo_poblacion, equipo_id):
			if ResourceManager.tiene_recursos(datos.obtener_diccionario_costos(), equipo_id):
				CommandBus.emitir_orden_entrenar(edificio, datos, equipo_id)
				return true
	return false

func _ejecutar_prioridad_ataque(centro: CentroUrbano) -> void:
	if CommandBus == null: return
	var tropas: Array[Node3D] = AsistenteEspacialIA.obtener_tropas_ociosas(get_tree(), equipo_id)
	if tropas.size() < tamano_oleada_ataque: return
	var objetivo: Node3D = AsistenteEspacialIA.buscar_objetivo_jugador(get_tree(), centro.global_position, equipo_id)
	if objetivo != null: CommandBus.emitir_orden_atacar(tropas, objetivo, equipo_id)

func _intentar_iniciar_obra(centro: CentroUrbano, datos: DatosEdificio, sesgo_hacia: Vector3 = Vector3.INF) -> bool:
	var costos: Dictionary = CivilizacionManager.obtener_costo_edificio_ajustado(datos, equipo_id) if CivilizacionManager != null else datos.obtener_diccionario_costos()
	if escena_obra == null or not ResourceManager.tiene_recursos(costos, equipo_id): return false
	var constructores: Array[Node3D] = _seleccionar_constructores(2)
	if constructores.is_empty(): return false
	var ub: Dictionary = AsistenteEspacialIA.buscar_posicion_construccion_libre(centro.get_world_3d(), centro.global_position, datos.tamano_huella, sesgo_hacia)
	if not bool(ub.get("valido", false)) or not ResourceManager.gastar_recursos(costos, equipo_id): return false
	var obra: EdificioEnConstruccion = escena_obra.instantiate() as EdificioEnConstruccion
	var padre: Node = contenedor_edificios if contenedor_edificios != null else centro.get_parent()
	if obra == null or padre == null: return false
	obra.equipo_id = equipo_id; padre.add_child(obra)
	obra.global_position = ub["posicion"] as Vector3
	obra.configurar(datos, equipo_id)
	if not datos.es_granja_cultivable: InicializadorNavegacion.solicitar_rehorneado_activo(get_tree())
	CommandBus.emitir_orden_construir(constructores, obra, equipo_id)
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
		if not elegidos.has(a):
			var c: ComponenteConstructor = a.obtener_componente_constructor()
			if c == null or c.obtener_estado() == ComponenteConstructor.Estado.INACTIVO:
				elegidos.append(a)
				if elegidos.size() >= cantidad: return elegidos
	return elegidos
