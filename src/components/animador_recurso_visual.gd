class_name AnimadorRecursoVisual
extends Node

## Aplica oscilación suave por viento en árboles y reducción progresiva de bayas en arbustos.

@export var oscilar_viento: bool = false
@export var amplitud_viento: float = 0.036
@export var velocidad_viento: float = 1.45
@export var nodo_copa: Node3D = null
@export var escalar_con_recurso: bool = false
@export var nodo_detalles: Node3D = null

var _tiempo: float = 0.0
var _fase: float = 0.0
var _rotacion_base: Vector3 = Vector3.ZERO


func _ready() -> void:
	var padre: Node3D = get_parent() as Node3D
	if padre != null:
		_fase = (padre.global_position.x * 0.37 + padre.global_position.z * 0.53)
	if nodo_copa != null:
		_rotacion_base = nodo_copa.rotation
	set_process(oscilar_viento and nodo_copa != null)
	if escalar_con_recurso and nodo_detalles != null and padre != null:
		var comp: ComponenteRecurso = BuscadorEntornoRTS.buscar_componente_recurso(padre)
		if comp != null:
			comp.cantidad_cambiada.connect(_al_cambiar_cantidad)


func _process(delta: float) -> void:
	if nodo_copa == null:
		return
	_tiempo += delta * velocidad_viento
	var onda: float = sin(_tiempo + _fase)
	var onda_sec: float = cos(_tiempo * 0.72 + _fase * 1.3)
	nodo_copa.rotation.z = _rotacion_base.z + onda * amplitud_viento
	nodo_copa.rotation.x = _rotacion_base.x + onda_sec * (amplitud_viento * 0.65)


func _al_cambiar_cantidad(actual: int, inicial: int) -> void:
	if nodo_detalles == null:
		return
	var ratio: float = clampf(float(actual) / float(maxi(inicial, 1)), 0.0, 1.0)
	var escala: float = lerpf(0.22, 1.0, ratio)
	nodo_detalles.scale = Vector3.ONE * escala
