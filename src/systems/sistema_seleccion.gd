class_name SistemaSeleccion
extends Node

## Gestiona selección individual, selección múltiple por rectángulo 2D y despacho de OrdenMover.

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
	return _unidades_seleccionadas.duplicate()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_manejar_toque(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_manejar_arrastre(event as InputEventScreenDrag)
	elif event is InputEventMouseButton:
		_manejar_boton_raton(event as InputEventMouseButton)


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


func _manejar_boton_raton(evento: InputEventMouseButton) -> void:
	if evento.button_index == MOUSE_BUTTON_RIGHT and evento.pressed:
		_intentar_orden_mover_terreno(evento.position)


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
	var resultado: Dictionary = _lanzar_rayo(posicion_pantalla)
	if resultado.is_empty():
		return
	var colisionador: Node3D = resultado.get("collider") as Node3D
	if colisionador == null:
		return
	var comp_sel: ComponenteSeleccionable = _buscar_componente_seleccionable(colisionador)
	if comp_sel != null:
		_limpiar_seleccion()
		_agregar_a_seleccion(comp_sel)
	elif colisionador is StaticBody3D and not _unidades_seleccionadas.is_empty():
		var punto_impacto: Vector3 = resultado.get("position") as Vector3
		CommandBus.emitir_orden_mover(_unidades_seleccionadas, punto_impacto)


func _intentar_orden_mover_terreno(posicion_pantalla: Vector2) -> void:
	if _unidades_seleccionadas.is_empty():
		return
	var resultado: Dictionary = _lanzar_rayo(posicion_pantalla)
	if resultado.is_empty():
		return
	var colisionador: Node3D = resultado.get("collider") as Node3D
	if colisionador is StaticBody3D and _buscar_componente_seleccionable(colisionador) == null:
		var punto_impacto: Vector3 = resultado.get("position") as Vector3
		CommandBus.emitir_orden_mover(_unidades_seleccionadas, punto_impacto)


func _seleccionar_por_rectangulo(rect: Rect2) -> void:
	var camara: Camera3D = get_viewport().get_camera_3d()
	if camara == null:
		return
	_limpiar_seleccion()
	var nodos: Array[Node] = get_tree().get_nodes_in_group(
		ComponenteSeleccionable.GRUPO_SELECCIONABLES
	)
	for nodo: Node in nodos:
		var comp: ComponenteSeleccionable = nodo as ComponenteSeleccionable
		if comp == null:
			continue
		var entidad: Node3D = comp.obtener_entidad_padre()
		if entidad == null or camara.is_position_behind(entidad.global_position):
			continue
		var pos_pies: Vector2 = camara.unproject_position(entidad.global_position)
		var pos_centro: Vector2 = camara.unproject_position(
			entidad.global_position + Vector3(0.0, 0.9, 0.0)
		)
		if rect.has_point(pos_pies) or rect.has_point(pos_centro):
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


func _lanzar_rayo(posicion_pantalla: Vector2) -> Dictionary:
	var camara: Camera3D = get_viewport().get_camera_3d()
	if camara == null:
		return {}
	var mundo: World3D = camara.get_world_3d()
	if mundo == null:
		return {}
	var origen: Vector3 = camara.project_ray_origin(posicion_pantalla)
	var destino: Vector3 = origen + camara.project_ray_normal(posicion_pantalla) * distancia_raycast
	var consulta: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origen, destino)
	return mundo.direct_space_state.intersect_ray(consulta)


func _buscar_componente_seleccionable(entidad: Node3D) -> ComponenteSeleccionable:
	for hijo: Node in entidad.get_children():
		if hijo is ComponenteSeleccionable:
			return hijo as ComponenteSeleccionable
	return null


func _construir_rectangulo(p1: Vector2, p2: Vector2) -> Rect2:
	var inicio: Vector2 = Vector2(minf(p1.x, p2.x), minf(p1.y, p2.y))
	var tamano: Vector2 = Vector2(absf(p2.x - p1.x), absf(p2.y - p1.y))
	return Rect2(inicio, tamano)
