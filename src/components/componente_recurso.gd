class_name ComponenteRecurso
extends Node

## Depósito natural recolectable con barra 3D de cantidad restante (visible al seleccionar o recolectar).

const GRUPO_RECURSO_RECOLECTABLE: StringName = &"recurso_recolectable"

signal recurso_agotado()
signal cantidad_cambiada(actual: int, inicial: int)

@export_enum("Comida", "Madera", "Oro", "Prestigio") var tipo_recurso: int = 1
@export var cantidad_actual: int = 100
@export var recurso_infinito: bool = false
@export var cantidad_por_ciclo: int = 2
@export var tiempo_por_ciclo: float = 1.5
@export var radio_interaccion: float = 2.2
@export var altura_barra_3d: float = -1.0

var _cantidad_inicial: int = 100
var _seleccionado: bool = false
var _tiempo_recoleccion_visible: float = 0.0
var _barra_fondo: MeshInstance3D = null
var _barra_relleno: MeshInstance3D = null
var _mat_relleno: StandardMaterial3D = null


func _ready() -> void:
	_cantidad_inicial = maxi(cantidad_actual, 1)
	var padre: Node = get_parent()
	if padre != null and not padre.is_in_group(GRUPO_RECURSO_RECOLECTABLE):
		padre.add_to_group(GRUPO_RECURSO_RECOLECTABLE)
	if not recurso_infinito and padre is Node3D:
		CargadorModelosGLB.vestir_recurso(padre as Node3D, tipo_recurso)
		_crear_barra_3d(padre as Node3D)
	set_process(not recurso_infinito)


func _process(delta: float) -> void:
	if _tiempo_recoleccion_visible > 0.0:
		_tiempo_recoleccion_visible = maxf(_tiempo_recoleccion_visible - delta, 0.0)
		if _tiempo_recoleccion_visible <= 0.0:
			_actualizar_barra_3d()


func esta_agotado() -> bool:
	return false if recurso_infinito else cantidad_actual <= 0


func obtener_cantidad_inicial() -> int:
	return _cantidad_inicial


func obtener_proporcion_restante() -> float:
	if recurso_infinito:
		return 1.0
	return clampf(float(cantidad_actual) / float(maxi(_cantidad_inicial, 1)), 0.0, 1.0)


func obtener_nombre_recurso() -> String:
	match tipo_recurso:
		ResourceManager.TipoRecurso.COMIDA: return "Comida"
		ResourceManager.TipoRecurso.MADERA: return "Madera"
		ResourceManager.TipoRecurso.ORO: return "Oro"
		_: return "Recurso"


func obtener_clave_icono() -> String:
	match tipo_recurso:
		ResourceManager.TipoRecurso.COMIDA: return "comida"
		ResourceManager.TipoRecurso.MADERA: return "madera"
		ResourceManager.TipoRecurso.ORO: return "oro"
		_: return "comida"


func establecer_seleccionado(activo: bool) -> void:
	_seleccionado = activo
	_actualizar_barra_3d()


func extraer(cantidad_solicitada: int) -> int:
	if cantidad_solicitada <= 0:
		return 0
	if recurso_infinito:
		return cantidad_solicitada
	if cantidad_actual <= 0:
		return 0
	var extraido: int = mini(cantidad_solicitada, cantidad_actual)
	cantidad_actual -= extraido
	_tiempo_recoleccion_visible = 3.0
	_actualizar_barra_3d()
	cantidad_cambiada.emit(cantidad_actual, _cantidad_inicial)
	if cantidad_actual <= 0:
		recurso_agotado.emit()
		var padre: Node = get_parent()
		if padre != null and not padre.is_queued_for_deletion():
			padre.queue_free()
	return extraido


func _crear_barra_3d(padre: Node3D) -> void:
	var alt: float = altura_barra_3d
	if alt < 0.0:
		alt = 3.2 if tipo_recurso == ResourceManager.TipoRecurso.MADERA else (2.1 if tipo_recurso == ResourceManager.TipoRecurso.ORO else 1.7)
	var fondo_m: BoxMesh = BoxMesh.new()
	fondo_m.size = Vector3(1.25, 0.11, 0.06)
	var mat_f: StandardMaterial3D = StandardMaterial3D.new()
	mat_f.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_f.albedo_color = Color(0.10, 0.10, 0.10, 0.90)
	_barra_fondo = MeshInstance3D.new()
	_barra_fondo.name = "BarraRecursoFondo"
	_barra_fondo.mesh = fondo_m
	_barra_fondo.material_override = mat_f
	_barra_fondo.position = Vector3(0.0, alt, 0.0)
	_barra_fondo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_barra_fondo.visible = false
	padre.add_child.call_deferred(_barra_fondo)

	var rel_m: BoxMesh = BoxMesh.new()
	rel_m.size = Vector3(1.20, 0.085, 0.08)
	_mat_relleno = StandardMaterial3D.new()
	_mat_relleno.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_relleno.albedo_color = Color(0.24, 0.88, 0.34, 1.0)
	_barra_relleno = MeshInstance3D.new()
	_barra_relleno.name = "BarraRecursoRelleno"
	_barra_relleno.mesh = rel_m
	_barra_relleno.material_override = _mat_relleno
	_barra_relleno.position = Vector3(0.0, alt, 0.0)
	_barra_relleno.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_barra_relleno.visible = false
	padre.add_child.call_deferred(_barra_relleno)


func _actualizar_barra_3d() -> void:
	if _barra_fondo == null or _barra_relleno == null or recurso_infinito:
		return
	var mostrar: bool = (_seleccionado or _tiempo_recoleccion_visible > 0.0) and cantidad_actual > 0
	_barra_fondo.visible = mostrar
	_barra_relleno.visible = mostrar
	if not mostrar:
		return
	var pct: float = obtener_proporcion_restante()
	_barra_relleno.scale.x = maxf(pct, 0.03)
	_barra_relleno.position.x = -(1.0 - pct) * 0.60
	if _mat_relleno != null:
		if pct > 0.55:
			_mat_relleno.albedo_color = Color(0.24, 0.88, 0.34, 1.0)
		elif pct > 0.25:
			_mat_relleno.albedo_color = Color(0.96, 0.78, 0.20, 1.0)
		else:
			_mat_relleno.albedo_color = Color(0.94, 0.24, 0.20, 1.0)
