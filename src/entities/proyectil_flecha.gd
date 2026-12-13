class_name ProyectilFlecha
extends Node3D

## Proyectil Low Poly: flecha rápida o roca parabólica de catapulta.

var _origen: Vector3 = Vector3.ZERO
var _objetivo: Node3D = null
var _ultimo_destino: Vector3 = Vector3.ZERO
var _dano: float = 10.0
var _velocidad: float = 22.0
var _equipo_atacante: int = 0
var _es_piedra: bool = false
var _duracion: float = 0.5
var _tiempo: float = 0.0


func configurar(origen: Vector3, objetivo: Node3D, dano: float, equipo_atacante: int = 0, velocidad: float = 22.0, es_piedra: bool = false) -> void:
	_origen = origen
	global_position = origen
	_objetivo = objetivo
	_ultimo_destino = objetivo.global_position + Vector3(0.0, 1.0, 0.0) if is_instance_valid(objetivo) else origen
	_dano = dano
	_equipo_atacante = equipo_atacante
	_es_piedra = es_piedra
	_velocidad = 14.0 if es_piedra else velocidad
	_duracion = maxf(origen.distance_to(_ultimo_destino) / maxf(_velocidad, 1.0), 0.12)
	_tiempo = 0.0
	_crear_malla()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_objetivo) or _objetivo.is_queued_for_deletion():
		queue_free()
		return
	var punto_impacto: Vector3 = _objetivo.global_position + Vector3(0.0, 1.0, 0.0)
	if _es_piedra:
		_tiempo += delta
		var t: float = clampf(_tiempo / _duracion, 0.0, 1.0)
		var base_pos: Vector3 = _origen.lerp(punto_impacto, t)
		base_pos.y += sin(t * PI) * 4.2
		global_position = base_pos
		if t >= 1.0:
			_aplicar_impacto()
		return
	var delta_pos: Vector3 = punto_impacto - global_position
	var paso: float = _velocidad * delta
	if delta_pos.length() <= paso + 0.25:
		_aplicar_impacto()
		return
	global_position += delta_pos.normalized() * paso
	look_at(punto_impacto, Vector3.UP)


func _aplicar_impacto() -> void:
	var salud: ComponenteSalud = BuscadorEntornoRTS.buscar_componente_salud(_objetivo)
	if salud != null and salud.esta_vivo():
		salud.recibir_dano(_dano)
		if CivilizacionManager != null:
			CivilizacionManager.otorgar_prestigio_combate(_equipo_atacante, not salud.esta_vivo())
	queue_free()


func _crear_malla() -> void:
	var malla: MeshInstance3D = MeshInstance3D.new()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	if _es_piedra:
		var esfera: SphereMesh = SphereMesh.new()
		esfera.radius = 0.28
		esfera.height = 0.56
		esfera.radial_segments = 8
		esfera.rings = 4
		malla.mesh = esfera
		mat.albedo_color = Color(0.46, 0.44, 0.42, 1.0)
	else:
		var caja: BoxMesh = BoxMesh.new()
		caja.size = Vector3(0.06, 0.06, 0.7)
		malla.mesh = caja
		mat.albedo_color = Color(0.75, 0.56, 0.28, 1.0)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	malla.material_override = mat
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(malla)
