class_name ComponenteMovimiento3D
extends Node

## Movimiento 3D sobre NavigationMesh con evasión RVO, separación de capas y destrabe automático.

signal destino_alcanzado()

@export var velocidad_movimiento: float = 5.5
@export var velocidad_rotacion: float = 10.0
@export var gravedad: float = 20.0
@export var separacion_formacion: float = 1.6
@export var intervalo_chequeo_atasco: float = 0.6
@export var distancia_minima_avance: float = 0.15
@export var agente_navegacion: NavigationAgent3D

var _cuerpo: CharacterBody3D = null
var _moviendose: bool = false
var _destino_original: Vector3 = Vector3.ZERO
var _velocidad_segura: Vector3 = Vector3.ZERO
var _tiempo_chequeo: float = 0.0
var _pos_referencia: Vector3 = Vector3.ZERO
var _en_desvio: bool = false
var _tiempo_desvio: float = 0.0
var _lado_desvio: float = 1.0


func _ready() -> void:
	_cuerpo = get_parent() as CharacterBody3D
	if agente_navegacion == null and _cuerpo != null:
		agente_navegacion = _cuerpo.get_node_or_null("NavigationAgent3D") as NavigationAgent3D
	if agente_navegacion != null:
		agente_navegacion.avoidance_enabled = true
		agente_navegacion.max_speed = velocidad_movimiento
		agente_navegacion.velocity_computed.connect(_al_calcular_velocidad_segura)
	if CommandBus != null:
		CommandBus.orden_mover_emitida.connect(_al_recibir_orden_mover)


func _exit_tree() -> void:
	if agente_navegacion != null and agente_navegacion.velocity_computed.is_connected(_al_calcular_velocidad_segura):
		agente_navegacion.velocity_computed.disconnect(_al_calcular_velocidad_segura)
	if CommandBus != null and CommandBus.orden_mover_emitida.is_connected(_al_recibir_orden_mover):
		CommandBus.orden_mover_emitida.disconnect(_al_recibir_orden_mover)


func _physics_process(delta: float) -> void:
	if _cuerpo == null:
		return
	_aplicar_gravedad(delta)
	if _moviendose and agente_navegacion != null:
		_procesar_navegacion(delta)
		_verificar_atasco(delta)
	else:
		_cuerpo.velocity.x = 0.0
		_cuerpo.velocity.z = 0.0
		if agente_navegacion != null and agente_navegacion.avoidance_enabled:
			agente_navegacion.set_velocity(Vector3.ZERO)
	_cuerpo.move_and_slide()


func establecer_destino(destino: Vector3) -> void:
	if agente_navegacion == null or _cuerpo == null:
		return
	var mapa: RID = agente_navegacion.get_navigation_map()
	var destino_nav: Vector3 = NavigationServer3D.map_get_closest_point(mapa, destino) if mapa.is_valid() else destino
	_destino_original = Vector3(destino_nav.x, 0.0, destino_nav.z)
	agente_navegacion.max_speed = velocidad_movimiento
	agente_navegacion.target_position = _destino_original
	_moviendose = true
	_en_desvio = false
	_tiempo_chequeo = 0.0
	_pos_referencia = _cuerpo.global_position
	var dir: Vector3 = _destino_original - _cuerpo.global_position
	dir.y = 0.0
	_velocidad_segura = dir.normalized() * velocidad_movimiento if dir.length_squared() > 0.001 else Vector3.ZERO


func detener() -> void:
	_moviendose = false
	_en_desvio = false
	_velocidad_segura = Vector3.ZERO
	if agente_navegacion != null and agente_navegacion.avoidance_enabled:
		agente_navegacion.set_velocity(Vector3.ZERO)
	if _cuerpo != null:
		_cuerpo.velocity.x = 0.0
		_cuerpo.velocity.z = 0.0


func esta_en_movimiento() -> bool:
	return _moviendose


func _al_recibir_orden_mover(orden: OrdenMover) -> void:
	if orden == null or _cuerpo == null:
		return
	var indice: int = orden.unidades.find(_cuerpo)
	if indice == -1:
		return
	establecer_destino(_calcular_destino_formacion(orden.destino, indice, orden.unidades.size()))


func _al_calcular_velocidad_segura(velocidad_segura: Vector3) -> void:
	_velocidad_segura = velocidad_segura


func _calcular_destino_formacion(centro: Vector3, indice: int, total: int) -> Vector3:
	if total <= 1:
		return centro
	var angulo: float = (TAU / float(total)) * float(indice)
	return centro + Vector3(cos(angulo) * separacion_formacion, 0.0, sin(angulo) * separacion_formacion)


func _aplicar_gravedad(delta: float) -> void:
	_cuerpo.velocity.y = 0.0 if _cuerpo.is_on_floor() else (_cuerpo.velocity.y - gravedad * delta)


func _procesar_navegacion(delta: float) -> void:
	if _en_desvio:
		_tiempo_desvio -= delta
		if _tiempo_desvio <= 0.0 or agente_navegacion.is_navigation_finished():
			_en_desvio = false
			agente_navegacion.target_position = _destino_original
	if not _en_desvio and agente_navegacion.is_navigation_finished():
		detener()
		destino_alcanzado.emit()
		return
	var siguiente: Vector3 = agente_navegacion.get_next_path_position()
	var dir: Vector3 = siguiente - _cuerpo.global_position
	dir.y = 0.0
	if dir.length_squared() <= 0.001:
		_cuerpo.velocity.x = 0.0
		_cuerpo.velocity.z = 0.0
		return
	var deseada: Vector3 = dir.normalized() * velocidad_movimiento
	if agente_navegacion.avoidance_enabled:
		agente_navegacion.max_speed = velocidad_movimiento
		agente_navegacion.set_velocity(deseada)
		var aplicada: Vector3 = _velocidad_segura if _velocidad_segura.length_squared() > 0.05 else deseada
		_cuerpo.velocity.x = aplicada.x
		_cuerpo.velocity.z = aplicada.z
	else:
		_cuerpo.velocity.x = deseada.x
		_cuerpo.velocity.z = deseada.z
	var vel_horiz: Vector3 = Vector3(_cuerpo.velocity.x, 0.0, _cuerpo.velocity.z)
	if vel_horiz.length_squared() > 0.05:
		_cuerpo.rotation.y = lerp_angle(_cuerpo.rotation.y, atan2(vel_horiz.x, vel_horiz.z), clampf(velocidad_rotacion * delta, 0.0, 1.0))


func _verificar_atasco(delta: float) -> void:
	_tiempo_chequeo += delta
	if _tiempo_chequeo < intervalo_chequeo_atasco:
		return
	_tiempo_chequeo = 0.0
	var avance: float = BuscadorEntornoRTS.distancia_horizontal(_cuerpo.global_position, _pos_referencia)
	_pos_referencia = _cuerpo.global_position
	if avance >= distancia_minima_avance:
		return
	var dist_objetivo: float = BuscadorEntornoRTS.distancia_horizontal(_cuerpo.global_position, _destino_original)
	if dist_objetivo <= 1.25:
		detener()
		destino_alcanzado.emit()
		return
	var dir: Vector3 = _destino_original - _cuerpo.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.001 else Vector3.RIGHT
	var lateral: Vector3 = dir.rotated(Vector3.UP, _lado_desvio * PI * 0.45) * 2.4
	_lado_desvio = -_lado_desvio
	var mapa: RID = agente_navegacion.get_navigation_map()
	var candidato: Vector3 = _cuerpo.global_position + lateral
	var punto_desvio: Vector3 = NavigationServer3D.map_get_closest_point(mapa, candidato) if mapa.is_valid() else candidato
	_en_desvio = true
	_tiempo_desvio = 0.5
	agente_navegacion.target_position = Vector3(punto_desvio.x, 0.0, punto_desvio.z)
