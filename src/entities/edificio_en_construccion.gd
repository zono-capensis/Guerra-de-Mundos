class_name EdificioEnConstruccion
extends StaticBody3D

## Representa una obra en progreso que escala visualmente y se reemplaza por escena_final al completarse.

const GRUPO_EN_CONSTRUCCION: StringName = &"edificios_en_construccion"

@export var datos_edificio: DatosEdificio
@export var equipo_id: int = 0

@onready var _colision: CollisionShape3D = $CollisionShape3D as CollisionShape3D
@onready var _obstaculo: NavigationObstacle3D = $NavigationObstacle3D as NavigationObstacle3D
@onready var _malla_base: MeshInstance3D = $BaseObra as MeshInstance3D
@onready var _malla_estructura: MeshInstance3D = $EstructuraProgreso as MeshInstance3D
@onready var _seleccionable: ComponenteSeleccionable = $ComponenteSeleccionable as ComponenteSeleccionable

var progreso_actual: float = 0.0
var _completado: bool = false
var ultimo_edificio_creado: Node3D = null


func _ready() -> void:
	add_to_group(GRUPO_EN_CONSTRUCCION)
	BuscadorEntornoRTS.aplicar_tinte_equipo(self, equipo_id)
	if datos_edificio != null:
		_aplicar_dimensiones()
		_actualizar_visual_progreso()


func configurar(datos: DatosEdificio, p_equipo_id: int = -1) -> void:
	datos_edificio = datos
	if p_equipo_id >= 0:
		equipo_id = p_equipo_id
	progreso_actual = 0.0
	_completado = false
	if is_node_ready():
		BuscadorEntornoRTS.aplicar_tinte_equipo(self, equipo_id)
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
			edificio_nuevo.set("equipo_id", equipo_id)
			edificio_nuevo.set_meta("datos_edificio", datos_edificio)
			padre.add_child(edificio_nuevo)
			edificio_nuevo.global_transform = global_transform
			var comp_salud: ComponenteSalud = BuscadorEntornoRTS.buscar_componente_salud(edificio_nuevo)
			if comp_salud != null and datos_edificio.salud_maxima > 0.0:
				comp_salud.configurar_salud_maxima(datos_edificio.salud_maxima)
			ultimo_edificio_creado = edificio_nuevo
			if EventBus != null:
				EventBus.notificar_edificio_completado(edificio_nuevo, datos_edificio)
			if not datos_edificio.es_granja_cultivable:
				InicializadorNavegacion.solicitar_rehorneado_activo(get_tree())
	queue_free()


func _aplicar_dimensiones() -> void:
	var huella: Vector3 = datos_edificio.tamano_huella
	var es_granja: bool = datos_edificio.es_granja_cultivable
	collision_layer = 4 if es_granja else 1
	if _colision != null:
		var caja: BoxShape3D = BoxShape3D.new()
		caja.size = huella
		_colision.shape = caja
		_colision.position = Vector3(0.0, huella.y * 0.5, 0.0)
	if _obstaculo != null:
		_obstaculo.avoidance_enabled = not es_granja
		_obstaculo.radius = 0.0 if es_granja else maxf(huella.x, huella.z) * 0.65
		_obstaculo.height = huella.y
	if _malla_base != null:
		_malla_base.scale = Vector3(huella.x, 0.22, huella.z)
		_malla_base.position = Vector3(0.0, 0.11, 0.0)
	if _malla_estructura != null:
		_malla_estructura.visible = false
	if _seleccionable != null:
		_seleccionable.scale = Vector3(huella.x * 1.05, 1.0, huella.z * 1.05)
	ConstructorVisualEdificios.crear_andamios_obra(self, huella, datos_edificio, equipo_id)


func _actualizar_visual_progreso() -> void:
	if datos_edificio == null:
		return
	ConstructorVisualEdificios.actualizar_progreso_obra(self, obtener_progreso_normalizado())
