class_name CamaraRTS
extends Node3D

## Cámara elevada diagonal estilo Age of Mythology (45° yaw) con pan por ratón/táctil y visor de minimapa.

const GRUPO_CAMARA_RTS: StringName = &"camara_rts_activa"

@export_group("Movimiento")
@export var habilitar_pan_bordes: bool = true
@export var margen_borde_px: float = 28.0
@export var velocidad_pan_bordes: float = 26.0
@export var sensibilidad_arrastre: float = 0.04
@export var suavizado_movimiento: float = 12.0
@export var limite_mapa_min: Vector2 = Vector2(-125.0, -125.0)
@export var limite_mapa_max: Vector2 = Vector2(125.0, 125.0)

@export_group("Zoom y Perspectiva")
@export var zoom_inicial: float = 22.0
@export var zoom_minimo: float = 10.0
@export var zoom_maximo: float = 48.0
@export var paso_zoom_rueda: float = 2.8
@export var sensibilidad_pellizco: float = 0.03
@export var suavizado_zoom: float = 10.0
@export var angulo_rumbo_grados: float = 45.0
@export var angulo_inclinacion_grados: float = -50.0

@onready var _camara: Camera3D = $Camera3D as Camera3D

var _posicion_objetivo: Vector3 = Vector3.ZERO
var _zoom_objetivo: float = 22.0
var _zoom_actual: float = 22.0
var _arrastrando_boton_central: bool = false
var _cursor_en_ventana: bool = true
var _raton_detectado: bool = false
var _toques_activos: Dictionary = {}
var _centro_dos_dedos_previo: Vector2 = Vector2.ZERO
var _distancia_pellizco_previa: float = 0.0

func _ready() -> void:
	add_to_group(GRUPO_CAMARA_RTS)
	rotation = Vector3(0.0, deg_to_rad(angulo_rumbo_grados), 0.0)
	_posicion_objetivo = Vector3(global_position.x, 0.0, global_position.z)
	_restringir_posicion_objetivo()
	global_position = _posicion_objetivo
	_zoom_objetivo = clampf(zoom_inicial, zoom_minimo, zoom_maximo)
	_zoom_actual = _zoom_objetivo
	_aplicar_transformacion_camara()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_ENTER: _cursor_en_ventana = true
	elif what == NOTIFICATION_WM_MOUSE_EXIT: _cursor_en_ventana = false

func _process(delta: float) -> void:
	_procesar_bordes_pantalla(delta)
	global_position = global_position.lerp(_posicion_objetivo, clampf(suavizado_movimiento * delta, 0.0, 1.0))
	_zoom_actual = lerpf(_zoom_actual, _zoom_objetivo, clampf(suavizado_zoom * delta, 0.0, 1.0))
	_aplicar_transformacion_camara()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch: _manejar_toque(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag: _manejar_arrastre_tactil(event as InputEventScreenDrag)
	elif event is InputEventMagnifyGesture: _manejar_gesto_pellizco(event as InputEventMagnifyGesture)
	elif event is InputEventMouseButton: _manejar_boton_raton(event as InputEventMouseButton)
	elif event is InputEventMouseMotion: _manejar_movimiento_raton(event as InputEventMouseMotion)

func enfocar_posicion(posicion_mundo: Vector3) -> void:
	_posicion_objetivo = Vector3(posicion_mundo.x, 0.0, posicion_mundo.z)
	_restringir_posicion_objetivo()
	global_position = _posicion_objetivo

func obtener_centro_terreno() -> Vector3:
	return Vector3(global_position.x, 0.0, global_position.z)

func obtener_esquinas_visor_terreno() -> PackedVector3Array:
	var resultado: PackedVector3Array = PackedVector3Array()
	var vp: Viewport = get_viewport()
	if _camara == null or vp == null: return resultado
	var tam: Vector2 = vp.get_visible_rect().size
	var plano: Plane = Plane(Vector3.UP, 0.0)
	for esquina: Vector2 in [Vector2.ZERO, Vector2(tam.x, 0.0), tam, Vector2(0.0, tam.y)]:
		var hit: Variant = plano.intersects_ray(_camara.project_ray_origin(esquina), _camara.project_ray_normal(esquina))
		if hit != null: resultado.append(hit as Vector3)
	return resultado

func _procesar_bordes_pantalla(delta: float) -> void:
	if not habilitar_pan_bordes or not _raton_detectado or not _cursor_en_ventana or _arrastrando_boton_central or not _toques_activos.is_empty() or OS.has_feature("mobile"):
		return
	var viewport: Viewport = get_viewport()
	if viewport == null: return
	var rect: Rect2 = viewport.get_visible_rect()
	var pos: Vector2 = viewport.get_mouse_position()
	if not rect.has_point(pos): return
	var entrada: Vector2 = Vector2(
		(-1.0 if pos.x <= margen_borde_px else (1.0 if pos.x >= rect.size.x - margen_borde_px else 0.0)),
		(-1.0 if pos.y <= margen_borde_px else (1.0 if pos.y >= rect.size.y - margen_borde_px else 0.0))
	)
	if entrada == Vector2.ZERO: return
	var factor_zoom: float = _zoom_actual / maxf(zoom_inicial, 1.0)
	var dir: Vector2 = entrada.normalized()
	_posicion_objetivo += (_vector_derecha() * dir.x - _vector_adelante() * dir.y) * (velocidad_pan_bordes * factor_zoom * delta)
	_restringir_posicion_objetivo()

func _manejar_toque(evento: InputEventScreenTouch) -> void:
	if evento.pressed: _toques_activos[evento.index] = evento.position
	else: _toques_activos.erase(evento.index)
	if _toques_activos.size() == 2:
		_centro_dos_dedos_previo = _calcular_centro_dos_toques()
		_distancia_pellizco_previa = _calcular_distancia_dos_toques()
	else:
		_distancia_pellizco_previa = 0.0

func _manejar_arrastre_tactil(evento: InputEventScreenDrag) -> void:
	_toques_activos[evento.index] = evento.position
	if _toques_activos.size() == 2:
		var centro_actual: Vector2 = _calcular_centro_dos_toques()
		var distancia_actual: float = _calcular_distancia_dos_toques()
		if _distancia_pellizco_previa > 0.0:
			_aplicar_pan_pantalla(centro_actual - _centro_dos_dedos_previo)
			_zoom_objetivo = clampf(_zoom_objetivo - (distancia_actual - _distancia_pellizco_previa) * sensibilidad_pellizco, zoom_minimo, zoom_maximo)
		_centro_dos_dedos_previo = centro_actual
		_distancia_pellizco_previa = distancia_actual
	elif evento.index == 1:
		_aplicar_pan_pantalla(evento.relative)

func _manejar_gesto_pellizco(evento: InputEventMagnifyGesture) -> void:
	if evento.factor > 0.0:
		_zoom_objetivo = clampf(_zoom_objetivo / evento.factor, zoom_minimo, zoom_maximo)

func _manejar_boton_raton(evento: InputEventMouseButton) -> void:
	_raton_detectado = true
	if evento.button_index == MOUSE_BUTTON_MIDDLE:
		_arrastrando_boton_central = evento.pressed
		return
	if not evento.pressed: return
	if evento.button_index == MOUSE_BUTTON_WHEEL_UP:
		_zoom_objetivo = clampf(_zoom_objetivo - paso_zoom_rueda, zoom_minimo, zoom_maximo)
	elif evento.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_zoom_objetivo = clampf(_zoom_objetivo + paso_zoom_rueda, zoom_minimo, zoom_maximo)

func _manejar_movimiento_raton(evento: InputEventMouseMotion) -> void:
	_raton_detectado = true
	_cursor_en_ventana = true
	if _arrastrando_boton_central:
		_aplicar_pan_pantalla(evento.relative)

func _aplicar_pan_pantalla(delta_pantalla: Vector2) -> void:
	var factor_zoom: float = _zoom_actual / maxf(zoom_inicial, 1.0)
	_posicion_objetivo -= _vector_derecha() * (delta_pantalla.x * sensibilidad_arrastre * factor_zoom)
	_posicion_objetivo += _vector_adelante() * (delta_pantalla.y * sensibilidad_arrastre * factor_zoom)
	_restringir_posicion_objetivo()

func _calcular_centro_dos_toques() -> Vector2:
	var valores: Array = _toques_activos.values()
	return ((valores[0] as Vector2) + (valores[1] as Vector2)) * 0.5 if valores.size() >= 2 else Vector2.ZERO

func _calcular_distancia_dos_toques() -> float:
	var valores: Array = _toques_activos.values()
	return (valores[0] as Vector2).distance_to(valores[1] as Vector2) if valores.size() >= 2 else 0.0

func _vector_derecha() -> Vector3:
	var base: Basis = _camara.global_transform.basis if _camara != null else global_transform.basis
	var v: Vector3 = Vector3(base.x.x, 0.0, base.x.z)
	return v.normalized() if v.length_squared() > 0.0 else Vector3.RIGHT

func _vector_adelante() -> Vector3:
	var base: Basis = _camara.global_transform.basis if _camara != null else global_transform.basis
	var v: Vector3 = Vector3(-base.z.x, 0.0, -base.z.z)
	return v.normalized() if v.length_squared() > 0.0 else Vector3.FORWARD

func _restringir_posicion_objetivo() -> void:
	_posicion_objetivo.x = clampf(_posicion_objetivo.x, limite_mapa_min.x, limite_mapa_max.x)
	_posicion_objetivo.z = clampf(_posicion_objetivo.z, limite_mapa_min.y, limite_mapa_max.y)
	_posicion_objetivo.y = 0.0

func _aplicar_transformacion_camara() -> void:
	if _camara == null: return
	var angulo_rad: float = deg_to_rad(absf(angulo_inclinacion_grados))
	_camara.position = Vector3(0.0, sin(angulo_rad) * _zoom_actual, cos(angulo_rad) * _zoom_actual)
	_camara.rotation_degrees = Vector3(angulo_inclinacion_grados, 0.0, 0.0)
