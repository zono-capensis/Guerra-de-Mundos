class_name SistemaConstruccion
extends Node

## Controla colocación de edificios y trazado de murallas en 2 puntos (PC/táctil).

@export var escena_obra: PackedScene
@export var contenedor_edificios: Node3D
@export var sistema_seleccion: SistemaSeleccion

var _previsualizador: PrevisualizadorConstruccion = PrevisualizadorConstruccion.new()
var _tramo_muralla: ConstructorTramoMuralla = ConstructorTramoMuralla.new()
var _activo: bool = false
var _datos_actuales: DatosEdificio = null
var _toque_colocacion_activo: bool = false


func _ready() -> void:
	if EventBus != null:
		EventBus.modo_construccion_solicitado.connect(_iniciar_colocacion)
		EventBus.modo_construccion_cancelado.connect(cancelar_colocacion)
		EventBus.rotar_construccion_solicitada.connect(_rotar_colocacion)


func _exit_tree() -> void:
	_previsualizador.limpiar()
	_tramo_muralla.limpiar()
	if EventBus == null: return
	if EventBus.modo_construccion_solicitado.is_connected(_iniciar_colocacion): EventBus.modo_construccion_solicitado.disconnect(_iniciar_colocacion)
	if EventBus.modo_construccion_cancelado.is_connected(cancelar_colocacion): EventBus.modo_construccion_cancelado.disconnect(cancelar_colocacion)
	if EventBus.rotar_construccion_solicitada.is_connected(_rotar_colocacion): EventBus.rotar_construccion_solicitada.disconnect(_rotar_colocacion)


func esta_activo() -> bool: return _activo
func es_modo_muralla() -> bool: return _datos_actuales != null and _datos_actuales.id_edificio == "muralla"
func es_posicion_actual_valida() -> bool:
	return not _tramo_muralla.obtener_segmentos_validos().is_empty() if es_modo_muralla() else _previsualizador.es_valido()


func cancelar_colocacion() -> void:
	if not _activo: return
	_activo = false; _toque_colocacion_activo = false; _datos_actuales = null
	_previsualizador.limpiar()
	_tramo_muralla.limpiar()
	if EventBus != null: EventBus.notificar_estado_modo_construccion(false)


func _unhandled_input(event: InputEvent) -> void:
	if not _activo: return
	if event is InputEventKey:
		var tecla: InputEventKey = event as InputEventKey
		if tecla.pressed and tecla.keycode == KEY_ESCAPE:
			cancelar_colocacion(); get_viewport().set_input_as_handled()
		elif tecla.pressed and tecla.keycode == KEY_R:
			_rotar_colocacion(); get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var boton: InputEventMouseButton = event as InputEventMouseButton
		if boton.pressed and boton.button_index == MOUSE_BUTTON_RIGHT:
			cancelar_colocacion(); get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		_mover_fantasma_a_pantalla((event as InputEventMouseMotion).position)
	elif event is InputEventScreenTouch:
		_manejar_toque(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		var arrastre: InputEventScreenDrag = event as InputEventScreenDrag
		if arrastre.index == 0 and _toque_colocacion_activo:
			_mover_fantasma_a_pantalla(arrastre.position)
			get_viewport().set_input_as_handled()


func _manejar_toque(toque: InputEventScreenTouch) -> void:
	if toque.index != 0: return
	if toque.pressed:
		_toque_colocacion_activo = true
		_mover_fantasma_a_pantalla(toque.position)
	elif _toque_colocacion_activo:
		_toque_colocacion_activo = false
		var pos_suelo: Variant = _proyectar_suelo(toque.position)
		if pos_suelo != null:
			_actualizar_en_suelo(pos_suelo as Vector3)
			if es_modo_muralla():
				_manejar_confirmacion_muralla(pos_suelo as Vector3)
			else:
				_intentar_confirmar()
	get_viewport().set_input_as_handled()


func _manejar_confirmacion_muralla(pos_suelo: Vector3) -> void:
	if not _tramo_muralla.esta_fijado_inicio():
		_tramo_muralla.fijar_inicio(pos_suelo)
		return
	_tramo_muralla.actualizar_cursor(pos_suelo)
	if not _tramo_muralla.confirmar(escena_obra, _obtener_constructores_seleccionados()).is_empty():
		cancelar_colocacion()


func _iniciar_colocacion(datos: DatosEdificio) -> void:
	if datos == null: return
	_previsualizador.limpiar(); _tramo_muralla.limpiar()
	_datos_actuales = datos; _activo = true; _toque_colocacion_activo = false
	var padre: Node = contenedor_edificios if contenedor_edificios != null else get_parent()
	if es_modo_muralla(): _tramo_muralla.iniciar(padre, datos)
	else: _previsualizador.crear(padre, datos)
	_mover_fantasma_a_pantalla(get_viewport().get_visible_rect().size * 0.5)
	if EventBus != null: EventBus.notificar_estado_modo_construccion(true)


func _proyectar_suelo(posicion_pantalla: Vector2) -> Variant:
	var camara: Camera3D = get_viewport().get_camera_3d()
	if camara == null: return null
	return Plane(Vector3.UP, 0.0).intersects_ray(camara.project_ray_origin(posicion_pantalla), camara.project_ray_normal(posicion_pantalla))


func _mover_fantasma_a_pantalla(posicion_pantalla: Vector2) -> void:
	var interseccion: Variant = _proyectar_suelo(posicion_pantalla)
	if interseccion != null: _actualizar_en_suelo(interseccion as Vector3)


func _actualizar_en_suelo(pos_suelo: Vector3) -> void:
	if _datos_actuales == null: return
	if es_modo_muralla(): _tramo_muralla.actualizar_cursor(pos_suelo)
	else: _previsualizador.actualizar_posicion(pos_suelo, _tiene_recursos_actuales())


func _intentar_confirmar() -> void:
	if _datos_actuales == null or escena_obra == null: return
	if not _previsualizador.evaluar_validez(_tiene_recursos_actuales()): return
	var asent: AsentamientoNeutral = _previsualizador.obtener_asentamiento_objetivo()
	if _datos_actuales.id_edificio == "centro_urbano" and (asent == null or not asent.esta_libre()): return
	var eq_loc: int = RedLAN.obtener_jugador_local() if RedLAN != null else 0
	var pos_final: Vector3 = Vector3(asent.global_position.x, 0.0, asent.global_position.z) if asent != null else _previsualizador.obtener_posicion()
	var rot_final: float = _previsualizador.obtener_rotacion_y()
	if RedLAN != null and RedLAN.esta_en_red():
		var sync: SincronizadorPartidaLAN = SincronizadorPartidaLAN.obtener_activo(get_tree())
		if sync != null:
			var id_as: String = CatalogoRedLAN.obtener_id_entidad(get_tree().current_scene, asent) if asent != null else ""
			sync.enviar_colocacion_obra(_datos_actuales.resource_path, pos_final, rot_final, _obtener_constructores_seleccionados(), eq_loc, id_as)
			cancelar_colocacion(); return
	var costos: Dictionary = _obtener_costos_actuales()
	if ResourceManager == null or not ResourceManager.gastar_recursos(costos, eq_loc):
		_previsualizador.evaluar_validez(false); return
	var padre: Node = contenedor_edificios if contenedor_edificios != null else get_parent()
	if asent != null: asent.liberar_asentamiento()
	var es_qa_tc: bool = _datos_actuales.id_edificio == "centro_urbano" and GameState != null and GameState.modo_prueba and _datos_actuales.escena_final != null
	if es_qa_tc and padre != null:
		var tc_inst: Node3D = _datos_actuales.escena_final.instantiate() as Node3D
		if tc_inst != null:
			tc_inst.set("equipo_id", eq_loc); padre.add_child(tc_inst); tc_inst.global_position = pos_final; tc_inst.rotation.y = rot_final
			InicializadorNavegacion.solicitar_rehorneado_activo(get_tree())
		cancelar_colocacion(); return
	var obra: EdificioEnConstruccion = escena_obra.instantiate() as EdificioEnConstruccion
	if obra != null and padre != null:
		padre.add_child(obra); obra.global_position = pos_final; obra.rotation.y = rot_final; obra.configurar(_datos_actuales, eq_loc)
		if not _datos_actuales.es_granja_cultivable: InicializadorNavegacion.solicitar_rehorneado_activo(get_tree())
		var cons: Array[Node3D] = _obtener_constructores_seleccionados()
		if not cons.is_empty() and CommandBus != null: CommandBus.emitir_orden_construir(cons, obra, eq_loc)
	cancelar_colocacion()


func _rotar_colocacion() -> void:
	if not _activo: return
	if es_modo_muralla(): _tramo_muralla.rotar_90()
	else: _previsualizador.rotar_90(_tiene_recursos_actuales())


func _obtener_constructores_seleccionados() -> Array[Node3D]:
	var constructores: Array[Node3D] = []
	if sistema_seleccion == null: return constructores
	for unidad: Node3D in sistema_seleccion.obtener_unidades_seleccionadas():
		var comp: ComponenteConstructor = BuscadorEntornoRTS.buscar_componente_constructor(unidad)
		if comp != null and comp.puede_construir_actualmente(): constructores.append(unidad)
	return constructores


func _obtener_costos_actuales() -> Dictionary:
	if _datos_actuales == null: return {}
	var eq: int = RedLAN.obtener_jugador_local() if RedLAN != null else 0
	return CivilizacionManager.obtener_costo_edificio_ajustado(_datos_actuales, eq) if CivilizacionManager != null else _datos_actuales.obtener_diccionario_costos()
func _tiene_recursos_actuales() -> bool:
	return _datos_actuales != null and ResourceManager != null and ResourceManager.tiene_recursos(_obtener_costos_actuales(), RedLAN.obtener_jugador_local() if RedLAN != null else 0)
