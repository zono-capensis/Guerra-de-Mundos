class_name ComponenteMovimiento3D
extends Node

## Componente reutilizable de movimiento 3D sobre NavigationMesh para entidades CharacterBody3D.

signal destino_alcanzado()

@export var velocidad_movimiento: float = 5.5
@export var velocidad_rotacion: float = 10.0
@export var gravedad: float = 20.0
@export var agente_navegacion: NavigationAgent3D

var _cuerpo: CharacterBody3D = null
var _moviendose: bool = false


func _ready() -> void:
	_cuerpo = get_parent() as CharacterBody3D
	if agente_navegacion == null and _cuerpo != null:
		agente_navegacion = _cuerpo.get_node_or_null("NavigationAgent3D") as NavigationAgent3D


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
