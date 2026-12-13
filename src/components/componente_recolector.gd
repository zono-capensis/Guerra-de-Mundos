class_name ComponenteRecolector
extends Node

## Ciclo automático de recolección: ir al recurso -> extraer -> entregar en punto válido más cercano -> repetir.

enum Estado { INACTIVO, YENDO_A_RECURSO, RECOLECTANDO, YENDO_A_ENTREGAR }

@export var margen_rango_interaccion: float = 1.15
@export var distancia_entrega_por_defecto: float = 4.0
@export var componente_movimiento: ComponenteMovimiento3D
@export var componente_inventario: ComponenteInventario

var _cuerpo: CharacterBody3D = null
var _estado: Estado = Estado.INACTIVO
var _nodo_recurso: Node3D = null
var _comp_recurso: ComponenteRecurso = null
var _tipo_objetivo: int = -1
var _indice_grupo: int = 0
var _punto_entrega: Node3D = null
var _temporizador_ciclo: float = 0.0
var _temporizador_caza: float = 0.0

func _ready() -> void:
	_cuerpo = get_parent() as CharacterBody3D
	if componente_movimiento == null and _cuerpo != null:
		componente_movimiento = _cuerpo.get_node_or_null("ComponenteMovimiento3D") as ComponenteMovimiento3D
	if componente_inventario == null and _cuerpo != null:
		componente_inventario = _cuerpo.get_node_or_null("ComponenteInventario") as ComponenteInventario
	if CommandBus != null:
		CommandBus.orden_recolectar_emitida.connect(_al_recibir_orden_recolectar)
		for s: Signal in [CommandBus.orden_mover_emitida, CommandBus.orden_construir_emitida, CommandBus.orden_reparar_emitida, CommandBus.orden_asignar_templo_emitida]:
			s.connect(_al_cancelar_por_otra_orden)

func _exit_tree() -> void:
	_liberar_granja_actual()
	if CommandBus == null: return
	if CommandBus.orden_recolectar_emitida.is_connected(_al_recibir_orden_recolectar):
		CommandBus.orden_recolectar_emitida.disconnect(_al_recibir_orden_recolectar)
	for senal: Signal in [CommandBus.orden_mover_emitida, CommandBus.orden_construir_emitida, CommandBus.orden_reparar_emitida, CommandBus.orden_asignar_templo_emitida]:
		if senal.is_connected(_al_cancelar_por_otra_orden):
			senal.disconnect(_al_cancelar_por_otra_orden)

func obtener_estado() -> Estado: return _estado
func obtener_tipo_recurso_objetivo() -> int: return _tipo_objetivo

func _physics_process(delta: float) -> void:
	if _cuerpo == null or componente_movimiento == null or componente_inventario == null: return
	match _estado:
		Estado.YENDO_A_RECURSO: _procesar_yendo_a_recurso()
		Estado.RECOLECTANDO: _procesar_recolectando(delta)
		Estado.YENDO_A_ENTREGAR: _procesar_yendo_a_entregar()

func _al_recibir_orden_recolectar(orden: OrdenRecolectar) -> void:
	if orden == null or _cuerpo == null or not is_instance_valid(orden.objetivo_recurso): return
	var indice: int = orden.unidades.find(_cuerpo)
	if indice == -1: return
	var objetivo: Node3D = orden.objetivo_recurso
	if objetivo == _nodo_recurso and (_estado == Estado.YENDO_A_RECURSO or _estado == Estado.RECOLECTANDO):
		return
	if objetivo is Granja:
		var resuelta: Granja = Granja.resolver_para_aldeano(objetivo as Granja, _cuerpo)
		if resuelta == null: return
		objetivo = resuelta
	var comp: ComponenteRecurso = BuscadorEntornoRTS.buscar_componente_recurso(objetivo)
	if comp == null or comp.esta_agotado(): return
	if _nodo_recurso != objetivo: _liberar_granja_actual()
	_indice_grupo = indice
	_tipo_objetivo = comp.tipo_recurso
	componente_inventario.preparar_para_tipo(_tipo_objetivo)
	_nodo_recurso = objetivo
	_comp_recurso = comp
	if componente_inventario.esta_lleno(): _iniciar_entrega()
	else: _iniciar_viaje_a_recurso(_nodo_recurso, _comp_recurso)

func _al_cancelar_por_otra_orden(orden: Resource) -> void:
	var unidades: Array = orden.get("unidades") as Array if orden != null else []
	if _cuerpo != null and unidades.has(_cuerpo):
		_liberar_granja_actual()
		_estado = Estado.INACTIVO; _nodo_recurso = null; _comp_recurso = null; _temporizador_ciclo = 0.0

func _procesar_yendo_a_recurso() -> void:
	if not _es_recurso_valido(): _manejar_recurso_perdido(); return
	if _nodo_recurso is AnimalCazable and not (_nodo_recurso as AnimalCazable).abatido:
		_procesar_caza_animal(); return
	if _esta_en_rango(_nodo_recurso.global_position, _comp_recurso.radio_interaccion):
		componente_movimiento.detener()
		_estado = Estado.RECOLECTANDO
		_temporizador_ciclo = 0.0

func _procesar_caza_animal() -> void:
	var animal: AnimalCazable = _nodo_recurso as AnimalCazable
	var dist: float = BuscadorEntornoRTS.distancia_horizontal(_cuerpo.global_position, animal.global_position)
	var delta: float = get_physics_process_delta_time()
	if dist > 5.2:
		_temporizador_caza -= delta
		if _temporizador_caza <= 0.0: _temporizador_caza = 0.3; componente_movimiento.establecer_destino(animal.global_position)
		return
	componente_movimiento.detener(); BuscadorEntornoRTS.rotar_hacia_objetivo(_cuerpo, animal.global_position, delta)
	_temporizador_caza -= delta
	if _temporizador_caza <= 0.0:
		_temporizador_caza = 0.65
		if animal.recibir_dano_caza(18.0, _cuerpo.global_position): _iniciar_viaje_a_recurso(animal, _comp_recurso)

func _procesar_recolectando(delta: float) -> void:
	if not _es_recurso_valido(): _manejar_recurso_perdido(); return
	BuscadorEntornoRTS.rotar_hacia_objetivo(_cuerpo, _nodo_recurso.global_position, delta)
	var eq: int = maxi(BuscadorEntornoRTS.obtener_equipo(_cuerpo), 0)
	var f_edad: float = EdadManager.multiplicador_recoleccion if (EdadManager != null and eq == 0) else 1.0
	var f_tec: float = TecnologiaManager.obtener_multiplicador_recoleccion(eq) if TecnologiaManager != null else 1.0
	var f_ia: float = GameState.obtener_multiplicador_recoleccion_ia() if (GameState != null and eq != 0) else 1.0
	_temporizador_ciclo += delta * f_edad * f_tec * f_ia
	if _temporizador_ciclo < _comp_recurso.tiempo_por_ciclo: return
	_temporizador_ciclo -= _comp_recurso.tiempo_por_ciclo
	var a_extraer: int = mini(_comp_recurso.cantidad_por_ciclo, componente_inventario.espacio_disponible())
	FabricaEfectos.emitir_recoleccion(get_tree(), _nodo_recurso.global_position + Vector3(0.0, 1.0, 0.0), _tipo_objetivo)
	componente_inventario.agregar(_tipo_objetivo, _comp_recurso.extraer(a_extraer))
	if componente_inventario.esta_lleno(): _iniciar_entrega()
	elif not _es_recurso_valido(): _manejar_recurso_perdido()

func _procesar_yendo_a_entregar() -> void:
	var eq: int = maxi(BuscadorEntornoRTS.obtener_equipo(_cuerpo), 0)
	var tipo_carga: int = componente_inventario.tipo_recurso_actual if componente_inventario.tipo_recurso_actual >= 0 else _tipo_objetivo
	if not is_instance_valid(_punto_entrega):
		_punto_entrega = BuscadorEntornoRTS.buscar_punto_entrega_cercano(get_tree(), _cuerpo.global_position, eq, tipo_carga)
		if _punto_entrega == null: _estado = Estado.INACTIVO; return
	if _esta_en_rango(_punto_entrega.global_position, _obtener_radio_entrega(_punto_entrega)):
		componente_movimiento.detener()
		var tipo: int = componente_inventario.tipo_recurso_actual
		var cantidad: int = componente_inventario.vaciar()
		if cantidad > 0 and ResourceManager != null: ResourceManager.agregar_recurso(tipo, cantidad, eq)
		if _es_recurso_valido(): _iniciar_viaje_a_recurso(_nodo_recurso, _comp_recurso)
		else: _buscar_siguiente_recurso()

func _iniciar_viaje_a_recurso(nodo: Node3D, comp: ComponenteRecurso) -> void:
	_nodo_recurso = nodo; _comp_recurso = comp; _estado = Estado.YENDO_A_RECURSO
	if nodo is Granja:
		componente_movimiento.establecer_destino(Vector3(nodo.global_position.x, 0.0, nodo.global_position.z))
	else:
		_navegar_a_perimetro(nodo.global_position, comp.radio_interaccion)

func _iniciar_entrega() -> void:
	var eq: int = maxi(BuscadorEntornoRTS.obtener_equipo(_cuerpo), 0)
	var tipo_carga: int = componente_inventario.tipo_recurso_actual if componente_inventario.tipo_recurso_actual >= 0 else _tipo_objetivo
	_punto_entrega = BuscadorEntornoRTS.buscar_punto_entrega_cercano(get_tree(), _cuerpo.global_position, eq, tipo_carga)
	if _punto_entrega == null: _estado = Estado.INACTIVO; return
	_estado = Estado.YENDO_A_ENTREGAR
	_navegar_a_perimetro(_punto_entrega.global_position, _obtener_radio_entrega(_punto_entrega))

func _navegar_a_perimetro(objetivo: Vector3, radio: float) -> void:
	var mapa: RID = componente_movimiento.agente_navegacion.get_navigation_map() if componente_movimiento.agente_navegacion != null else RID()
	var disp: float = (float(posmod(_cuerpo.get_instance_id(), 9)) - 4.0) * (0.12 if _indice_grupo > 0 else 0.32)
	componente_movimiento.establecer_destino(BuscadorEntornoRTS.calcular_punto_perimetro(_cuerpo.global_position, objetivo, radio, _indice_grupo, mapa, disp))

func _manejar_recurso_perdido() -> void:
	_liberar_granja_actual()
	if not componente_inventario.esta_vacio(): _iniciar_entrega()
	else: _buscar_siguiente_recurso()

func _buscar_siguiente_recurso() -> void:
	var eq: int = maxi(BuscadorEntornoRTS.obtener_equipo(_cuerpo), 0)
	var sig: Node3D = BuscadorEntornoRTS.buscar_recurso_cercano(get_tree(), _cuerpo.global_position, _tipo_objetivo, eq == 0, eq, _cuerpo)
	var comp: ComponenteRecurso = BuscadorEntornoRTS.buscar_componente_recurso(sig)
	if sig != null and comp != null:
		if sig is Granja and not (sig as Granja).asignar_aldeano(_cuerpo): _estado = Estado.INACTIVO; return
		_iniciar_viaje_a_recurso(sig, comp)
	else: _estado = Estado.INACTIVO

func _liberar_granja_actual() -> void:
	if is_instance_valid(_nodo_recurso) and _nodo_recurso is Granja and _cuerpo != null: (_nodo_recurso as Granja).liberar_aldeano(_cuerpo)
func _esta_en_rango(objetivo: Vector3, radio: float) -> bool:
	var dist: float = BuscadorEntornoRTS.distancia_horizontal(_cuerpo.global_position, objetivo)
	return dist <= radio + margen_rango_interaccion or (not componente_movimiento.esta_en_movimiento() and dist <= radio + margen_rango_interaccion + 1.2)
func _es_recurso_valido() -> bool:
	return is_instance_valid(_nodo_recurso) and not _nodo_recurso.is_queued_for_deletion() and _comp_recurso != null and not _comp_recurso.esta_agotado()
func _obtener_radio_entrega(nodo: Node3D) -> float:
	var comp: ComponentePuntoEntrega = BuscadorEntornoRTS.buscar_componente_punto_entrega(nodo)
	if comp != null: return comp.obtener_radio_entrega()
	return (nodo as CentroUrbano).obtener_radio_entrega() if nodo is CentroUrbano else distancia_entrega_por_defecto
