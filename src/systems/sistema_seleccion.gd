class_name SistemaSeleccion
extends Node

## Gestiona selección individual/múltiple por rectángulo 2D y despacho de OrdenMover / OrdenRecolectar.

@export var umbral_arrastre_px: float = 12.0
@export var distancia_raycast: float = 500.0
@export var vista_rectangulo: RectanguloSeleccion

var _unidades_seleccionadas: Array[Node3D] = []
var _toques_activos: Dictionary = {}
var _toque_primario_activo: bool = false
var _arrastrando_rectangulo: bool = false
var _cancelado_multitouch: bool = false
var _inicio_toque: Vector2 = Vector2.ZERO
var _actual_toque: Vector2 = Vector2.ZERO


func obtener_unidades_seleccionadas() -> Array[Node3D]:
	_depurar_seleccion_invalida()
	return _unidades_seleccionadas.duplicate()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_manejar_toque(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_manejar_arrastre(event as InputEventScreenDrag)
	elif event is InputEventMouseButton:
		var boton: InputEventMouseButton = event as InputEventMouseButton
		if boton.button_index == MOUSE_BUTTON_RIGHT and boton.pressed:
			_procesar_accion_contextual(boton.position)


func _manejar_toque(evento: InputEventScreenTouch) -> void:
	if evento.pressed:
		_toques_activos[evento.index] = evento.position
		if evento.index > 0:
			_cancelar_gesto_por_multitouch()
			return
		if _toques_activos.size() == 1:
			_toque_primario_activo = true
			_arrastrando_rectangulo = false
			_cancelado_multitouch = false
			_inicio_toque = evento.position
			_actual_toque = evento.position
	else:
		_toques_activos.erase(evento.index)
		if evento.index == 0 and _toque_primario_activo:
			_finalizar_toque_primario(evento.position)
		if _toques_activos.is_empty():
			_cancelado_multitouch = false


func _manejar_arrastre(evento: InputEventScreenDrag) -> void:
	if evento.index != 0 or not _toque_primario_activo or _cancelado_multitouch:
		return
	_actual_toque = evento.position
	if not _arrastrando_rectangulo and _inicio_toque.distance_to(_actual_toque) >= umbral_arrastre_px:
		_arrastrando_rectangulo = true
	if _arrastrando_rectangulo and vista_rectangulo != null:
		vista_rectangulo.mostrar_rectangulo(_construir_rectangulo(_inicio_toque, _actual_toque))


func _finalizar_toque_primario(posicion_final: Vector2) -> void:
	_toque_primario_activo = false
	if vista_rectangulo != null:
		vista_rectangulo.ocultar_rectangulo()
	if _cancelado_multitouch:
		_arrastrando_rectangulo = false
		return
	if _arrastrando_rectangulo:
		_arrastrando_rectangulo = false
		_seleccionar_por_rectangulo(_construir_rectangulo(_inicio_toque, posicion_final))
	else:
		_procesar_toque_corto(posicion_final)


func _cancelar_gesto_por_multitouch() -> void:
	_cancelado_multitouch = true
	_arrastrando_rectangulo = false
	if vista_rectangulo != null:
		vista_rectangulo.ocultar_rectangulo()


func _procesar_toque_corto(posicion_pantalla: Vector2) -> void:
	_depurar_seleccion_invalida()
	var resultado: Dictionary = _lanzar_rayo(posicion_pantalla)
	if resultado.is_empty():
		return
	var colisionador: Node3D = resultado.get("collider") as Node3D
	if colisionador == null:
		return
	if BuscadorEntornoRTS.buscar_componente_recurso(colisionador) != null and not _unidades_seleccionadas.is_empty():
		CommandBus.emitir_orden_recolectar(_unidades_seleccionadas, colisionador)
		return
	var comp_sel: ComponenteSeleccionable = _buscar_componente_seleccionable(colisionador)
	if comp_sel != null:
		_limpiar_seleccion()
		_agregar_a_seleccion(comp_sel)
	elif colisionador is StaticBody3D and not _unidades_seleccionadas.is_empty():
		CommandBus.emitir_orden_mover(_unidades_seleccionadas, resultado.get("position") as Vector3)


func _procesar_accion_contextual(posicion_pantalla: Vector2) -> void:
	_depurar_seleccion_invalida()
	if _unidades_seleccionadas.is_empty():
		return
	var resultado: Dictionary = _lanzar_rayo(posicion_pantalla)
	if resultado.is_empty():
		return
	var colisionador: Node3D = resultado.get("collider") as Node3D
	if colisionador == null:
		return
	if BuscadorEntornoRTS.buscar_componente_recurso(colisionador) != null:
		CommandBus.emitir_orden_recolectar(_unidades_seleccionadas, colisionador)
	elif colisionador is StaticBody3D and _buscar_componente_seleccionable(colisionador) == null:
		CommandBus.emitir_orden_mover(_unidades_seleccionadas, resultado.get("position") as Vector3)


func _seleccionar_por_rectangulo(rect: Rect2) -> void:
	var camara: Camera3D = get_viewport().get_camera_3d()
	if camara == null:
		return
	_limpiar_seleccion()
	for nodo: Node in get_tree().get_nodes_in_group(ComponenteSeleccionable.GRUPO_SELECCIONABLES):
		var comp: ComponenteSeleccionable = nodo as ComponenteSeleccionable
		var entidad: Node3D = comp.obtener_entidad_padre() if comp != null else null
		if entidad == null or camara.is_position_behind(entidad.global_position):
			continue
		var pies: Vector2 = camara.unproject_position(entidad.global_position)
		var centro: Vector2 = camara.unproject_position(entidad.global_position + Vector3(0.0, 0.9, 0.0))
		if rect.has_point(pies) or rect.has_point(centro):
			_agregar_a_seleccion(comp)


func _limpiar_seleccion() -> void:
	_unidades_seleccionadas.clear()
	if EventBus != null:
		EventBus.notificar_seleccion_limpiada()


func _agregar_a_seleccion(comp: ComponenteSeleccionable) -> void:
	var entidad: Node3D = comp.obtener_entidad_padre()
	if entidad == null:
		return
	comp.seleccionar()
	if not _unidades_seleccionadas.has(entidad):
		_unidades_seleccionadas.append(entidad)


func _depurar_seleccion_invalida() -> void:
	var validas: Array[Node3D] = []
	for entidad: Node3D in _unidades_seleccionadas:
		if is_instance_valid(entidad):
			validas.append(entidad)
	_unidades_seleccionadas = validas


func _lanzar_rayo(posicion_pantalla: Vector2) -> Dictionary:
	var camara: Camera3D = get_viewport().get_camera_3d()
	var mundo: World3D = camara.get_world_3d() if camara != null else null
	if mundo == null:
		return {}
	var origen: Vector3 = camara.project_ray_origin(posicion_pantalla)
	var destino: Vector3 = origen + camara.project_ray_normal(posicion_pantalla) * distancia_raycast
	return mundo.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origen, destino))


func _buscar_componente_seleccionable(entidad: Node3D) -> ComponenteSeleccionable:
	for hijo: Node in entidad.get_children():
		if hijo is ComponenteSeleccionable:
			return hijo as ComponenteSeleccionable
	return null


func _construir_rectangulo(p1: Vector2, p2: Vector2) -> Rect2:
	return Rect2(Vector2(minf(p1.x, p2.x), minf(p1.y, p2.y)), Vector2(absf(p2.x - p1.x), absf(p2.y - p1.y)))
