class_name EdificioEnConstruccion
extends StaticBody3D

## Representa una obra en progreso que escala visualmente y se reemplaza por escena_final al completarse.

@export var datos_edificio: DatosEdificio

@onready var _colision: CollisionShape3D = $CollisionShape3D as CollisionShape3D
@onready var _obstaculo: NavigationObstacle3D = $NavigationObstacle3D as NavigationObstacle3D
@onready var _malla_base: MeshInstance3D = $BaseObra as MeshInstance3D
@onready var _malla_estructura: MeshInstance3D = $EstructuraProgreso as MeshInstance3D
@onready var _seleccionable: ComponenteSeleccionable = $ComponenteSeleccionable as ComponenteSeleccionable

var progreso_actual: float = 0.0
var _completado: bool = false


func _ready() -> void:
	if datos_edificio != null:
		_aplicar_dimensiones()
		_actualizar_visual_progreso()


func configurar(datos: DatosEdificio) -> void:
	datos_edificio = datos
	progreso_actual = 0.0
	_completado = false
	if is_node_ready():
		_aplicar_dimensiones()
		_actualizar_visual_progreso()


func obtener_radio_construccion() -> float:
	if datos_edificio == null:
		return 2.5
	var huella: Vector3 = datos_edificio.tamano_huella
	return maxf(huella.x, huella.z) * 0.5 + 1.3


func obtener_progreso_normalizado() -> float:
	if datos_edificio == null or datos_edificio.trabajo_total <= 0.0:
		return 1.0 if _completado else 0.0
	return clampf(progreso_actual / datos_edificio.trabajo_total, 0.0, 1.0)


func esta_completado() -> bool:
	return _completado


func avanzar_construccion(cantidad_trabajo: float) -> bool:
	if _completado or datos_edificio == null or cantidad_trabajo <= 0.0:
		return _completado
	progreso_actual = minf(progreso_actual + cantidad_trabajo, datos_edificio.trabajo_total)
	_actualizar_visual_progreso()
	if progreso_actual >= datos_edificio.trabajo_total:
		_completar_edificio()
		return true
	return false


func _completar_edificio() -> void:
	_completado = true
	var padre: Node = get_parent()
	if padre != null and datos_edificio.escena_final != null:
		var edificio_nuevo: Node3D = datos_edificio.escena_final.instantiate() as Node3D
		if edificio_nuevo != null:
			padre.add_child(edificio_nuevo)
			edificio_nuevo.global_transform = global_transform
			if EventBus != null:
				EventBus.notificar_edificio_completado(edificio_nuevo, datos_edificio)
	queue_free()


func _aplicar_dimensiones() -> void:
	var huella: Vector3 = datos_edificio.tamano_huella
	if _colision != null:
		var caja: BoxShape3D = BoxShape3D.new()
		caja.size = huella
		_colision.shape = caja
		_colision.position = Vector3(0.0, huella.y * 0.5, 0.0)
	if _obstaculo != null:
		_obstaculo.radius = maxf(huella.x, huella.z) * 0.55
		_obstaculo.height = huella.y
	if _malla_base != null:
		_malla_base.scale = Vector3(huella.x, 0.25, huella.z)
		_malla_base.position = Vector3(0.0, 0.125, 0.0)
	if _seleccionable != null:
		_seleccionable.scale = Vector3(huella.x * 1.05, 1.0, huella.z * 1.05)


func _actualizar_visual_progreso() -> void:
	if _malla_estructura == null or datos_edificio == null:
		return
	var huella: Vector3 = datos_edificio.tamano_huella
	var fraccion: float = lerpf(0.15, 0.95, obtener_progreso_normalizado())
	var altura: float = huella.y * fraccion
	_malla_estructura.scale = Vector3(huella.x * 0.86, altura, huella.z * 0.86)
	_malla_estructura.position = Vector3(0.0, altura * 0.5, 0.0)
