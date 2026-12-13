class_name UnidadMitica
extends UnidadMilitar

## Unidad Mítica desbloqueada por Patrocinador con silueta diferenciada (Minotauro, Anubita, Valquiria).

@onready var _cuerpo_malla: MeshInstance3D = $Cuerpo as MeshInstance3D
@onready var _accesorio_izq: MeshInstance3D = $AccesorioIzq as MeshInstance3D
@onready var _accesorio_der: MeshInstance3D = $AccesorioDer as MeshInstance3D
@onready var _arma: MeshInstance3D = $Arma as MeshInstance3D


func _aplicar_datos_unidad() -> void:
	super._aplicar_datos_unidad()
	if datos_unidad == null:
		return
	var id_u: String = datos_unidad.id_unidad
	if id_u == "minotauro":
		_aplicar_estilo(Vector3(1.3, 1.3, 1.3), Color(0.58, 0.34, 0.2, 1.0), Color(0.86, 0.78, 0.62, 1.0), Vector3(0.18, 0.45, 0.18))
	elif id_u == "anubita":
		_aplicar_estilo(Vector3(1.05, 1.15, 1.05), Color(0.16, 0.16, 0.2, 1.0), Color(0.92, 0.76, 0.26, 1.0), Vector3(0.14, 0.55, 0.14))
	elif id_u == "valquiria":
		_aplicar_estilo(Vector3(1.12, 1.15, 1.12), Color(0.88, 0.9, 0.96, 1.0), Color(0.96, 0.86, 0.45, 1.0), Vector3(0.85, 0.55, 0.12))


func _aplicar_estilo(escala_cuerpo: Vector3, color_cuerpo: Color, color_acc: Color, escala_acc: Vector3) -> void:
	var mat_c: StandardMaterial3D = StandardMaterial3D.new()
	mat_c.albedo_color = color_cuerpo
	mat_c.roughness = 0.65
	var mat_a: StandardMaterial3D = StandardMaterial3D.new()
	mat_a.albedo_color = color_acc
	mat_a.metallic = 0.35
	mat_a.roughness = 0.45
	if _cuerpo_malla != null:
		_cuerpo_malla.scale = escala_cuerpo
		_cuerpo_malla.material_override = mat_c
	for acc: MeshInstance3D in [_accesorio_izq, _accesorio_der]:
		if acc != null:
			acc.scale = escala_acc
			acc.material_override = mat_a
	if _arma != null:
		_arma.material_override = mat_a
