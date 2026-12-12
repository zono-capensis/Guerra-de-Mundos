class_name ComponenteMovimiento3D
extends Node

## Componente reutilizable de movimiento 3D sobre NavigationMesh controlado por CommandBus.

signal destino_alcanzado()

@export var velocidad_movimiento: float = 5.5
@export var velocidad_rotacion: float = 10.0
@export var gravedad: float = 20.0
@export var separacion_formacion: float = 1.6
@export var agente_navegacion: NavigationAgent3D

var _cuerpo: CharacterBody3D = null
var _moviendose: bool = false


func _ready() -> void:
	_cuerpo = get_parent() as CharacterBody3D
	if agente_navegacion == null and _cuerpo != null:
		agente_navegacion = _cuerpo.get_node_or_null("NavigationAgent3D") as NavigationAgent3D
	if CommandBus != null:
		CommandBus.orden_mover_emitida.connect(_al_recibir_orden_mover)


func _exit_tree() -> void:
	if CommandBus != null and CommandBus.orden_mover_emitida.is_connected(_al_recibir_orden_mover):
		CommandBus.orden_mover_emitida.disconnect(_al_recibir_orden_mover)


func _physics_process(delta: float) -> void:
	if _cuerpo == null:
		return
	_aplicar_gravedad(delta)
	if _moviendose and agente_navegacion != null:
		_procesar_navegacion(delta)
	else:
		_cuerpo.velocity.x = 0.0
		_cuerpo.velocity.z = 0.0
	_cuerpo.move_and_slide()


func establecer_destino(destino: Vector3) -> void:
	if agente_navegacion == null:
		return
	agente_navegacion.target_position = destino
	_moviendose = true


func detener() -> void:
	_moviendose = false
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
	var destino_final: Vector3 = _calcular_destino_formacion(
		orden.destino,
		indice,
		orden.unidades.size()
	)
	establecer_destino(destino_final)


func _calcular_destino_formacion(centro: Vector3, indice: int, total: int) -> Vector3:
	if total <= 1:
		return centro
	var angulo: float = (TAU / float(total)) * float(indice)
	var radio: float = separacion_formacion
	return centro + Vector3(cos(angulo) * radio, 0.0, sin(angulo) * radio)


func _aplicar_gravedad(delta: float) -> void:
	if not _cuerpo.is_on_floor():
		_cuerpo.velocity.y -= gravedad * delta
	else:
		_cuerpo.velocity.y = 0.0


func _procesar_navegacion(delta: float) -> void:
	if agente_navegacion.is_navigation_finished():
		_cuerpo.velocity.x = 0.0
		_cuerpo.velocity.z = 0.0
		_moviendose = false
		destino_alcanzado.emit()
		return
	var siguiente_punto: Vector3 = agente_navegacion.get_next_path_position()
	var direccion: Vector3 = siguiente_punto - _cuerpo.global_position
	direccion.y = 0.0
	if direccion.length_squared() <= 0.001:
		_cuerpo.velocity.x = 0.0
		_cuerpo.velocity.z = 0.0
		return
	direccion = direccion.normalized()
	_cuerpo.velocity.x = direccion.x * velocidad_movimiento
	_cuerpo.velocity.z = direccion.z * velocidad_movimiento
	var angulo_objetivo: float = atan2(direccion.x, direccion.z)
	var peso_rotacion: float = clampf(velocidad_rotacion * delta, 0.0, 1.0)
	_cuerpo.rotation.y = lerp_angle(_cuerpo.rotation.y, angulo_objetivo, peso_rotacion)
