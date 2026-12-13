class_name ComponenteConstructor
extends Node

## Permite a una unidad (Aldeano o infantería nórdica) construir edificios progresivamente.

enum Estado { INACTIVO, YENDO_A_OBRA, CONSTRUYENDO }

@export var velocidad_construccion: float = 1.0
@export var margen_rango: float = 1.2
@export var requiere_infanteria_constructora: bool = false
@export var componente_movimiento: ComponenteMovimiento3D

var _cuerpo: CharacterBody3D = null
var _estado: Estado = Estado.INACTIVO
var _obra: EdificioEnConstruccion = null
var _indice_grupo: int = 0
var _acumulador_polvo: float = 0.0


func _ready() -> void:
	_cuerpo = get_parent() as CharacterBody3D
	if componente_movimiento == null and _cuerpo != null:
		componente_movimiento = _cuerpo.get_node_or_null("ComponenteMovimiento3D") as ComponenteMovimiento3D
	if CommandBus != null:
		CommandBus.orden_construir_emitida.connect(_al_recibir_orden_construir)
		for senal: Signal in [
			CommandBus.orden_mover_emitida,
			CommandBus.orden_recolectar_emitida,
			CommandBus.orden_asignar_templo_emitida,
			CommandBus.orden_atacar_emitida,
		]:
			senal.connect(_al_cancelar_por_otra_orden)


func _exit_tree() -> void:
	if CommandBus == null:
		return
	if CommandBus.orden_construir_emitida.is_connected(_al_recibir_orden_construir):
		CommandBus.orden_construir_emitida.disconnect(_al_recibir_orden_construir)
	for senal: Signal in [
		CommandBus.orden_mover_emitida,
		CommandBus.orden_recolectar_emitida,
		CommandBus.orden_asignar_templo_emitida,
		CommandBus.orden_atacar_emitida,
	]:
		if senal.is_connected(_al_cancelar_por_otra_orden):
			senal.disconnect(_al_cancelar_por_otra_orden)


func puede_construir_actualmente() -> bool:
	if not requiere_infanteria_constructora:
		return true
	var equipo: int = maxi(BuscadorEntornoRTS.obtener_equipo(_cuerpo), 0)
	return CivilizacionManager != null and CivilizacionManager.puede_construir_infanteria(equipo)


func obtener_estado() -> Estado:
	return _estado


func _physics_process(delta: float) -> void:
	if _cuerpo == null or componente_movimiento == null or _estado == Estado.INACTIVO:
		return
	if not _es_obra_valida():
		_detener_construccion()
		return
	if _estado == Estado.YENDO_A_OBRA:
		_procesar_yendo_a_obra()
	elif _estado == Estado.CONSTRUYENDO:
		BuscadorEntornoRTS.rotar_hacia_objetivo(_cuerpo, _obra.global_position, delta)
		_acumulador_polvo += delta
		if _acumulador_polvo >= 0.75:
			_acumulador_polvo = 0.0
			FabricaEfectos.emitir_construccion(get_tree(), _obra.global_position + Vector3(0.0, 0.6, 0.0))
		var eq: int = maxi(BuscadorEntornoRTS.obtener_equipo(_cuerpo), 0)
		var mult: float = CivilizacionManager.obtener_multiplicador_construccion(eq) if CivilizacionManager != null else 1.0
		var factor_qa: float = 15.0 if (eq == 0 and GameState != null and GameState.modo_prueba) else 1.0
		if _obra.avanzar_construccion(velocidad_construccion * mult * factor_qa * delta):
			var granja_nueva: Granja = _obra.ultimo_edificio_creado as Granja
			var es_granja: bool = _obra.datos_edificio != null and _obra.datos_edificio.es_granja_cultivable
			_detener_construccion()
			if es_granja and granja_nueva != null and granja_nueva.esta_libre_para(_cuerpo) and CommandBus != null:
				var grupo: Array[Node3D] = [_cuerpo]
				CommandBus.emitir_orden_recolectar(grupo, granja_nueva, eq)


func _al_recibir_orden_construir(orden: OrdenConstruir) -> void:
	if orden == null or _cuerpo == null or not is_instance_valid(orden.edificio_obra):
		return
	if not puede_construir_actualmente():
		return
	var indice: int = orden.unidades.find(_cuerpo)
	var obra: EdificioEnConstruccion = orden.edificio_obra as EdificioEnConstruccion
	if indice == -1 or obra == null or obra.esta_completado():
		return
	_indice_grupo = indice
	_obra = obra
	_estado = Estado.YENDO_A_OBRA
	var mapa: RID = componente_movimiento.agente_navegacion.get_navigation_map() if componente_movimiento.agente_navegacion != null else RID()
	var destino: Vector3 = BuscadorEntornoRTS.calcular_punto_perimetro(
		_cuerpo.global_position, _obra.global_position, _obra.obtener_radio_construccion(), _indice_grupo, mapa
	)
	componente_movimiento.establecer_destino(destino)


func _al_cancelar_por_otra_orden(orden: Resource) -> void:
	var unidades: Array = orden.get("unidades") as Array if orden != null else []
	if _cuerpo != null and unidades.has(_cuerpo):
		_detener_construccion()


func _procesar_yendo_a_obra() -> void:
	var dist: float = BuscadorEntornoRTS.distancia_horizontal(_cuerpo.global_position, _obra.global_position)
	var rango: float = _obra.obtener_radio_construccion() + margen_rango
	if dist <= rango or (not componente_movimiento.esta_en_movimiento() and dist <= rango + 1.2):
		componente_movimiento.detener()
		_estado = Estado.CONSTRUYENDO


func _detener_construccion() -> void:
	_estado = Estado.INACTIVO
	_obra = null


func _es_obra_valida() -> bool:
	return is_instance_valid(_obra) and not _obra.is_queued_for_deletion() and not _obra.esta_completado()
