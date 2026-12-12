class_name CamaraRTS
extends Node3D

## Controlador de cámara elevada estilo RTS compatible con PC (ratón/WASD) y pantalla táctil.

@export_group("Movimiento")
@export var velocidad_pan_teclado: float = 24.0
@export var sensibilidad_arrastre: float = 0.04
@export var suavizado_movimiento: float = 12.0
@export var limite_mapa_min: Vector2 = Vector2(-50.0, -50.0)
@export var limite_mapa_max: Vector2 = Vector2(50.0, 50.0)

@export_group("Zoom e Inclinacion")
@export var zoom_inicial: float = 18.0
@export var zoom_minimo: float = 8.0
@export var zoom_maximo: float = 42.0
@export var paso_zoom_rueda: float = 2.5
@export var sensibilidad_pellizco: float = 0.03
@export var suavizado_zoom: float = 10.0
@export var angulo_inclinacion_grados: float = -52.0

@onready var _camara: Camera3D = $Camera3D as Camera3D

var _posicion_objetivo: Vector3 = Vector3.ZERO
var _zoom_objetivo: float = 18.0
var _zoom_actual: float = 18.0
var _toques_activos: Dictionary = {}
var _distancia_pellizco_previa: float = 0.0


func _ready() -> void:
	_posicion_objetivo = Vector3(global_position.x, 0.0, global_position.z)
	_restringir_posicion_objetivo()
	global_position = _posicion_objetivo
	_zoom_objetivo = clampf(zoom_inicial, zoom_minimo, zoom_maximo)
	_zoom_actual = _zoom_objetivo
	_aplicar_transformacion_camara()


func _process(delta: float) -> void:
	_procesar_teclado(delta)
	var peso_movimiento: float = clampf(suavizado_movimiento * delta, 0.0, 1.0)
	global_position = global_position.lerp(_posicion_objetivo, peso_movimiento)
	var peso_zoom: float = clampf(suavizado_zoom * delta, 0.0, 1.0)
	_zoom_actual = lerpf(_zoom_actual, _zoom_objetivo, peso_zoom)
	_aplicar_transformacion_camara()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_manejar_toque(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_manejar_arrastre(event as InputEventScreenDrag)
	elif event is InputEventMagnifyGesture:
		_manejar_gesto_pellizco(event as InputEventMagnifyGesture)
	elif event is InputEventMouseButton:
		_manejar_rueda_raton(event as InputEventMouseButton)


func _procesar_teclado(delta: float) -> void:
	var entrada: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		entrada.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		entrada.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		entrada.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		entrada.y += 1.0
	if entrada == Vector2.ZERO:
		return
	entrada = entrada.normalized()
	var factor_zoom: float = _zoom_actual / maxf(zoom_inicial, 1.0)
	var derecha: Vector3 = _obtener_vector_derecha_plano()
	var atras: Vector3 = _obtener_vector_atras_plano()
	var desplazamiento: Vector3 = (derecha * entrada.x + atras * entrada.y)
	_posicion_objetivo += desplazamiento * (velocidad_pan_teclado * factor_zoom * delta)
	_restringir_posicion_objetivo()


func _manejar_toque(evento: InputEventScreenTouch) -> void:
	if evento.pressed:
		_toques_activos[evento.index] = evento.position
	else:
		_toques_activos.erase(evento.index)
	if _toques_activos.size() == 2:
		_distancia_pellizco_previa = _calcular_distancia_entre_toques()
	else:
		_distancia_pellizco_previa = 0.0


func _manejar_arrastre(evento: InputEventScreenDrag) -> void:
	_toques_activos[evento.index] = evento.position
	if _toques_activos.size() == 1:
		var factor_zoom: float = _zoom_actual / maxf(zoom_inicial, 1.0)
		var derecha: Vector3 = _obtener_vector_derecha_plano()
		var atras: Vector3 = _obtener_vector_atras_plano()
		_posicion_objetivo -= derecha * (evento.relative.x * sensibilidad_arrastre * factor_zoom)
		_posicion_objetivo -= atras * (evento.relative.y * sensibilidad_arrastre * factor_zoom)
		_restringir_posicion_objetivo()
	elif _toques_activos.size() == 2:
		var distancia_actual: float = _calcular_distancia_entre_toques()
		if _distancia_pellizco_previa > 0.0:
			var delta_distancia: float = distancia_actual - _distancia_pellizco_previa
			_zoom_objetivo = clampf(
				_zoom_objetivo - delta_distancia * sensibilidad_pellizco,
				zoom_minimo,
				zoom_maximo
			)
		_distancia_pellizco_previa = distancia_actual


func _manejar_gesto_pellizco(evento: InputEventMagnifyGesture) -> void:
	if evento.factor <= 0.0:
		return
	_zoom_objetivo = clampf(_zoom_objetivo / evento.factor, zoom_minimo, zoom_maximo)


func _manejar_rueda_raton(evento: InputEventMouseButton) -> void:
	if not evento.pressed:
		return
	if evento.button_index == MOUSE_BUTTON_WHEEL_UP:
		_zoom_objetivo = clampf(_zoom_objetivo - paso_zoom_rueda, zoom_minimo, zoom_maximo)
	elif evento.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_zoom_objetivo = clampf(_zoom_objetivo + paso_zoom_rueda, zoom_minimo, zoom_maximo)


func _calcular_distancia_entre_toques() -> float:
	var valores: Array = _toques_activos.values()
	if valores.size() < 2:
		return 0.0
	var p1: Vector2 = valores[0] as Vector2
	var p2: Vector2 = valores[1] as Vector2
	return p1.distance_to(p2)


func _obtener_vector_derecha_plano() -> Vector3:
	var v: Vector3 = Vector3(global_transform.basis.x.x, 0.0, global_transform.basis.x.z)
	return v.normalized() if v.length_squared() > 0.0 else Vector3.RIGHT


func _obtener_vector_atras_plano() -> Vector3:
	var v: Vector3 = Vector3(global_transform.basis.z.x, 0.0, global_transform.basis.z.z)
	return v.normalized() if v.length_squared() > 0.0 else Vector3.BACK


func _restringir_posicion_objetivo() -> void:
	_posicion_objetivo.x = clampf(_posicion_objetivo.x, limite_mapa_min.x, limite_mapa_max.x)
	_posicion_objetivo.z = clampf(_posicion_objetivo.z, limite_mapa_min.y, limite_mapa_max.y)
	_posicion_objetivo.y = 0.0


func _aplicar_transformacion_camara() -> void:
	if _camara == null:
		return
	var angulo_rad: float = deg_to_rad(absf(angulo_inclinacion_grados))
	_camara.position = Vector3(0.0, sin(angulo_rad) * _zoom_actual, cos(angulo_rad) * _zoom_actual)
	_camara.rotation_degrees = Vector3(angulo_inclinacion_grados, 0.0, 0.0)
