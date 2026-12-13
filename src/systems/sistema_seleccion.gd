class_name SistemaSeleccion
extends Node

## Selección (clic izquierdo / rectángulo), filtro por tipo y órdenes contextuales (clic derecho / táctil).

const GRUPO_SELECCION: StringName = &"sistema_seleccion_activo"
const UMBRAL_TOQUE_LARGO_MS: int = 320

@export var umbral_arrastre_px: float = 12.0
@export var distancia_raycast: float = 500.0
@export var vista_rectangulo: RectanguloSeleccion

var _unidades_seleccionadas: Array[Node3D] = []
var _toques_activos: Dictionary = {}
var _toque_primario_activo: bool = false; var _arrastrando_rectangulo: bool = false
var _cancelado_multitouch: bool = false; var _bloqueado_por_construccion: bool = false
var _bloqueado_por_decreto: bool = false; var _es_toque_raton: bool = false
var _tiempo_inicio_ms: int = 0
var _inicio_toque: Vector2 = Vector2.ZERO; var _actual_toque: Vector2 = Vector2.ZERO

func _ready() -> void:
	add_to_group(GRUPO_SELECCION)
	if EventBus != null:
		EventBus.estado_modo_construccion_cambiado.connect(_al_cambiar_modo_construccion)
		EventBus.estado_modo_decreto_cambiado.connect(_al_cambiar_modo_decreto)
		EventBus.unidad_deseleccionada.connect(_al_deseleccionar_externo)

func _exit_tree() -> void:
	if EventBus == null: return
	for par: Array in [[EventBus.estado_modo_construccion_cambiado, _al_cambiar_modo_construccion], [EventBus.estado_modo_decreto_cambiado, _al_cambiar_modo_decreto], [EventBus.unidad_deseleccionada, _al_deseleccionar_externo]]:
		if (par[0] as Signal).is_connected(par[1] as Callable): (par[0] as Signal).disconnect(par[1] as Callable)

func obtener_unidades_seleccionadas() -> Array[Node3D]:
	_depurar_seleccion_invalida()
	return _unidades_seleccionadas.duplicate()

func seleccionar_entidad_unica(entidad: Node3D) -> void:
	if entidad == null or not is_instance_valid(entidad): return
	var comp: ComponenteSeleccionable = BuscadorEntornoRTS.buscar_componente_seleccionable(entidad)
	if comp == null: return
	_limpiar_seleccion(); _agregar_a_seleccion(comp); _notificar_cambio_seleccion()

func seleccionar_lista(entidades: Array[Node3D]) -> void:
	_limpiar_seleccion()
	var eq_loc: int = RedLAN.obtener_jugador_local() if RedLAN != null else 0
	for ent: Node3D in entidades:
		if not is_instance_valid(ent): continue
		var comp: ComponenteSeleccionable = BuscadorEntornoRTS.buscar_componente_seleccionable(ent)
		if comp != null and BuscadorEntornoRTS.obtener_equipo(ent) == eq_loc: _agregar_a_seleccion(comp)
	_notificar_cambio_seleccion()

func filtrar_por_tipo(clave_tipo: String) -> void:
	_depurar_seleccion_invalida()
	var conservados: Array[Node3D] = []
	for ent: Node3D in _unidades_seleccionadas:
		if CatalogoUIAoM.obtener_clave_tipo_agrupacion(ent) == clave_tipo: conservados.append(ent)
		else:
			var comp: ComponenteSeleccionable = BuscadorEntornoRTS.buscar_componente_seleccionable(ent)
			if comp != null: comp.deseleccionar()
	_unidades_seleccionadas = conservados
	if EventBus != null:
		if conservados.is_empty(): EventBus.notificar_seleccion_limpiada()
		else: EventBus.notificar_unidad_seleccionada(conservados[0]); _notificar_cambio_seleccion()

func _unhandled_input(event: InputEvent) -> void:
	if _bloqueado_por_construccion or _bloqueado_por_decreto: return
	if event is InputEventScreenTouch: _manejar_toque(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag: _manejar_arrastre(event as InputEventScreenDrag)
	elif event is InputEventMouseButton:
		var boton: InputEventMouseButton = event as InputEventMouseButton
		if boton.button_index == MOUSE_BUTTON_RIGHT and boton.pressed: _procesar_accion_contextual(boton.position)

func _al_cambiar_modo_construccion(activo: bool) -> void:
	_bloqueado_por_construccion = activo; if activo: _reiniciar_gesto_seleccion()

func _al_cambiar_modo_decreto(activo: bool) -> void:
	_bloqueado_por_decreto = activo; if activo: _reiniciar_gesto_seleccion()

func _reiniciar_gesto_seleccion() -> void:
	_toque_primario_activo = false; _arrastrando_rectangulo = false; _toques_activos.clear()
	if vista_rectangulo != null: vista_rectangulo.ocultar_rectangulo()

func _manejar_toque(evento: InputEventScreenTouch) -> void:
	if evento.pressed:
		_toques_activos[evento.index] = evento.position
		if evento.index > 0: _cancelar_gesto_por_multitouch(); return
		if _toques_activos.size() == 1:
			_toque_primario_activo = true; _arrastrando_rectangulo = false; _cancelado_multitouch = false
			_es_toque_raton = evento.device == InputEvent.DEVICE_ID_EMULATION
			_tiempo_inicio_ms = Time.get_ticks_msec(); _inicio_toque = evento.position; _actual_toque = evento.position
	else:
		_toques_activos.erase(evento.index)
		if evento.index == 0 and _toque_primario_activo: _finalizar_toque_primario(evento.position)
		if _toques_activos.is_empty(): _cancelado_multitouch = false

func _manejar_arrastre(evento: InputEventScreenDrag) -> void:
	if evento.index != 0 or not _toque_primario_activo or _cancelado_multitouch: return
	_actual_toque = evento.position
	if not _arrastrando_rectangulo and _inicio_toque.distance_to(_actual_toque) >= umbral_arrastre_px: _arrastrando_rectangulo = true
	if _arrastrando_rectangulo and vista_rectangulo != null: vista_rectangulo.mostrar_rectangulo(_construir_rectangulo(_inicio_toque, _actual_toque))

func _finalizar_toque_primario(posicion_final: Vector2) -> void:
	_toque_primario_activo = false
	if vista_rectangulo != null: vista_rectangulo.ocultar_rectangulo()
	if _cancelado_multitouch: _arrastrando_rectangulo = false; return
	if _arrastrando_rectangulo:
		_arrastrando_rectangulo = false; _seleccionar_por_rectangulo(_construir_rectangulo(_inicio_toque, posicion_final)); return
	var duracion_ms: int = Time.get_ticks_msec() - _tiempo_inicio_ms
	if not _es_toque_raton and duracion_ms >= UMBRAL_TOQUE_LARGO_MS and not _unidades_seleccionadas.is_empty(): _procesar_accion_contextual(posicion_final)
	else: _procesar_seleccion_izquierda(posicion_final, not _es_toque_raton)

func _cancelar_gesto_por_multitouch() -> void:
	_cancelado_multitouch = true; _arrastrando_rectangulo = false
	if vista_rectangulo != null: vista_rectangulo.ocultar_rectangulo()

func _procesar_seleccion_izquierda(posicion_pantalla: Vector2, es_tactil_real: bool) -> void:
	_depurar_seleccion_invalida()
	var resultado: Dictionary = DespachadorContextual.lanzar_rayo(get_viewport(), posicion_pantalla, distancia_raycast)
	var colisionador: Node3D = resultado.get("collider") as Node3D
	if colisionador == null: _limpiar_seleccion(); return
	var comp_sel: ComponenteSeleccionable = BuscadorEntornoRTS.buscar_componente_seleccionable(colisionador)
	var eq_loc: int = RedLAN.obtener_jugador_local() if RedLAN != null else 0
	if comp_sel != null and BuscadorEntornoRTS.obtener_equipo(colisionador) == eq_loc:
		_limpiar_seleccion(); _agregar_a_seleccion(comp_sel); _notificar_cambio_seleccion(); return
	if es_tactil_real and not _unidades_seleccionadas.is_empty() and DespachadorContextual.despachar_sobre_objetivo(_unidades_seleccionadas, colisionador): return
	if BuscadorEntornoRTS.buscar_componente_recurso(colisionador) != null:
		_limpiar_seleccion()
		if EventBus != null: EventBus.notificar_unidad_seleccionada(colisionador)
		return
	_limpiar_seleccion()

func _procesar_accion_contextual(posicion_pantalla: Vector2) -> void:
	_depurar_seleccion_invalida()
	if _unidades_seleccionadas.is_empty(): return
	var resultado: Dictionary = DespachadorContextual.lanzar_rayo(get_viewport(), posicion_pantalla, distancia_raycast)
	var colisionador: Node3D = resultado.get("collider") as Node3D
	if colisionador == null or DespachadorContextual.despachar_sobre_objetivo(_unidades_seleccionadas, colisionador): return
	if colisionador is StaticBody3D and BuscadorEntornoRTS.buscar_componente_seleccionable(colisionador) == null:
		CommandBus.emitir_orden_mover(_unidades_seleccionadas, resultado.get("position") as Vector3)

func _seleccionar_por_rectangulo(rect: Rect2) -> void:
	_limpiar_seleccion()
	var camara: Camera3D = get_viewport().get_camera_3d()
	for comp: ComponenteSeleccionable in DespachadorContextual.recolectar_en_rectangulo(get_tree(), camara, rect): _agregar_a_seleccion(comp)
	_notificar_cambio_seleccion()

func _notificar_cambio_seleccion() -> void:
	if EventBus != null: EventBus.notificar_seleccion_actualizada(_unidades_seleccionadas.duplicate())

func _limpiar_seleccion() -> void:
	_unidades_seleccionadas.clear()
	if EventBus != null: EventBus.notificar_seleccion_limpiada()

func _agregar_a_seleccion(comp: ComponenteSeleccionable) -> void:
	var entidad: Node3D = comp.obtener_entidad_padre()
	if entidad == null: return
	comp.seleccionar()
	if not _unidades_seleccionadas.has(entidad): _unidades_seleccionadas.append(entidad)

func _al_deseleccionar_externo(entidad: Node3D) -> void:
	var validos: Array[Node3D] = []
	for item: Variant in _unidades_seleccionadas:
		if is_instance_valid(item) and item != entidad:
			var nodo: Node3D = item as Node3D
			if nodo != null and not nodo.is_queued_for_deletion(): validos.append(nodo)
	_unidades_seleccionadas = validos

func _depurar_seleccion_invalida() -> void:
	var validos: Array[Node3D] = []
	for item: Variant in _unidades_seleccionadas:
		if is_instance_valid(item):
			var nodo: Node3D = item as Node3D
			if nodo != null and not nodo.is_queued_for_deletion(): validos.append(nodo)
	_unidades_seleccionadas = validos

func _construir_rectangulo(p1: Vector2, p2: Vector2) -> Rect2:
	return Rect2(Vector2(minf(p1.x, p2.x), minf(p1.y, p2.y)), Vector2(absf(p2.x - p1.x), absf(p2.y - p1.y)))
