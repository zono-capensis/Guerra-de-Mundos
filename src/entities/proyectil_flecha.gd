class_name ProyectilFlecha
extends Node3D

## Proyectil ligero Low Poly disparado por unidades a distancia (ej. Arquero).

var _objetivo: Node3D = null
var _dano: float = 10.0
var _velocidad: float = 22.0
var _equipo_atacante: int = 0


func configurar(origen: Vector3, objetivo: Node3D, dano: float, equipo_atacante: int = 0, velocidad: float = 22.0) -> void:
	global_position = origen
	_objetivo = objetivo
	_dano = dano
	_equipo_atacante = equipo_atacante
	_velocidad = velocidad
	_crear_malla()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_objetivo) or _objetivo.is_queued_for_deletion():
		queue_free()
		return
	var punto_impacto: Vector3 = _objetivo.global_position + Vector3(0.0, 1.0, 0.0)
	var delta_pos: Vector3 = punto_impacto - global_position
	var paso: float = _velocidad * delta
	if delta_pos.length() <= paso + 0.25:
		var salud: ComponenteSalud = BuscadorEntornoRTS.buscar_componente_salud(_objetivo)
		if salud != null and salud.esta_vivo():
			salud.recibir_dano(_dano)
			if CivilizacionManager != null:
				CivilizacionManager.otorgar_prestigio_combate(_equipo_atacante, not salud.esta_vivo())
		queue_free()
		return
	global_position += delta_pos.normalized() * paso
	look_at(punto_impacto, Vector3.UP)


func _crear_malla() -> void:
	var malla: MeshInstance3D = MeshInstance3D.new()
	var caja: BoxMesh = BoxMesh.new()
	caja.size = Vector3(0.06, 0.06, 0.7)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.56, 0.28, 1.0)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	malla.mesh = caja
	malla.material_override = mat
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(malla)
