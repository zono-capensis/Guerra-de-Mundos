class_name DecoradorModelosGLB
extends RefCounted

## Identidad cromática de bando (Azul Real jugador / Rojo Carmesí IA), corcel KayKit y detalles de recursos.

const COLOR_ALIADO: Color = Color(0.16, 0.45, 0.92, 1.0)
const COLOR_ENEMIGO: Color = Color(0.88, 0.18, 0.18, 1.0)


static func obtener_color_equipo(equipo_id: int) -> Color:
	if GameState != null:
		return GameState.obtener_color_jugador(equipo_id)
	return COLOR_ENEMIGO if equipo_id >= 1 else COLOR_ALIADO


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
	var col: Color = obtener_color_equipo(equipo_id)
	var mat_bando: StandardMaterial3D = FabricaTexturasPBR.obtener_material_arquitectura("tela_bando", equipo_id)
	var tinto_capa: bool = _tintar_mallas_bando(instancia, mat_bando, false)
	var aro: MeshInstance3D = MeshInstance3D.new()
	aro.name = "AroBandoTactico"
	var toro: TorusMesh = TorusMesh.new()
	toro.inner_radius = 0.44; toro.outer_radius = 0.58; toro.rings = 14; toro.ring_segments = 6
	aro.mesh = toro
	aro.material_override = PaletasCulturales.mat_emisivo(col, 1.15)
	aro.position = Vector3(0.0, 0.04, 0.0)
	aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	contenedor.add_child(aro)
	var alt_hombro: float = maxf(caja.size.y * 0.64, 0.95)
	for sx: float in [-0.30, 0.30]:
		var homb: MeshInstance3D = PaletasCulturales.esfera(contenedor, 0.13, 0.16, Vector3(sx, alt_hombro, 0.0), mat_bando, 6)
		homb.name = "HombreraBando"
	var penacho: MeshInstance3D = PaletasCulturales.caja(contenedor, Vector3(0.10, 0.22, 0.34), Vector3(0.0, maxf(caja.size.y * 0.98, 1.55), -0.02), mat_bando)
	penacho.name = "PenachoBando"
	if not tinto_capa:
		var capa: MeshInstance3D = PaletasCulturales.caja(contenedor, Vector3(0.46, 0.68, 0.07), Vector3(0.0, alt_hombro - 0.28, -0.26), mat_bando, Vector3(12.0, 0.0, 0.0))
		capa.name = "CapaBandoUnidad"


static func agregar_estandarte_edificio(contenedor: Node3D, instancia: Node3D, equipo_id: int, caja: AABB, es_granja: bool) -> void:
	var mat_bando: StandardMaterial3D = FabricaTexturasPBR.obtener_material_arquitectura("tela_bando", equipo_id)
	var mat_bronce: StandardMaterial3D = FabricaTexturasPBR.obtener_material_arquitectura("metal_bronce")
	_tintar_mallas_bando(instancia, mat_bando, true)
	var est: Node3D = Node3D.new()
	est.name = "EstandarteBando"
	var base_y: float = 0.0 if es_granja else maxf(caja.size.y * 0.72, 1.45)
	est.position = Vector3(minf(caja.size.x * 0.34, 1.65), base_y, minf(caja.size.z * 0.34, 1.65))
	PaletasCulturales.cilindro(est, 0.045, 0.055, 1.65, Vector3(0.0, 0.82, 0.0), mat_bronce, 6)
	PaletasCulturales.caja(est, Vector3(0.92, 0.56, 0.07), Vector3(0.46, 1.32, 0.0), mat_bando)
	PaletasCulturales.esfera(est, 0.10, 0.20, Vector3(0.0, 1.68, 0.0), mat_bronce, 6)
	contenedor.add_child(est)
	if not es_granja:
		var esc: MeshInstance3D = PaletasCulturales.cilindro(contenedor, 0.38, 0.38, 0.09, Vector3(0.0, maxf(caja.size.y * 0.45, 1.1), caja.size.z * 0.46), mat_bando, 8, Vector3(90.0, 0.0, 0.0))
		esc.name = "EscudoBandoEdificio"


static func construir_corcel_kaykit(contenedor: Node3D, equipo_id: int) -> void:
	var mat_bando: StandardMaterial3D = FabricaTexturasPBR.obtener_material_arquitectura("tela_bando", equipo_id)
	var mat_pelaje: StandardMaterial3D = PaletasCulturales.mat(Color(0.54, 0.35, 0.20, 1.0), 0.92)
	var mat_crin: StandardMaterial3D = PaletasCulturales.mat(Color(0.22, 0.14, 0.09, 1.0), 0.94)
	var mat_bronce: StandardMaterial3D = FabricaTexturasPBR.obtener_material_arquitectura("metal_bronce")
	var corcel: Node3D = Node3D.new()
	corcel.name = "CorcelKayKit"
	PaletasCulturales.caja(corcel, Vector3(0.68, 0.60, 1.56), Vector3(0.0, 0.94, 0.0), mat_pelaje)
	PaletasCulturales.caja(corcel, Vector3(0.74, 0.44, 0.88), Vector3(0.0, 0.96, 0.04), mat_bando)
	for lx: float in [-0.23, 0.23]:
		for lz: float in [-0.54, 0.54]:
			PaletasCulturales.cilindro(corcel, 0.085, 0.065, 0.78, Vector3(lx, 0.39, lz), mat_pelaje, 6)
	PaletasCulturales.caja(corcel, Vector3(0.34, 0.68, 0.40), Vector3(0.0, 1.34, 0.68), mat_pelaje, Vector3(24.0, 0.0, 0.0))
	PaletasCulturales.caja(corcel, Vector3(0.30, 0.30, 0.56), Vector3(0.0, 1.62, 0.98), mat_pelaje, Vector3(18.0, 0.0, 0.0))
	PaletasCulturales.caja(corcel, Vector3(0.11, 0.58, 0.24), Vector3(0.0, 1.44, 0.54), mat_crin, Vector3(24.0, 0.0, 0.0))
	PaletasCulturales.cilindro(corcel, 0.075, 0.03, 0.60, Vector3(0.0, 0.82, -0.84), mat_crin, 6, Vector3(-30.0, 0.0, 0.0))
	PaletasCulturales.cilindro(corcel, 0.035, 0.035, 2.55, Vector3(0.46, 1.58, 0.68), mat_bronce, 6, Vector3(68.0, 0.0, 0.0))
	PaletasCulturales.caja(corcel, Vector3(0.05, 0.34, 0.56), Vector3(0.46, 1.98, 1.52), mat_bando, Vector3(-16.0, 0.0, 0.0))
	contenedor.add_child(corcel)


static func construir_llama_kaykit(contenedor: Node3D, equipo_id: int) -> void:
	var lana: Material = PaletasCulturales.mat(Color(0.95, 0.90, 0.78, 1.0), 0.94)
	var lana_pecho: Material = PaletasCulturales.mat(Color(0.98, 0.94, 0.85, 1.0), 0.94)
	var cuero: Material = PaletasCulturales.mat(Color(0.50, 0.31, 0.16, 1.0), 0.92)
	var oscuro: Material = PaletasCulturales.mat(Color(0.16, 0.12, 0.10, 1.0), 0.88)
	var bando: Material = FabricaTexturasPBR.obtener_material_arquitectura("tela_bando", equipo_id)
	var oro_brillo: Material = PaletasCulturales.mat_emisivo(Color(1.0, 0.82, 0.22, 1.0), 0.85)
	var bronce: Material = FabricaTexturasPBR.obtener_material_arquitectura("metal_bronce")
	var llama: Node3D = Node3D.new()
	llama.name = "LlamaKayKit"
	PaletasCulturales.caja(llama, Vector3(0.60, 0.56, 1.28), Vector3(0.0, 0.88, 0.0), lana)
	PaletasCulturales.esfera(llama, 0.36, 0.58, Vector3(0.0, 0.96, 0.54), lana_pecho, 7)
	for lx: float in [-0.19, 0.19]:
		for lz: float in [-0.44, 0.44]:
			PaletasCulturales.cilindro(llama, 0.075, 0.055, 0.70, Vector3(lx, 0.35, lz), lana, 6)
	PaletasCulturales.caja(llama, Vector3(0.26, 0.86, 0.28), Vector3(0.0, 1.48, 0.52), lana, Vector3(14.0, 0.0, 0.0))
	PaletasCulturales.caja(llama, Vector3(0.26, 0.24, 0.44), Vector3(0.0, 1.90, 0.72), lana)
	PaletasCulturales.caja(llama, Vector3(0.14, 0.10, 0.12), Vector3(0.0, 1.86, 0.94), oscuro)
	for sx: float in [-0.09, 0.09]:
		PaletasCulturales.prisma(llama, Vector3(0.08, 0.26, 0.08), Vector3(sx, 2.10, 0.58), lana)
	PaletasCulturales.caja(llama, Vector3(0.68, 0.36, 0.78), Vector3(0.0, 0.98, -0.02), bando)
	for sx: float in [-0.40, 0.40]:
		PaletasCulturales.caja(llama, Vector3(0.28, 0.42, 0.58), Vector3(sx, 0.88, -0.04), cuero)
		PaletasCulturales.caja(llama, Vector3(0.22, 0.12, 0.36), Vector3(sx, 1.12, -0.04), oro_brillo)
	PaletasCulturales.cilindro(llama, 0.025, 0.03, 1.15, Vector3(0.0, 1.65, -0.34), bronce, 5)
	PaletasCulturales.caja(llama, Vector3(0.05, 0.30, 0.48), Vector3(0.0, 2.02, -0.58), bando)
	contenedor.add_child(llama)


static func agregar_detalles_recurso(contenedor: Node3D, clave: String) -> void:
	if clave == "mina_oro":
		var oro: StandardMaterial3D = PaletasCulturales.mat_emisivo(Color(0.98, 0.78, 0.18, 1.0), 0.75)
		PaletasCulturales.prisma(contenedor, Vector3(0.45, 0.72, 0.38), Vector3(0.46, 0.65, 0.32), oro, Vector3(12.0, 24.0, -14.0))
		PaletasCulturales.prisma(contenedor, Vector3(0.36, 0.58, 0.32), Vector3(-0.48, 0.58, -0.18), oro, Vector3(-10.0, -32.0, 16.0))
	elif clave == "arbusto":
		var baya: StandardMaterial3D = PaletasCulturales.mat(Color(0.88, 0.16, 0.16, 1.0), 0.45)
		for p: Vector3 in [Vector3(0.28, 0.72, 0.24), Vector3(-0.26, 0.64, 0.22), Vector3(0.06, 0.86, -0.22), Vector3(-0.18, 0.78, -0.20)]:
			PaletasCulturales.esfera(contenedor, 0.10, 0.20, p, baya, 6)


static func _tintar_mallas_bando(nodo: Node, mat_bando: Material, incluir_techo: bool) -> bool:
	var hallado: bool = false
	if nodo is MeshInstance3D:
		var mi: MeshInstance3D = nodo as MeshInstance3D
		var n: String = mi.name.to_lower()
		if n.contains("cape") or n.contains("capa") or n.contains("banner") or n.contains("shield") or n.contains("bando"):
			mi.material_override = mat_bando
			hallado = true
		elif incluir_techo and mi.mesh != null:
			for s: int in range(mi.mesh.get_surface_count()):
				var sm: Material = mi.mesh.surface_get_material(s)
				var mn: String = sm.resource_name.to_lower() if sm != null else ""
				if mn.contains("red") or mn.contains("blue") or mn.contains("roof") or mn.contains("banner") or mn.contains("cloth"):
					mi.set_surface_override_material(s, mat_bando)
					hallado = true
	for hijo: Node in nodo.get_children():
		if _tintar_mallas_bando(hijo, mat_bando, incluir_techo):
			hallado = true
	return hallado
