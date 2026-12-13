class_name InicializadorNavegacion
extends NavigationRegion3D

## Hornea el NavigationMesh al inicio y gestiona re-horneados asíncronos con debounce de 0.15 s.

const GRUPO_NAVEGACION: StringName = &"region_navegacion_activa"
const DEBOUNCE_REHORNEADO: float = 0.15

@export var radio_agente_por_defecto: float = 1.0

var _rehorneado_pendiente: bool = false
var _temporizador_debounce: float = 0.0


func _ready() -> void:
	add_to_group(GRUPO_NAVEGACION)
	set_physics_process(false)
	if navigation_mesh == null:
		navigation_mesh = NavigationMesh.new()
		navigation_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
		navigation_mesh.geometry_collision_mask = 1
		navigation_mesh.agent_height = 2.0
		navigation_mesh.agent_radius = radio_agente_por_defecto
		navigation_mesh.agent_max_climb = 0.25
	bake_finished.connect(_al_terminar_horneado)
	if EventBus != null:
		EventBus.edificio_completado.connect(_al_completar_edificio)
		EventBus.entidad_muerta.connect(_al_morir_entidad)
		EventBus.navegacion_actualizar_solicitada.connect(solicitar_rehorneado)
	if navigation_mesh.get_polygon_count() == 0:
		bake_navigation_mesh(false)


func _exit_tree() -> void:
	if bake_finished.is_connected(_al_terminar_horneado):
		bake_finished.disconnect(_al_terminar_horneado)
	if EventBus != null:
		if EventBus.edificio_completado.is_connected(_al_completar_edificio):
			EventBus.edificio_completado.disconnect(_al_completar_edificio)
		if EventBus.entidad_muerta.is_connected(_al_morir_entidad):
			EventBus.entidad_muerta.disconnect(_al_morir_entidad)
		if EventBus.navegacion_actualizar_solicitada.is_connected(solicitar_rehorneado):
			EventBus.navegacion_actualizar_solicitada.disconnect(solicitar_rehorneado)


func _physics_process(delta: float) -> void:
	if _temporizador_debounce > 0.0:
		_temporizador_debounce = maxf(_temporizador_debounce - delta, 0.0)
		return
	set_physics_process(false)
	_intentar_hornear_asincrono()


func solicitar_rehorneado() -> void:
	if is_baking():
		_rehorneado_pendiente = true
		return
	_temporizador_debounce = DEBOUNCE_REHORNEADO
	set_physics_process(true)


static func solicitar_rehorneado_activo(arbol: SceneTree) -> void:
	if EventBus != null:
		EventBus.notificar_navegacion_actualizar()
		return
	if arbol == null:
		return
	for nodo: Node in arbol.get_nodes_in_group(GRUPO_NAVEGACION):
		if nodo is InicializadorNavegacion and is_instance_valid(nodo):
			(nodo as InicializadorNavegacion).solicitar_rehorneado()


func _intentar_hornear_asincrono() -> void:
	if navigation_mesh == null or not is_inside_tree():
		return
	if is_baking():
		_rehorneado_pendiente = true
		return
	bake_navigation_mesh(true)


func _al_terminar_horneado() -> void:
	if _rehorneado_pendiente:
		_rehorneado_pendiente = false
		solicitar_rehorneado()


func _al_completar_edificio(_edificio: Node3D, datos: DatosEdificio) -> void:
	if datos != null and datos.es_granja_cultivable:
		return
	solicitar_rehorneado()


func _al_morir_entidad(entidad: Node3D) -> void:
	if entidad is StaticBody3D and not (entidad is Granja):
		solicitar_rehorneado()
