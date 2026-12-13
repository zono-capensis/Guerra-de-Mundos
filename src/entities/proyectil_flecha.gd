class_name ProyectilFlecha
extends Node3D

## Proyectil Low Poly estilizado: flecha con punta/plumas o roca ardiente de catapulta con estallido.

var _origen: Vector3 = Vector3.ZERO
var _objetivo: Node3D = null
var _ultimo_destino: Vector3 = Vector3.ZERO
var _dano: float = 10.0
var _velocidad: float = 22.0
var _equipo_atacante: int = 0
var _es_piedra: bool = false
var _categoria_atacante: int = -1
var _duracion: float = 0.5
var _tiempo: float = 0.0
var _acum_chispa: float = 0.0


func configurar(origen: Vector3, objetivo: Node3D, dano: float, equipo_atacante: int = 0, velocidad: float = 22.0, es_piedra: bool = false, categoria_atacante: int = -1) -> void:
	_origen = origen
	global_position = origen
	_objetivo = objetivo
	_ultimo_destino = objetivo.global_position + Vector3(0.0, 1.0, 0.0) if is_instance_valid(objetivo) else origen
	_dano = dano
	_equipo_atacante = equipo_atacante
	_es_piedra = es_piedra
	_categoria_atacante = categoria_atacante
	_velocidad = 14.0 if es_piedra else velocidad
	_duracion = maxf(origen.distance_to(_ultimo_destino) / maxf(_velocidad, 1.0), 0.12)
	_tiempo = 0.0
	_crear_malla()
	if GestorAudio != null:
		GestorAudio.reproducir_3d("catapulta_lanzamiento" if es_piedra else "flecha_disparo", origen, 0.10)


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
		rotation.x += delta * 5.0
		_acum_chispa += delta
		if _acum_chispa >= 0.08:
			_acum_chispa = 0.0
			EfectosVisualesRTS.emitir_estela_proyectil(get_tree(), global_position, true)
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
	_acum_chispa += delta
	if _acum_chispa >= 0.055:
		_acum_chispa = 0.0
		EfectosVisualesRTS.emitir_estela_proyectil(get_tree(), global_position, false)


func _aplicar_impacto() -> void:
	var pos_impacto: Vector3 = global_position
	var salud: ComponenteSalud = BuscadorEntornoRTS.buscar_componente_salud(_objetivo)
	if salud != null and salud.esta_vivo():
		salud.recibir_dano(_dano, _categoria_atacante)
		FabricaEfectos.emitir_impacto_combate(get_tree(), pos_impacto, _es_piedra)
		FabricaEfectos.destellar_dano(_objetivo)
		if CivilizacionManager != null:
			CivilizacionManager.otorgar_prestigio_combate(_equipo_atacante, not salud.esta_vivo())
	queue_free()


func _crear_malla() -> void:
	if _es_piedra:
		_construir_roca_ardiente()
	else:
		_construir_flecha_estilizada()


func _construir_roca_ardiente() -> void:
	var roca: MeshInstance3D = MeshInstance3D.new()
	var esfera: SphereMesh = SphereMesh.new()
	esfera.radius = 0.28; esfera.height = 0.56; esfera.radial_segments = 7; esfera.rings = 4
	roca.mesh = esfera
	var mat_roca: StandardMaterial3D = StandardMaterial3D.new()
	mat_roca.albedo_color = Color(0.36, 0.34, 0.32, 1.0); mat_roca.roughness = 0.92
	roca.material_override = mat_roca
	roca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(roca)
	var llama: MeshInstance3D = MeshInstance3D.new()
	var esfera_fuego: SphereMesh = SphereMesh.new()
	esfera_fuego.radius = 0.33; esfera_fuego.height = 0.62; esfera_fuego.radial_segments = 6; esfera_fuego.rings = 3
	llama.mesh = esfera_fuego
	var mat_fuego: StandardMaterial3D = StandardMaterial3D.new()
	mat_fuego.albedo_color = Color(1.0, 0.48, 0.12, 0.72)
	mat_fuego.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_fuego.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	llama.material_override = mat_fuego
	llama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(llama)


func _construir_flecha_estilizada() -> void:
	_agregar_pieza(Vector3(0.05, 0.05, 0.78), Vector3.ZERO, Color(0.68, 0.48, 0.24, 1.0))
	_agregar_pieza(Vector3(0.11, 0.08, 0.16), Vector3(0.0, 0.0, -0.44), Color(0.82, 0.85, 0.90, 1.0))
	_agregar_pieza(Vector3(0.16, 0.03, 0.18), Vector3(0.0, 0.0, 0.34), Color(0.95, 0.92, 0.84, 1.0))
	_agregar_pieza(Vector3(0.03, 0.16, 0.18), Vector3(0.0, 0.0, 0.34), Color(0.90, 0.28, 0.22, 1.0))


func _agregar_pieza(tamano: Vector3, pos: Vector3, color: Color) -> void:
	var m: MeshInstance3D = MeshInstance3D.new()
	var caja: BoxMesh = BoxMesh.new()
	caja.size = tamano
	m.mesh = caja
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
