class_name EfectosDecretoTactico
extends RefCounted

## Utilidades visuales 3D para el aro de puntería y el destello expansivo de los Decretos Tácticos.


static func crear_aro_punteria(padre: Node, radio: float) -> MeshInstance3D:
	var aro: TorusMesh = TorusMesh.new()
	aro.inner_radius = maxf(radio - 0.25, 0.5)
	aro.outer_radius = maxf(radio, 0.8)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.78, 0.2, 0.75)
	var indicador: MeshInstance3D = MeshInstance3D.new()
	indicador.mesh = aro
	indicador.material_override = mat
	indicador.scale = Vector3(1.0, 0.15, 1.0)
	indicador.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if padre != null:
		padre.add_child(indicador)
	return indicador


static func mostrar_destello(anfitrion: Node, centro: Vector3, radio: float, color: Color) -> void:
	if anfitrion == null or anfitrion.get_parent() == null:
		return
	var esfera: MeshInstance3D = MeshInstance3D.new()
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	esfera.mesh = mesh
	esfera.material_override = mat
	esfera.scale = Vector3(0.4, 0.15, 0.4)
	anfitrion.get_parent().add_child(esfera)
	esfera.global_position = Vector3(centro.x, 0.2, centro.z)
	var tween: Tween = anfitrion.create_tween().set_parallel(true)
	tween.tween_property(esfera, "scale", Vector3(radio, 0.4, radio), 0.55)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.55)
	tween.chain().tween_callback(esfera.queue_free)
