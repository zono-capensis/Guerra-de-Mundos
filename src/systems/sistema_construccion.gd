class_name SistemaConstruccion
extends Node

## Controla el modo de colocación de edificios (PC/táctil), descuenta costos e instancia obras.

@export var escena_obra: PackedScene
@export var contenedor_edificios: Node3D
@export var sistema_seleccion: SistemaSeleccion

var _previsualizador: PrevisualizadorConstruccion = PrevisualizadorConstruccion.new()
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
	if EventBus != null:
		if EventBus.modo_construccion_solicitado.is_connected(_iniciar_colocacion):
			EventBus.modo_construccion_solicitado.disconnect(_iniciar_colocacion)
		if EventBus.modo_construccion_cancelado.is_connected(cancelar_colocacion):
			EventBus.modo_construccion_cancelado.disconnect(cancelar_colocacion)
		if EventBus.rotar_construccion_solicitada.is_connected(_rotar_colocacion):
			EventBus.rotar_construccion_solicitada.disconnect(_rotar_colocacion)


func esta_activo() -> bool:
	return _activo


func es_posicion_actual_valida() -> bool:
	return _previsualizador.es_valido()


func cancelar_colocacion() -> void:
	if not _activo:
		return
	_activo = false
	_toque_colocacion_activo = false
	_datos_actuales = null
	_previsualizador.limpiar()
	if EventBus != null:
		EventBus.notificar_estado_modo_construccion(false)


func _unhandled_input(event: InputEvent) -> void:
	if not _activo:
		return
	if event is InputEventKey:
		var tecla: InputEventKey = event as InputEventKey
		if tecla.pressed and tecla.keycode == KEY_ESCAPE:
			cancelar_colocacion()
			get_viewport().set_input_as_handled()
		elif tecla.pressed and tecla.keycode == KEY_R:
			_rotar_colocacion()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var boton: InputEventMouseButton = event as InputEventMouseButton
		if boton.pressed and boton.button_index == MOUSE_BUTTON_RIGHT:
			cancelar_colocacion()
			get_viewport().set_input_as_handled()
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
	if toque.index != 0:
		return
	if toque.pressed:
		_toque_colocacion_activo = true
		_mover_fantasma_a_pantalla(toque.position)
	elif _toque_colocacion_activo:
		_toque_colocacion_activo = false
		_mover_fantasma_a_pantalla(toque.position)
		_intentar_confirmar()
	get_viewport().set_input_as_handled()


func _iniciar_colocacion(datos: DatosEdificio) -> void:
	if datos == null:
		return
	_datos_actuales = datos
	_activo = true
	_toque_colocacion_activo = false
	var padre: Node = contenedor_edificios if contenedor_edificios != null else get_parent()
	_previsualizador.crear(padre, datos)
	_mover_fantasma_a_pantalla(get_viewport().get_visible_rect().size * 0.5)
	if EventBus != null:
		EventBus.notificar_estado_modo_construccion(true)


func _mover_fantasma_a_pantalla(posicion_pantalla: Vector2) -> void:
	var camara: Camera3D = get_viewport().get_camera_3d()
	if camara == null or _datos_actuales == null:
		return
	var origen: Vector3 = camara.project_ray_origin(posicion_pantalla)
	var dir: Vector3 = camara.project_ray_normal(posicion_pantalla)
	var interseccion: Variant = Plane(Vector3.UP, 0.0).intersects_ray(origen, dir)
	if interseccion == null:
		return
	_previsualizador.actualizar_posicion(interseccion as Vector3, _tiene_recursos_actuales())


func _intentar_confirmar() -> void:
	if _datos_actuales == null or escena_obra == null:
		return
	if not _previsualizador.evaluar_validez(_tiene_recursos_actuales()):
		return
	var costos: Dictionary = _obtener_costos_actuales()
	if ResourceManager == null or not ResourceManager.gastar_recursos(costos, 0):
		_previsualizador.evaluar_validez(false)
		return
	var obra: EdificioEnConstruccion = escena_obra.instantiate() as EdificioEnConstruccion
	var padre: Node = contenedor_edificios if contenedor_edificios != null else get_parent()
	if obra != null and padre != null:
		padre.add_child(obra)
		obra.global_position = _previsualizador.obtener_posicion()
		obra.rotation.y = _previsualizador.obtener_rotacion_y()
		obra.configurar(_datos_actuales, 0)
		if not _datos_actuales.es_granja_cultivable:
			InicializadorNavegacion.solicitar_rehorneado_activo(get_tree())
		_despachar_constructores_seleccionados(obra)
	cancelar_colocacion()


func _rotar_colocacion() -> void:
	if _activo:
		_previsualizador.rotar_90(_tiene_recursos_actuales())


func _despachar_constructores_seleccionados(obra: EdificioEnConstruccion) -> void:
	if sistema_seleccion == null or CommandBus == null:
		return
	var constructores: Array[Node3D] = []
	for unidad: Node3D in sistema_seleccion.obtener_unidades_seleccionadas():
		var comp: ComponenteConstructor = BuscadorEntornoRTS.buscar_componente_constructor(unidad)
		if comp != null and comp.puede_construir_actualmente():
			constructores.append(unidad)
	if not constructores.is_empty():
		CommandBus.emitir_orden_construir(constructores, obra)


func _obtener_costos_actuales() -> Dictionary:
	if _datos_actuales == null:
		return {}
	if CivilizacionManager != null:
		return CivilizacionManager.obtener_costo_edificio_ajustado(_datos_actuales, 0)
	return _datos_actuales.obtener_diccionario_costos()


func _tiene_recursos_actuales() -> bool:
	return _datos_actuales != null and ResourceManager != null and ResourceManager.tiene_recursos(_obtener_costos_actuales(), 0)
