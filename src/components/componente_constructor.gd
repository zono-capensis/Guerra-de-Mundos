class_name ComponenteConstructor
extends Node

## Permite a Aldeanos e infantería nórdica construir edificios y reparar edificios aliados dañados.

enum Estado { INACTIVO, YENDO_A_OBRA, CONSTRUYENDO, YENDO_A_REPARAR, REPARANDO }

@export var velocidad_construccion: float = 1.0
@export var velocidad_reparacion_hp: float = 25.0
@export var margen_rango: float = 1.2
@export var requiere_infanteria_constructora: bool = false
@export var componente_movimiento: ComponenteMovimiento3D

var _cuerpo: CharacterBody3D = null
var _estado: Estado = Estado.INACTIVO
var _obra: EdificioEnConstruccion = null
var _edificio_reparar: Node3D = null
var _salud_reparar: ComponenteSalud = null
var _costos_base_reparar: Dictionary = {}
var _costo_mad_acum: float = 0.0
var _costo_oro_acum: float = 0.0
var _indice_grupo: int = 0
var _acumulador_polvo: float = 0.0

func _ready() -> void:
	_cuerpo = get_parent() as CharacterBody3D
	if componente_movimiento == null and _cuerpo != null:
		componente_movimiento = _cuerpo.get_node_or_null("ComponenteMovimiento3D") as ComponenteMovimiento3D
	if CommandBus != null:
		CommandBus.orden_construir_emitida.connect(_al_recibir_orden_construir)
		CommandBus.orden_reparar_emitida.connect(_al_recibir_orden_reparar)
		for s: Signal in [CommandBus.orden_mover_emitida, CommandBus.orden_recolectar_emitida, CommandBus.orden_asignar_templo_emitida, CommandBus.orden_atacar_emitida]:
			s.connect(_al_cancelar_por_otra_orden)

func _exit_tree() -> void:
	if CommandBus == null: return
	if CommandBus.orden_construir_emitida.is_connected(_al_recibir_orden_construir): CommandBus.orden_construir_emitida.disconnect(_al_recibir_orden_construir)
	if CommandBus.orden_reparar_emitida.is_connected(_al_recibir_orden_reparar): CommandBus.orden_reparar_emitida.disconnect(_al_recibir_orden_reparar)
	for s: Signal in [CommandBus.orden_mover_emitida, CommandBus.orden_recolectar_emitida, CommandBus.orden_asignar_templo_emitida, CommandBus.orden_atacar_emitida]:
		if s.is_connected(_al_cancelar_por_otra_orden): s.disconnect(_al_cancelar_por_otra_orden)

func puede_construir_actualmente() -> bool:
	if not requiere_infanteria_constructora: return true
	var equipo: int = maxi(BuscadorEntornoRTS.obtener_equipo(_cuerpo), 0)
	return CivilizacionManager != null and CivilizacionManager.puede_construir_infanteria(equipo)

func obtener_estado() -> Estado: return _estado

func _physics_process(delta: float) -> void:
	if _cuerpo == null or componente_movimiento == null or _estado == Estado.INACTIVO: return
	match _estado:
		Estado.YENDO_A_OBRA:
			if not _es_obra_valida(): _detener(); return
			_procesar_yendo_a_obra()
		Estado.CONSTRUYENDO:
			if not _es_obra_valida(): _detener(); return
			_procesar_construyendo(delta)
		Estado.YENDO_A_REPARAR:
			if not _es_reparacion_valida(): _detener(); return
			_procesar_yendo_a_reparar()
		Estado.REPARANDO:
			if not _es_reparacion_valida(): _detener(); return
			_procesar_reparando(delta)

func _al_recibir_orden_construir(orden: OrdenConstruir) -> void:
	if orden == null or _cuerpo == null or not is_instance_valid(orden.edificio_obra) or not puede_construir_actualmente(): return
	var idx: int = orden.unidades.find(_cuerpo)
	var obra: EdificioEnConstruccion = orden.edificio_obra as EdificioEnConstruccion
	if idx == -1 or obra == null or obra.esta_completado(): return
	_detener()
	_indice_grupo = idx; _obra = obra; _estado = Estado.YENDO_A_OBRA
	_navegar_a(_obra.global_position, _obra.obtener_radio_construccion())

func _al_recibir_orden_reparar(orden: OrdenReparar) -> void:
	if orden == null or _cuerpo == null or not is_instance_valid(orden.edificio_objetivo) or not puede_construir_actualmente(): return
	var idx: int = orden.unidades.find(_cuerpo)
	if idx == -1: return
	var salud: ComponenteSalud = BuscadorEntornoRTS.buscar_componente_salud(orden.edificio_objetivo)
	if salud == null or not salud.esta_vivo() or salud.salud_actual >= salud.salud_maxima: return
	_detener()
	_indice_grupo = idx; _edificio_reparar = orden.edificio_objetivo; _salud_reparar = salud
	_costos_base_reparar = _obtener_costos_base_edificio(_edificio_reparar)
	_estado = Estado.YENDO_A_REPARAR
	_navegar_a(_edificio_reparar.global_position, 3.2)

func _al_cancelar_por_otra_orden(orden: Resource) -> void:
	var unidades: Array = orden.get("unidades") as Array if orden != null else []
	if _cuerpo != null and unidades.has(_cuerpo): _detener()

func _procesar_yendo_a_obra() -> void:
	var dist: float = BuscadorEntornoRTS.distancia_horizontal(_cuerpo.global_position, _obra.global_position)
	var rango: float = _obra.obtener_radio_construccion() + margen_rango
	if dist <= rango or (not componente_movimiento.esta_en_movimiento() and dist <= rango + 1.2):
		componente_movimiento.detener(); _estado = Estado.CONSTRUYENDO

func _procesar_construyendo(delta: float) -> void:
	BuscadorEntornoRTS.rotar_hacia_objetivo(_cuerpo, _obra.global_position, delta)
	_emitir_polvo(delta, _obra.global_position)
	var eq: int = maxi(BuscadorEntornoRTS.obtener_equipo(_cuerpo), 0)
	var mult: float = CivilizacionManager.obtener_multiplicador_construccion(eq) if CivilizacionManager != null else 1.0
	var f_qa: float = 15.0 if (eq == 0 and GameState != null and GameState.modo_prueba) else 1.0
	if _obra.avanzar_construccion(velocidad_construccion * mult * f_qa * delta):
		var granja_n: Granja = _obra.ultimo_edificio_creado as Granja
		var es_granja: bool = _obra.datos_edificio != null and _obra.datos_edificio.es_granja_cultivable
		_detener()
		if es_granja and granja_n != null and granja_n.esta_libre_para(_cuerpo) and CommandBus != null:
			var grp: Array[Node3D] = [_cuerpo]; CommandBus.emitir_orden_recolectar(grp, granja_n, eq)

func _procesar_yendo_a_reparar() -> void:
	var dist: float = BuscadorEntornoRTS.distancia_horizontal(_cuerpo.global_position, _edificio_reparar.global_position)
	var rango: float = 3.6 + margen_rango
	if dist <= rango or (not componente_movimiento.esta_en_movimiento() and dist <= rango + 1.5):
		componente_movimiento.detener(); _estado = Estado.REPARANDO

func _procesar_reparando(delta: float) -> void:
	BuscadorEntornoRTS.rotar_hacia_objetivo(_cuerpo, _edificio_reparar.global_position, delta)
	var eq: int = maxi(BuscadorEntornoRTS.obtener_equipo(_cuerpo), 0)
	if eq == 0 and GameState != null and GameState.modo_prueba:
		_salud_reparar.curar(_salud_reparar.salud_maxima)
		FabricaEfectos.emitir_construccion(get_tree(), _edificio_reparar.global_position + Vector3(0.0, 0.8, 0.0))
		_detener(); return
	var hp_paso: float = minf(velocidad_reparacion_hp * delta, _salud_reparar.salud_maxima - _salud_reparar.salud_actual)
	var frac: float = hp_paso / maxf(_salud_reparar.salud_maxima, 1.0)
	var mad_req: float = float(_costos_base_reparar.get(ResourceManager.TipoRecurso.MADERA, 80)) * 0.40 * frac
	var oro_req: float = float(_costos_base_reparar.get(ResourceManager.TipoRecurso.ORO, 0)) * 0.40 * frac
	var mad_ent: int = int(floor(_costo_mad_acum + mad_req))
	var oro_ent: int = int(floor(_costo_oro_acum + oro_req))
	var gastos: Dictionary = {}
	if mad_ent > 0: gastos[ResourceManager.TipoRecurso.MADERA] = mad_ent
	if oro_ent > 0: gastos[ResourceManager.TipoRecurso.ORO] = oro_ent
	if not gastos.is_empty():
		if ResourceManager == null or not ResourceManager.tiene_recursos(gastos, eq): return
		ResourceManager.gastar_recursos(gastos, eq)
	_costo_mad_acum = (_costo_mad_acum + mad_req) - float(mad_ent)
	_costo_oro_acum = (_costo_oro_acum + oro_req) - float(oro_ent)
	_salud_reparar.curar(hp_paso)
	_emitir_polvo(delta, _edificio_reparar.global_position)
	if _salud_reparar.salud_actual >= _salud_reparar.salud_maxima - 0.05: _detener()

func _obtener_costos_base_edificio(ed: Node3D) -> Dictionary:
	if ed != null and ed.has_meta("datos_edificio"):
		var d: DatosEdificio = ed.get_meta("datos_edificio") as DatosEdificio
		if d != null: return d.obtener_diccionario_costos()
	if ed is CentroUrbano: return {ResourceManager.TipoRecurso.MADERA: 250, ResourceManager.TipoRecurso.ORO: 250}
	return {ResourceManager.TipoRecurso.MADERA: 100, ResourceManager.TipoRecurso.ORO: 40}

func _navegar_a(pos: Vector3, radio: float) -> void:
	var mapa: RID = componente_movimiento.agente_navegacion.get_navigation_map() if componente_movimiento.agente_navegacion != null else RID()
	componente_movimiento.establecer_destino(BuscadorEntornoRTS.calcular_punto_perimetro(_cuerpo.global_position, pos, radio, _indice_grupo, mapa))

func _emitir_polvo(delta: float, pos: Vector3) -> void:
	_acumulador_polvo += delta
	if _acumulador_polvo >= 0.75:
		_acumulador_polvo = 0.0
		FabricaEfectos.emitir_construccion(get_tree(), pos + Vector3(0.0, 0.6, 0.0))

func _detener() -> void:
	_estado = Estado.INACTIVO; _obra = null; _edificio_reparar = null; _salud_reparar = null
	_costo_mad_acum = 0.0; _costo_oro_acum = 0.0

func _es_obra_valida() -> bool:
	return is_instance_valid(_obra) and not _obra.is_queued_for_deletion() and not _obra.esta_completado()

func _es_reparacion_valida() -> bool:
	return is_instance_valid(_edificio_reparar) and not _edificio_reparar.is_queued_for_deletion() and is_instance_valid(_salud_reparar) and _salud_reparar.esta_vivo() and _salud_reparar.salud_actual < _salud_reparar.salud_maxima
