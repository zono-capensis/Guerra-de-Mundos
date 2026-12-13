class_name SistemaDecretoTactico
extends Node

## Controla el modo puntería del Decreto Táctico y ejecuta sus efectos reales vía CommandBus.

var _activo: bool = false
var _toque_activo: bool = false
var _indicador: MeshInstance3D = null
var _posicion_objetivo: Vector3 = Vector3.ZERO


func _ready() -> void:
	if EventBus != null:
		EventBus.modo_decreto_solicitado.connect(_iniciar_punteria)
		EventBus.modo_decreto_cancelado.connect(cancelar_punteria)
	if CommandBus != null:
		CommandBus.orden_decreto_tactico_emitida.connect(_ejecutar_orden_decreto)


func _exit_tree() -> void:
	_limpiar_indicador()
	if EventBus != null:
		if EventBus.modo_decreto_solicitado.is_connected(_iniciar_punteria):
			EventBus.modo_decreto_solicitado.disconnect(_iniciar_punteria)
		if EventBus.modo_decreto_cancelado.is_connected(cancelar_punteria):
			EventBus.modo_decreto_cancelado.disconnect(cancelar_punteria)
	if CommandBus != null and CommandBus.orden_decreto_tactico_emitida.is_connected(_ejecutar_orden_decreto):
		CommandBus.orden_decreto_tactico_emitida.disconnect(_ejecutar_orden_decreto)


func esta_activo() -> bool:
	return _activo


func cancelar_punteria() -> void:
	if not _activo:
		return
	_activo = false
	_toque_activo = false
	_limpiar_indicador()
	if EventBus != null:
		EventBus.notificar_estado_modo_decreto(false)


func _unhandled_input(event: InputEvent) -> void:
	if not _activo:
		return
	if event is InputEventKey:
		var tecla: InputEventKey = event as InputEventKey
		if tecla.pressed and tecla.keycode == KEY_ESCAPE:
			cancelar_punteria()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var boton: InputEventMouseButton = event as InputEventMouseButton
		if boton.pressed and boton.button_index == MOUSE_BUTTON_RIGHT:
			cancelar_punteria()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		_actualizar_indicador_en_pantalla((event as InputEventMouseMotion).position)
	elif event is InputEventScreenTouch:
		var toque: InputEventScreenTouch = event as InputEventScreenTouch
		if toque.index == 0:
			if toque.pressed:
				_toque_activo = true
				_actualizar_indicador_en_pantalla(toque.position)
			elif _toque_activo:
				_toque_activo = false
				if _actualizar_indicador_en_pantalla(toque.position):
					_confirmar_decreto()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if drag.index == 0 and _toque_activo:
			_actualizar_indicador_en_pantalla(drag.position)
			get_viewport().set_input_as_handled()


func _iniciar_punteria() -> void:
	if EdadManager == null or EdadManager.decreto_activo_disponible == null:
		return
	if EventBus != null:
		EventBus.notificar_modo_construccion_cancelado()
	_activo = true
	_toque_activo = false
	_limpiar_indicador()
	_indicador = EfectosDecretoTactico.crear_aro_punteria(get_parent(), EdadManager.decreto_activo_disponible.radio_efecto)
	_actualizar_indicador_en_pantalla(get_viewport().get_visible_rect().size * 0.5)
	if EventBus != null:
		EventBus.notificar_estado_modo_decreto(true)


func _confirmar_decreto() -> void:
	if EdadManager == null or EdadManager.decreto_activo_disponible == null or CommandBus == null:
		cancelar_punteria()
		return
	var patrocinador: DatosPatrocinador = EdadManager.decreto_activo_disponible
	var punto: Vector3 = _posicion_objetivo
	cancelar_punteria()
	CommandBus.emitir_orden_decreto_tactico(patrocinador, punto, 0)


func _ejecutar_orden_decreto(orden: OrdenDecretoTactico) -> void:
	if orden == null or orden.patrocinador == null:
		return
	var p: DatosPatrocinador = orden.patrocinador
	match p.tipo_decreto:
		DatosPatrocinador.TipoDecreto.LLUVIA_FLECHAS_AREA:
			_aplicar_dano_area(orden.posicion_objetivo, p.radio_efecto, p.valor_efecto, orden.equipo_id)
			EfectosDecretoTactico.mostrar_destello(self, orden.posicion_objetivo, p.radio_efecto, Color(1.0, 0.35, 0.1, 0.65))
		DatosPatrocinador.TipoDecreto.REFUERZO_TROPAS:
			_invocar_refuerzos(p.escena_refuerzo, orden.posicion_objetivo, orden.equipo_id)
			EfectosDecretoTactico.mostrar_destello(self, orden.posicion_objetivo, p.radio_efecto, Color(0.28, 0.65, 1.0, 0.6))
		DatosPatrocinador.TipoDecreto.BENDICION_RECURSOS:
			if ResourceManager != null:
				ResourceManager.agregar_recurso(ResourceManager.TipoRecurso.COMIDA, 150)
				ResourceManager.agregar_recurso(ResourceManager.TipoRecurso.MADERA, 150)
				ResourceManager.agregar_recurso(ResourceManager.TipoRecurso.ORO, 100)
			EfectosDecretoTactico.mostrar_destello(self, orden.posicion_objetivo, p.radio_efecto, Color(1.0, 0.85, 0.25, 0.65))
	if orden.equipo_id == 0 and EdadManager != null:
		EdadManager.consumir_decreto()


func _aplicar_dano_area(centro: Vector3, radio: float, dano: float, equipo_emisor: int) -> void:
	for nodo: Node in get_tree().get_nodes_in_group(ComponenteSalud.GRUPO_CON_SALUD):
		var entidad: Node3D = nodo as Node3D
		if entidad == null or entidad.is_queued_for_deletion():
			continue
		var eq: int = BuscadorEntornoRTS.obtener_equipo(entidad)
		if eq < 0 or eq == equipo_emisor:
			continue
		if BuscadorEntornoRTS.distancia_horizontal(centro, entidad.global_position) <= radio:
			var salud: ComponenteSalud = BuscadorEntornoRTS.buscar_componente_salud(entidad)
			if salud != null:
				salud.recibir_dano(dano)


func _invocar_refuerzos(escena: PackedScene, centro: Vector3, equipo: int) -> void:
	if escena == null:
		return
	var contenedor: Node = get_tree().get_first_node_in_group("contenedor_unidades")
	if contenedor == null:
		contenedor = get_parent()
	var mapa_nav: RID = (get_parent() as Node3D).get_world_3d().navigation_map if get_parent() is Node3D else RID()
	for i: int in range(3):
		var unidad: Node3D = escena.instantiate() as Node3D
		if unidad == null:
			continue
		unidad.set("equipo_id", equipo)
		if equipo == 0 and ResourceManager != null and not ResourceManager.hay_espacio_poblacion(1):
			if unidad.has_method("marcar_poblacion_ya_registrada"):
				unidad.call("marcar_poblacion_ya_registrada", 0)
		contenedor.add_child(unidad)
		unidad.global_position = BuscadorEntornoRTS.calcular_punto_perimetro(centro + Vector3.RIGHT, centro, 1.8, i + 1, mapa_nav)


func _actualizar_indicador_en_pantalla(pos_pantalla: Vector2) -> bool:
	var camara: Camera3D = get_viewport().get_camera_3d()
	if camara == null or not is_instance_valid(_indicador):
		return false
	var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(camara.project_ray_origin(pos_pantalla), camara.project_ray_normal(pos_pantalla))
	if hit == null:
		return false
	_posicion_objetivo = hit as Vector3
	_posicion_objetivo.y = 0.0
	_indicador.global_position = Vector3(_posicion_objetivo.x, 0.08, _posicion_objetivo.z)
	return true


func _limpiar_indicador() -> void:
	if is_instance_valid(_indicador):
		_indicador.queue_free()
	_indicador = null
