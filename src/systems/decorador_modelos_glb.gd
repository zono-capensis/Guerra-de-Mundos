class_name DecoradorModelosGLB
extends RefCounted

## Añade indicadores de equipo (aro táctico, capa, estandarte), detalles de recurso y lectura de colisión.


static func obtener_tamano_colision(entidad: Node3D) -> Vector3:
	if entidad == null:
		return Vector3.ZERO
	var cs: CollisionShape3D = entidad.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if cs == null or cs.shape == null:
		return Vector3.ZERO
	if cs.shape is BoxShape3D:
		return (cs.shape as BoxShape3D).size
	if cs.shape is CapsuleShape3D:
		var cap: CapsuleShape3D = cs.shape as CapsuleShape3D
		return Vector3(cap.radius * 2.0, cap.height, cap.radius * 2.0)
	if cs.shape is CylinderShape3D:
		var cyl: CylinderShape3D = cs.shape as CylinderShape3D
		return Vector3(cyl.radius * 2.0, cyl.height, cyl.radius * 2.0)
	return Vector3.ZERO


static func aplicar_indicador_unidad(contenedor: Node3D, instancia: Node3D, equipo_id: int, caja: AABB) -> void:
	var civ: int = PaletasCulturales.obtener_indice_civilizacion(equipo_id)
	var col: Color = PaletasCulturales.obtener_color_bando(equipo_id, civ)
	var mat_bando: StandardMaterial3D = FabricaTexturasPBR.obtener_material_arquitectura("tela_bando", equipo_id)
	var tinto_capa: bool = _tintar_capa(instancia, mat_bando)
	var aro: MeshInstance3D = MeshInstance3D.new()
	aro.name = "AroBandoTactico"
	var toro: TorusMesh = TorusMesh.new()
	toro.inner_radius = 0.42; toro.outer_radius = 0.54; toro.rings = 14; toro.ring_segments = 6
	aro.mesh = toro
	aro.material_override = PaletasCulturales.mat_emisivo(col, 0.95)
	aro.position = Vector3(0.0, 0.04, 0.0)
	aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	contenedor.add_child(aro)
	if not tinto_capa:
		var acento: MeshInstance3D = PaletasCulturales.caja(contenedor, Vector3(0.50, 0.14, 0.30), Vector3(0.0, maxf(caja.size.y * 0.66, 0.9), -0.06), mat_bando)
		acento.name = "AcentoBandoUnidad"


static func agregar_estandarte_edificio(contenedor: Node3D, equipo_id: int, caja: AABB, es_granja: bool) -> void:
	var mat_bando: StandardMaterial3D = FabricaTexturasPBR.obtener_material_arquitectura("tela_bando", equipo_id)
	var mat_bronce: StandardMaterial3D = FabricaTexturasPBR.obtener_material_arquitectura("metal_bronce")
	var est: Node3D = Node3D.new()
	est.name = "EstandarteBando"
	var base_y: float = 0.0 if es_granja else maxf(caja.size.y * 0.72, 1.4)
	est.position = Vector3(minf(caja.size.x * 0.35, 1.6), base_y, minf(caja.size.z * 0.35, 1.6))
	PaletasCulturales.cilindro(est, 0.04, 0.05, 1.45, Vector3(0.0, 0.72, 0.0), mat_bronce, 6)
	PaletasCulturales.caja(est, Vector3(0.75, 0.46, 0.06), Vector3(0.38, 1.15, 0.0), mat_bando)
	PaletasCulturales.esfera(est, 0.09, 0.18, Vector3(0.0, 1.48, 0.0), mat_bronce, 6)
	contenedor.add_child(est)


static func agregar_detalles_recurso(contenedor: Node3D, clave: String) -> void:
	if clave == "mina_oro":
		var oro: StandardMaterial3D = PaletasCulturales.mat_emisivo(Color(0.98, 0.78, 0.18, 1.0), 0.75)
		PaletasCulturales.prisma(contenedor, Vector3(0.45, 0.72, 0.38), Vector3(0.46, 0.65, 0.32), oro, Vector3(12.0, 24.0, -14.0))
		PaletasCulturales.prisma(contenedor, Vector3(0.36, 0.58, 0.32), Vector3(-0.48, 0.58, -0.18), oro, Vector3(-10.0, -32.0, 16.0))
	elif clave == "arbusto":
		var baya: StandardMaterial3D = PaletasCulturales.mat(Color(0.88, 0.16, 0.16, 1.0), 0.45)
		for p: Vector3 in [Vector3(0.28, 0.72, 0.24), Vector3(-0.26, 0.64, 0.22), Vector3(0.06, 0.86, -0.22), Vector3(-0.18, 0.78, -0.20)]:
			PaletasCulturales.esfera(contenedor, 0.10, 0.20, p, baya, 6)


static func _tintar_capa(nodo: Node, mat_bando: Material) -> bool:
	var hallado: bool = false
	if nodo is MeshInstance3D:
		var n: String = nodo.name.to_lower()
		if n.contains("cape") or n.contains("capa") or n.contains("banner") or n.contains("shield") or n.contains("bando"):
			(nodo as MeshInstance3D).material_override = mat_bando
			hallado = true
	for hijo: Node in nodo.get_children():
		if _tintar_capa(hijo, mat_bando):
			hallado = true
	return hallado
