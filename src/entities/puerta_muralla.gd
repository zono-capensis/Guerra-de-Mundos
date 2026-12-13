class_name PuertaMuralla
extends StaticBody3D

## Puerta de muralla con pilares fijos y portón central automático solo para aliados (o bloqueo manual).

@export var equipo_id: int = 0
@export var radio_vision: float = 7.0
@export var radio_deteccion_aliados: float = 4.0
@export var radio_bloqueo_enemigos: float = 3.2
@export var altura_cerrada: float = 1.15
@export var altura_abierta: float = 2.95

@onready var _colision_porton: CollisionShape3D = $CuerpoPorton/ColisionPorton as CollisionShape3D
@onready var _porton_visual: MeshInstance3D = $PortonVisual as MeshInstance3D

var bloqueada_manualmente: bool = false
var esta_abierta: bool = false


func _ready() -> void:
	BuscadorEntornoRTS.aplicar_tinte_equipo(self, equipo_id)
	_aplicar_estado_colision(false)


func _physics_process(delta: float) -> void:
	var debe_abrir: bool = _evaluar_apertura()
	if debe_abrir != esta_abierta:
		_aplicar_estado_colision(debe_abrir)
	if _porton_visual != null:
		var objetivo_y: float = altura_abierta if esta_abierta else altura_cerrada
		_porton_visual.position.y = lerpf(_porton_visual.position.y, objetivo_y, clampf(10.0 * delta, 0.0, 1.0))


func alternar_bloqueo() -> bool:
	bloqueada_manualmente = not bloqueada_manualmente
	_aplicar_estado_colision(_evaluar_apertura())
	return bloqueada_manualmente


func establecer_bloqueo(bloqueada: bool) -> void:
	bloqueada_manualmente = bloqueada
	_aplicar_estado_colision(_evaluar_apertura())


func _evaluar_apertura() -> bool:
	if bloqueada_manualmente:
		return false
	var arbol: SceneTree = get_tree()
	if arbol == null:
		return false
	var hay_aliado: bool = false
	var r_aliado_sq: float = radio_deteccion_aliados * radio_deteccion_aliados
	var r_enemigo_sq: float = radio_bloqueo_enemigos * radio_bloqueo_enemigos
	for nodo: Node in arbol.get_nodes_in_group(CooperacionMovimiento3D.GRUPO_MOVILES):
		var mov: ComponenteMovimiento3D = nodo as ComponenteMovimiento3D
		var unidad: CharacterBody3D = mov.get_parent() as CharacterBody3D if mov != null else null
		if unidad == null or not is_instance_valid(unidad) or unidad.is_queued_for_deletion():
			continue
		var salud: ComponenteSalud = BuscadorEntornoRTS.buscar_componente_salud(unidad)
		if salud != null and not salud.esta_vivo():
			continue
		var eq: int = BuscadorEntornoRTS.obtener_equipo(unidad)
		if eq < 0:
			continue
		var dx: float = unidad.global_position.x - global_position.x
		var dz: float = unidad.global_position.z - global_position.z
		var dist_sq: float = dx * dx + dz * dz
		var es_aliado: bool = GameState.son_aliados(eq, equipo_id) if GameState != null else (eq == equipo_id)
		if not es_aliado and dist_sq <= r_enemigo_sq:
			return false
		if es_aliado and dist_sq <= r_aliado_sq:
			hay_aliado = true
	return hay_aliado


func _aplicar_estado_colision(abierta: bool) -> void:
	esta_abierta = abierta
	if _colision_porton != null:
		_colision_porton.disabled = abierta
