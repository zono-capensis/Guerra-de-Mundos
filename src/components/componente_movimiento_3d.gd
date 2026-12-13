class_name ComponenteMovimiento3D
extends Node

## Movimiento 3D sobre NavigationMesh con evasión RVO2, cesión de paso entre aliados y formación en anillo.

signal destino_alcanzado()

@export var velocidad_movimiento: float = 5.5
@export var velocidad_rotacion: float = 10.0
@export var gravedad: float = 20.0
@export var separacion_formacion: float = 1.65
@export var intervalo_chequeo_atasco: float = 0.45
@export var distancia_minima_avance: float = 0.15
@export var agente_navegacion: NavigationAgent3D

var _cuerpo: CharacterBody3D = null
var _moviendose: bool = false
var _cediendo_paso: bool = false
var _enfriamiento_cesion: float = 0.0
var _destino_original: Vector3 = Vector3.ZERO
var _direccion_deseada: Vector3 = Vector3.ZERO
var _velocidad_segura: Vector3 = Vector3.ZERO
var _tiempo_chequeo: float = 0.0
var _pos_referencia: Vector3 = Vector3.ZERO
var _en_desvio: bool = false
var _tiempo_desvio: float = 0.0
var _lado_desvio: float = 1.0

func _ready() -> void:
	_cuerpo = get_parent() as CharacterBody3D
	add_to_group(CooperacionMovimiento3D.GRUPO_MOVILES)
	if agente_navegacion == null and _cuerpo != null:
		agente_navegacion = _cuerpo.get_node_or_null("NavigationAgent3D") as NavigationAgent3D
	if agente_navegacion != null:
		agente_navegacion.avoidance_enabled = true
		agente_navegacion.neighbor_distance = 3.5
		agente_navegacion.max_neighbors = 6
		agente_navegacion.time_horizon_agents = 0.6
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
	if _cuerpo == null: return
	if _enfriamiento_cesion > 0.0:
		_enfriamiento_cesion = maxf(_enfriamiento_cesion - delta, 0.0)
	_cuerpo.velocity.y = 0.0 if _cuerpo.is_on_floor() else (_cuerpo.velocity.y - gravedad * delta)
	if _moviendose and agente_navegacion != null:
		_procesar_navegacion(delta)
		_verificar_atasco(delta)
	else:
		_cuerpo.velocity.x = 0.0; _cuerpo.velocity.z = 0.0
		if agente_navegacion != null and agente_navegacion.avoidance_enabled:
			agente_navegacion.velocity = Vector3.ZERO
	_cuerpo.move_and_slide()

func establecer_destino(destino: Vector3) -> void:
	if agente_navegacion == null or _cuerpo == null: return
	var mapa: RID = agente_navegacion.get_navigation_map()
	var destino_nav: Vector3 = NavigationServer3D.map_get_closest_point(mapa, destino) if mapa.is_valid() else destino
	_iniciar_tramo(Vector3(destino_nav.x, 0.0, destino_nav.z), false)

func detener() -> void:
	_moviendose = false; _cediendo_paso = false; _en_desvio = false
	_direccion_deseada = Vector3.ZERO; _velocidad_segura = Vector3.ZERO
	if agente_navegacion != null and agente_navegacion.avoidance_enabled:
		agente_navegacion.velocity = Vector3.ZERO
	if _cuerpo != null:
		_cuerpo.velocity.x = 0.0; _cuerpo.velocity.z = 0.0

func esta_en_movimiento() -> bool: return _moviendose
func esta_en_movimiento_activo() -> bool: return _moviendose and not _cediendo_paso
func obtener_destino_actual() -> Vector3: return _destino_original
func obtener_direccion_deseada() -> Vector3: return _direccion_deseada
func tiene_accion_activa() -> bool: return CooperacionMovimiento3D.tiene_accion_activa(_cuerpo, self)
func esta_ocupado() -> bool: return tiene_accion_activa()

func ceder_paso(direccion_bloqueador: Vector3, posicion_bloqueador: Vector3 = Vector3.INF) -> void:
	if _cediendo_paso or _enfriamiento_cesion > 0.0 or tiene_accion_activa() or agente_navegacion == null or _cuerpo == null:
		return
	var res: Dictionary = CooperacionMovimiento3D.elegir_punto_cesion(_cuerpo, agente_navegacion.get_navigation_map(), direccion_bloqueador, posicion_bloqueador)
	if not bool(res.get("valido", false)): return
	_enfriamiento_cesion = 0.45
	_iniciar_tramo(res["punto"] as Vector3, true)

func _iniciar_tramo(punto: Vector3, es_cesion: bool) -> void:
	_destino_original = punto
	agente_navegacion.max_speed = velocidad_movimiento
	agente_navegacion.target_position = punto
	_moviendose = true; _cediendo_paso = es_cesion; _en_desvio = false
	_tiempo_chequeo = 0.0; _pos_referencia = _cuerpo.global_position
	var dir: Vector3 = Vector3(punto.x - _cuerpo.global_position.x, 0.0, punto.z - _cuerpo.global_position.z)
	_direccion_deseada = dir.normalized() if dir.length_squared() > 0.001 else Vector3.ZERO
	_velocidad_segura = _direccion_deseada * velocidad_movimiento

func _al_recibir_orden_mover(orden: OrdenMover) -> void:
	if orden == null or _cuerpo == null: return
	var indice: int = orden.unidades.find(_cuerpo)
	if indice != -1:
		establecer_destino(CooperacionMovimiento3D.calcular_destino_formacion(orden.destino, indice, orden.unidades.size(), separacion_formacion))

func _al_calcular_velocidad_segura(safe_velocity: Vector3) -> void:
	if not _moviendose or agente_navegacion == null or agente_navegacion.is_navigation_finished():
		_velocidad_segura = Vector3.ZERO
		return
	var horiz: Vector3 = Vector3(safe_velocity.x, 0.0, safe_velocity.z)
	if _direccion_deseada.length_squared() > 0.001 and horiz.length() < velocidad_movimiento * 0.45:
		var derecha: Vector3 = _direccion_deseada.cross(Vector3.UP).normalized()
		var rodeo: Vector3 = (_direccion_deseada * 0.45 + derecha * 0.85).normalized() * velocidad_movimiento
		_velocidad_segura = Vector3(rodeo.x, 0.0, rodeo.z)
	else:
		_velocidad_segura = horiz

func _procesar_navegacion(delta: float) -> void:
	if _en_desvio:
		_tiempo_desvio -= delta
		if _tiempo_desvio <= 0.0 or agente_navegacion.is_navigation_finished():
			_en_desvio = false
			agente_navegacion.target_position = _destino_original
	if not _en_desvio and agente_navegacion.is_navigation_finished():
		var era_cesion: bool = _cediendo_paso
		detener()
		if not era_cesion: destino_alcanzado.emit()
		return
	var dir: Vector3 = agente_navegacion.get_next_path_position() - _cuerpo.global_position
	dir.y = 0.0
	if dir.length_squared() <= 0.001:
		_cuerpo.velocity.x = 0.0; _cuerpo.velocity.z = 0.0
		return
	_direccion_deseada = dir.normalized()
	var esquiva: Vector3 = CooperacionMovimiento3D.evaluar_aliados_frontales(_cuerpo, self, _direccion_deseada) if not _cediendo_paso else Vector3.ZERO
	if esquiva != Vector3.ZERO:
		_direccion_deseada = esquiva
	var sep: Vector3 = CooperacionMovimiento3D.calcular_separacion_lateral(_cuerpo, self)
	if sep != Vector3.ZERO:
		_direccion_deseada = (_direccion_deseada + sep * 0.45).normalized()
	var deseada: Vector3 = _direccion_deseada * velocidad_movimiento
	if agente_navegacion.avoidance_enabled:
		agente_navegacion.max_speed = velocidad_movimiento
		agente_navegacion.velocity = deseada
		var aplicada: Vector3 = _velocidad_segura if _velocidad_segura.length_squared() > 0.05 else deseada
		_cuerpo.velocity.x = aplicada.x; _cuerpo.velocity.z = aplicada.z
	else:
		_cuerpo.velocity.x = deseada.x; _cuerpo.velocity.z = deseada.z
	var vel_horiz: Vector3 = Vector3(_cuerpo.velocity.x, 0.0, _cuerpo.velocity.z)
	if vel_horiz.length_squared() > 0.05:
		_cuerpo.rotation.y = lerp_angle(_cuerpo.rotation.y, atan2(vel_horiz.x, vel_horiz.z), clampf(velocidad_rotacion * delta, 0.0, 1.0))

func _verificar_atasco(delta: float) -> void:
	_tiempo_chequeo += delta
	if _tiempo_chequeo < intervalo_chequeo_atasco: return
	_tiempo_chequeo = 0.0
	var avance: float = BuscadorEntornoRTS.distancia_horizontal(_cuerpo.global_position, _pos_referencia)
	_pos_referencia = _cuerpo.global_position
	if avance >= distancia_minima_avance: return
	if _cediendo_paso or BuscadorEntornoRTS.distancia_horizontal(_cuerpo.global_position, _destino_original) <= 1.35:
		var era_cesion: bool = _cediendo_paso
		detener()
		if not era_cesion: destino_alcanzado.emit()
		return
	_en_desvio = true; _tiempo_desvio = 0.45
	agente_navegacion.target_position = CooperacionMovimiento3D.calcular_punto_desvio(_cuerpo.global_position, _destino_original, _lado_desvio, agente_navegacion.get_navigation_map())
	_lado_desvio = -_lado_desvio
