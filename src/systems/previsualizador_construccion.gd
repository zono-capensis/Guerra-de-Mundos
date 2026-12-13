class_name PrevisualizadorConstruccion
extends RefCounted

## Gestiona la malla fantasma 3D, su Area3D y la validación espacial de colocación.

const COLOR_VALIDO: Color = Color(0.2, 0.95, 0.35, 0.45)
const COLOR_INVALIDO: Color = Color(0.95, 0.22, 0.22, 0.45)

var _fantasma: Node3D = null
var _area: Area3D = null
var _forma_validacion: BoxShape3D = null
var _material: StandardMaterial3D = null
var _huella: Vector3 = Vector3.ZERO
var _posicion: Vector3 = Vector3.ZERO
var _rotacion_y_grados: float = 0.0
var _es_valido: bool = false


func crear(padre: Node, datos: DatosEdificio) -> void:
	limpiar()
	if padre == null or datos == null:
		return
	_huella = datos.tamano_huella
	_rotacion_y_grados = 0.0
	_fantasma = Node3D.new()
	_material = StandardMaterial3D.new()
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.albedo_color = COLOR_VALIDO

	var malla: MeshInstance3D = MeshInstance3D.new()
	var caja_mesh: BoxMesh = BoxMesh.new()
	caja_mesh.size = _huella
	malla.mesh = caja_mesh
	malla.position = Vector3(0.0, _huella.y * 0.5, 0.0)
	malla.material_override = _material
	_fantasma.add_child(malla)

	_area = Area3D.new()
	_area.monitoring = true
	_area.monitorable = false
	var col: CollisionShape3D = CollisionShape3D.new()
	_forma_validacion = BoxShape3D.new()
	_forma_validacion.size = Vector3(
		maxf(_huella.x - 0.15, 0.5),
		maxf(_huella.y - 0.2, 0.5),
		maxf(_huella.z - 0.15, 0.5)
	)
	col.shape = _forma_validacion
	col.position = Vector3(0.0, _huella.y * 0.5 + 0.15, 0.0)
	_area.add_child(col)
	_fantasma.add_child(_area)
	padre.add_child(_fantasma)


func actualizar_posicion(posicion_suelo: Vector3, tiene_recursos: bool) -> bool:
	if not is_instance_valid(_fantasma):
		_es_valido = false
		return false
	_posicion = Vector3(posicion_suelo.x, 0.0, posicion_suelo.z)
	_fantasma.global_position = _posicion
	return evaluar_validez(tiene_recursos)


func evaluar_validez(tiene_recursos: bool) -> bool:
	_es_valido = false
	if is_instance_valid(_fantasma) and _forma_validacion != null:
		if tiene_recursos and _hay_terreno_debajo() and not _hay_solapamiento():
			_es_valido = true
	if _material != null:
		_material.albedo_color = COLOR_VALIDO if _es_valido else COLOR_INVALIDO
	return _es_valido


func obtener_posicion() -> Vector3:
	return _posicion


func rotar_90(tiene_recursos: bool) -> void:
	_rotacion_y_grados = fmod(_rotacion_y_grados + 90.0, 360.0)
	if is_instance_valid(_fantasma):
		_fantasma.rotation_degrees.y = _rotacion_y_grados
	evaluar_validez(tiene_recursos)


func obtener_rotacion_y() -> float:
	return deg_to_rad(_rotacion_y_grados)


func es_valido() -> bool:
	return _es_valido


func limpiar() -> void:
	if is_instance_valid(_fantasma):
		_fantasma.queue_free()
	_fantasma = null
	_area = null
	_forma_validacion = null
	_material = null
	_es_valido = false


func _hay_terreno_debajo() -> bool:
	var mundo: World3D = _fantasma.get_world_3d()
	if mundo == null:
		return false
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		_posicion + Vector3(0.0, 5.0, 0.0),
		_posicion + Vector3(0.0, -5.0, 0.0)
	)
	var col: Node = mundo.direct_space_state.intersect_ray(q).get("collider") as Node
	return col != null and col.is_in_group("terreno")


func _hay_solapamiento() -> bool:
	var mundo: World3D = _fantasma.get_world_3d()
	if mundo == null:
		return true
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	q.shape = _forma_validacion
	var base_rot: Basis = Basis(Vector3.UP, deg_to_rad(_rotacion_y_grados))
	q.transform = Transform3D(base_rot, _posicion + Vector3(0.0, _huella.y * 0.5 + 0.15, 0.0))
	q.collide_with_bodies = true
	q.collide_with_areas = false
	for hit: Dictionary in mundo.direct_space_state.intersect_shape(q, 16):
		var col: Node = hit.get("collider") as Node
		if col != null and not col.is_in_group("terreno"):
			return true
	return false
