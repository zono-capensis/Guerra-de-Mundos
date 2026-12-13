class_name ComponenteVenerador
extends Node

## Permite a un aldeano asignarse a un Templo/Monumento griego para generar Prestigio.

enum Estado { INACTIVO, YENDO_A_TEMPLO, VENERANDO }

@export var margen_rango: float = 1.2
@export var componente_movimiento: ComponenteMovimiento3D

var _cuerpo: CharacterBody3D = null
var _estado: Estado = Estado.INACTIVO
var _templo: Node3D = null
var _generador: ComponenteGeneradorPrestigio = null
var _indice_grupo: int = 0


func _ready() -> void:
	_cuerpo = get_parent() as CharacterBody3D
	if componente_movimiento == null and _cuerpo != null:
		componente_movimiento = _cuerpo.get_node_or_null("ComponenteMovimiento3D") as ComponenteMovimiento3D
	if CommandBus != null:
		CommandBus.orden_asignar_templo_emitida.connect(_al_recibir_orden_templo)
		CommandBus.orden_mover_emitida.connect(_al_cancelar_por_otra_orden)
		CommandBus.orden_recolectar_emitida.connect(_al_cancelar_por_otra_orden)
		CommandBus.orden_construir_emitida.connect(_al_cancelar_por_otra_orden)
		CommandBus.orden_reparar_emitida.connect(_al_cancelar_por_otra_orden)


func _exit_tree() -> void:
	_desregistrar_actual()
	if CommandBus == null:
		return
	if CommandBus.orden_asignar_templo_emitida.is_connected(_al_recibir_orden_templo):
		CommandBus.orden_asignar_templo_emitida.disconnect(_al_recibir_orden_templo)
	if CommandBus.orden_mover_emitida.is_connected(_al_cancelar_por_otra_orden):
		CommandBus.orden_mover_emitida.disconnect(_al_cancelar_por_otra_orden)
	if CommandBus.orden_recolectar_emitida.is_connected(_al_cancelar_por_otra_orden):
		CommandBus.orden_recolectar_emitida.disconnect(_al_cancelar_por_otra_orden)
	if CommandBus.orden_construir_emitida.is_connected(_al_cancelar_por_otra_orden):
		CommandBus.orden_construir_emitida.disconnect(_al_cancelar_por_otra_orden)
	if CommandBus.orden_reparar_emitida.is_connected(_al_cancelar_por_otra_orden):
		CommandBus.orden_reparar_emitida.disconnect(_al_cancelar_por_otra_orden)


func obtener_estado() -> Estado:
	return _estado


func _physics_process(delta: float) -> void:
	if _cuerpo == null or componente_movimiento == null or _estado == Estado.INACTIVO:
		return
	if not _es_templo_valido():
		_limpiar_estado()
		return
	if _estado == Estado.YENDO_A_TEMPLO:
		var dist: float = BuscadorEntornoRTS.distancia_horizontal(_cuerpo.global_position, _templo.global_position)
		var rango: float = _generador.obtener_radio_veneracion() + margen_rango
		if dist <= rango or (not componente_movimiento.esta_en_movimiento() and dist <= rango + 1.2):
			componente_movimiento.detener()
			if _generador.registrar_venerador(_cuerpo):
				_estado = Estado.VENERANDO
			else:
				_limpiar_estado()
	elif _estado == Estado.VENERANDO:
		BuscadorEntornoRTS.rotar_hacia_objetivo(_cuerpo, _templo.global_position, delta)


func _al_recibir_orden_templo(orden: OrdenAsignarTemplo) -> void:
	if orden == null or _cuerpo == null or not is_instance_valid(orden.templo):
		return
	var indice: int = orden.unidades.find(_cuerpo)
	var gen: ComponenteGeneradorPrestigio = BuscadorEntornoRTS.buscar_generador_prestigio(orden.templo)
	if indice == -1 or gen == null or not gen.tiene_espacio(_cuerpo):
		return
	if _generador != gen:
		_desregistrar_actual()
	_indice_grupo = indice
	_templo = orden.templo
	_generador = gen
	_estado = Estado.YENDO_A_TEMPLO
	var mapa: RID = componente_movimiento.agente_navegacion.get_navigation_map() if componente_movimiento.agente_navegacion != null else RID()
	var destino: Vector3 = BuscadorEntornoRTS.calcular_punto_perimetro(
		_cuerpo.global_position, _templo.global_position, _generador.obtener_radio_veneracion(), _indice_grupo, mapa
	)
	componente_movimiento.establecer_destino(destino)


func _al_cancelar_por_otra_orden(orden: Resource) -> void:
	if orden == null or _cuerpo == null:
		return
	var unidades: Array = orden.get("unidades") as Array
	if unidades != null and unidades.has(_cuerpo):
		_limpiar_estado()


func _desregistrar_actual() -> void:
	if is_instance_valid(_generador) and _cuerpo != null:
		_generador.desregistrar_venerador(_cuerpo)


func _limpiar_estado() -> void:
	_desregistrar_actual()
	_estado = Estado.INACTIVO
	_templo = null
	_generador = null


func _es_templo_valido() -> bool:
	return is_instance_valid(_templo) and not _templo.is_queued_for_deletion() and is_instance_valid(_generador)
