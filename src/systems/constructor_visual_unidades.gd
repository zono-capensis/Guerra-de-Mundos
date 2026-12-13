class_name ConstructorVisualUnidades
extends RefCounted

## Construye modelos Low Poly estilizados (Mobile) para todas las categorías de tropas y míticas.

const NOMBRE_VISUAL: String = "VisualUnidad"


static func vestir_unidad(entidad: Node3D, equipo_id: int) -> void:
	if entidad == null:
		return
	var clave: String = detectar_tipo_unidad(entidad)
	if clave.is_empty():
		return
	for hijo: Node in entidad.get_children():
		if hijo is MeshInstance3D:
			(hijo as MeshInstance3D).visible = false
	var previo: Node = entidad.get_node_or_null(NOMBRE_VISUAL)
	if previo != null:
		previo.name = "_VisualAnterior"
		previo.queue_free()
	var r: Node3D = Node3D.new()
	r.name = NOMBRE_VISUAL
	entidad.add_child(r)
	var modelo_glb: Node3D = CargadorModelosGLB.intentar_cargar_modelo(clave, "units", equipo_id, entidad)
	if modelo_glb != null:
		r.add_child(modelo_glb)
		if modelo_glb.has_meta("animation_player_glb"):
			r.set_meta("animation_player_glb", modelo_glb.get_meta("animation_player_glb"))
	else:
		var p: Dictionary = PaletasCulturales.obtener_paleta(equipo_id)
		var piel: Material = PaletasCulturales.mat(Color(0.86, 0.70, 0.54), 0.85)
		var cuero: Material = PaletasCulturales.mat(Color(0.42, 0.27, 0.14), 0.88)
		var bronce: Material = FabricaTexturasPBR.obtener_material_arquitectura("metal_bronce")
		match clave:
			"aldeano": _aldeano(r, p, piel, cuero)
			"hoplita": _hoplita(r, p, piel, bronce)
			"arquero": _arquero(r, p, piel, cuero)
			"caballeria": _caballeria(r, p, piel, cuero, bronce)
			"catapulta": _catapulta(r, p)
			"minotauro": _minotauro(r, p, bronce)
			"anubita": _anubita(r, p)
			"valquiria": _valquiria(r, p, piel)
			_: _hoplita(r, p, piel, bronce)
	_conectar_animacion_visual(entidad, r)


static func _conectar_animacion_visual(entidad: Node3D, visual: Node3D) -> void:
	var anim: ComponenteAnimacionVisual = entidad.get_node_or_null(ComponenteAnimacionVisual.NOMBRE_NODO) as ComponenteAnimacionVisual
	if anim == null:
		anim = ComponenteAnimacionVisual.new()
		entidad.add_child(anim)
	anim.actualizar_visual(visual)


static func detectar_tipo_unidad(entidad: Node3D) -> String:
	var datos: DatosUnidad = entidad.get("datos_unidad") as DatosUnidad
	if datos != null:
		var id_u: String = datos.id_unidad.to_lower()
		if id_u in ["aldeano", "hoplita", "arquero", "caballeria", "catapulta", "minotauro", "anubita", "valquiria"]:
			return id_u
		match datos.categoria:
			DatosUnidad.CategoriaUnidad.ALDEANO: return "aldeano"
			DatosUnidad.CategoriaUnidad.ARQUERO: return "arquero"
			DatosUnidad.CategoriaUnidad.CABALLERIA: return "caballeria"
			DatosUnidad.CategoriaUnidad.ASEDIO: return "catapulta"
			DatosUnidad.CategoriaUnidad.MITICA: return "minotauro"
			_: return "hoplita"
	if entidad is Aldeano: return "aldeano"
	var n: String = entidad.name.to_lower()
	for k: String in ["minotauro", "anubita", "valquiria", "catapulta", "caballeria", "arquero", "hoplita", "aldeano"]:
		if n.contains(k): return k
	return "hoplita" if entidad is UnidadMilitar else ""


static func _cuerpo_base(r: Node3D, mat_torso: Material, mat_piel: Material, escala: float = 1.0) -> void:
	PaletasCulturales.cilindro(r, 0.11 * escala, 0.12 * escala, 0.58 * escala, Vector3(-0.12 * escala, 0.29 * escala, 0.0), mat_piel, 6)
	PaletasCulturales.cilindro(r, 0.11 * escala, 0.12 * escala, 0.58 * escala, Vector3(0.12 * escala, 0.29 * escala, 0.0), mat_piel, 6)
	PaletasCulturales.cilindro(r, 0.25 * escala, 0.30 * escala, 0.72 * escala, Vector3(0.0, 0.88 * escala, 0.0), mat_torso, 8)
	PaletasCulturales.esfera(r, 0.20 * escala, 0.40 * escala, Vector3(0.0, 1.44 * escala, 0.0), mat_piel, 8)


static func _aldeano(r: Node3D, p: Dictionary, piel: Material, cuero: Material) -> void:
	_cuerpo_base(r, p["bando"], piel, 1.0)
	PaletasCulturales.cilindro(r, 0.29, 0.29, 0.10, Vector3(0.0, 0.74, 0.0), cuero, 8)
	PaletasCulturales.cilindro(r, 0.04, 0.04, 0.88, Vector3(0.32, 0.96, 0.24), p["madera"], 6, Vector3(42.0, 0.0, -14.0))
	PaletasCulturales.caja(r, Vector3(0.28, 0.10, 0.08), Vector3(0.38, 1.28, 0.50), p["hierro"], Vector3(42.0, 0.0, -14.0))


static func _hoplita(r: Node3D, p: Dictionary, piel: Material, bronce: Material) -> void:
	_cuerpo_base(r, bronce, piel, 1.02)
	PaletasCulturales.cilindro(r, 0.28, 0.32, 0.26, Vector3(0.0, 0.60, 0.0), p["bando"], 8)
	PaletasCulturales.esfera(r, 0.23, 0.30, Vector3(0.0, 1.54, 0.0), bronce, 8)
	PaletasCulturales.caja(r, Vector3(0.09, 0.28, 0.44), Vector3(0.0, 1.74, -0.02), p["bando"])
	PaletasCulturales.cilindro(r, 0.38, 0.38, 0.09, Vector3(-0.36, 0.94, 0.16), bronce, 10, Vector3(0.0, 18.0, 90.0))
	PaletasCulturales.cilindro(r, 0.24, 0.24, 0.11, Vector3(-0.38, 0.94, 0.17), p["bando"], 8, Vector3(0.0, 18.0, 90.0))
	PaletasCulturales.cilindro(r, 0.035, 0.035, 2.2, Vector3(0.34, 1.18, 0.18), p["madera"], 6, Vector3(16.0, 0.0, 0.0))
	PaletasCulturales.prisma(r, Vector3(0.11, 0.34, 0.09), Vector3(0.34, 2.26, 0.50), p["hierro"], Vector3(16.0, 0.0, 0.0))


static func _arquero(r: Node3D, p: Dictionary, piel: Material, cuero: Material) -> void:
	_cuerpo_base(r, p["bando"], piel, 0.98)
	PaletasCulturales.prisma(r, Vector3(0.46, 0.34, 0.48), Vector3(0.0, 1.56, -0.04), p["bando"])
	PaletasCulturales.cilindro(r, 0.11, 0.09, 0.62, Vector3(-0.14, 1.05, -0.26), cuero, 6, Vector3(-18.0, 0.0, 22.0))
	PaletasCulturales.caja(r, Vector3(0.05, 0.52, 0.07), Vector3(0.24, 1.02, 0.42), p["madera"], Vector3(14.0, 0.0, 0.0))
	PaletasCulturales.caja(r, Vector3(0.05, 0.42, 0.06), Vector3(0.24, 1.38, 0.34), p["madera"], Vector3(-28.0, 0.0, 0.0))
	PaletasCulturales.caja(r, Vector3(0.05, 0.42, 0.06), Vector3(0.24, 0.68, 0.34), p["madera"], Vector3(36.0, 0.0, 0.0))


static func _caballeria(r: Node3D, p: Dictionary, piel: Material, cuero: Material, bronce: Material) -> void:
	var crin: Material = PaletasCulturales.mat(Color(0.20, 0.12, 0.08), 0.90)
	PaletasCulturales.caja(r, Vector3(0.62, 0.58, 1.48), Vector3(0.0, 0.96, 0.0), cuero)
	for lx: float in [-0.22, 0.22]:
		for lz: float in [-0.52, 0.52]:
			PaletasCulturales.cilindro(r, 0.08, 0.06, 0.78, Vector3(lx, 0.39, lz), cuero, 6)
	PaletasCulturales.caja(r, Vector3(0.32, 0.66, 0.38), Vector3(0.0, 1.36, 0.68), cuero, Vector3(24.0, 0.0, 0.0))
	PaletasCulturales.caja(r, Vector3(0.28, 0.28, 0.54), Vector3(0.0, 1.62, 0.96), cuero, Vector3(18.0, 0.0, 0.0))
	PaletasCulturales.caja(r, Vector3(0.10, 0.55, 0.24), Vector3(0.0, 1.46, 0.56), crin, Vector3(24.0, 0.0, 0.0))
	PaletasCulturales.cilindro(r, 0.07, 0.03, 0.58, Vector3(0.0, 0.84, -0.82), crin, 6, Vector3(-30.0, 0.0, 0.0))
	PaletasCulturales.cilindro(r, 0.22, 0.26, 0.64, Vector3(0.0, 1.54, -0.05), p["bando"], 8)
	PaletasCulturales.esfera(r, 0.19, 0.38, Vector3(0.0, 2.02, -0.05), piel, 8)
	PaletasCulturales.esfera(r, 0.21, 0.24, Vector3(0.0, 2.12, -0.05), bronce, 8)
	PaletasCulturales.caja(r, Vector3(0.46, 0.68, 0.08), Vector3(0.0, 1.48, -0.34), p["bando"], Vector3(18.0, 0.0, 0.0))
	PaletasCulturales.cilindro(r, 0.035, 0.035, 2.4, Vector3(0.36, 1.56, 0.64), p["madera"], 6, Vector3(68.0, 0.0, 0.0))


static func _catapulta(r: Node3D, p: Dictionary) -> void:
	PaletasCulturales.caja(r, Vector3(1.55, 0.30, 2.25), Vector3(0.0, 0.56, 0.0), p["madera"])
	for wx: float in [-0.88, 0.88]:
		for wz: float in [-0.74, 0.74]:
			PaletasCulturales.cilindro(r, 0.40, 0.40, 0.16, Vector3(wx, 0.40, wz), p["madera"], 10, Vector3(0.0, 0.0, 90.0))
			PaletasCulturales.cilindro(r, 0.14, 0.14, 0.20, Vector3(wx, 0.40, wz), p["hierro"], 6, Vector3(0.0, 0.0, 90.0))
	for sx: float in [-0.54, 0.54]:
		PaletasCulturales.caja(r, Vector3(0.16, 1.15, 0.20), Vector3(sx, 1.12, 0.28), p["madera"])
	PaletasCulturales.caja(r, Vector3(1.25, 0.18, 0.18), Vector3(0.0, 1.55, 0.28), p["bando"])
	PaletasCulturales.caja(r, Vector3(0.18, 0.18, 2.05), Vector3(0.0, 1.38, -0.22), p["madera"], Vector3(32.0, 0.0, 0.0))
	PaletasCulturales.caja(r, Vector3(0.62, 0.46, 0.56), Vector3(0.0, 0.92, 0.78), p["piedra"])
	PaletasCulturales.esfera(r, 0.32, 0.62, Vector3(0.0, 1.98, -0.96), p["piedra"], 7)


static func _minotauro(r: Node3D, p: Dictionary, bronce: Material) -> void:
	var pelo: Material = PaletasCulturales.mat(Color(0.48, 0.28, 0.16), 0.90)
	var cuerno: Material = PaletasCulturales.mat(Color(0.92, 0.86, 0.72), 0.65)
	_cuerpo_base(r, pelo, pelo, 1.38)
	PaletasCulturales.caja(r, Vector3(0.76, 0.34, 0.52), Vector3(0.0, 0.92, 0.0), p["bando"])
	PaletasCulturales.caja(r, Vector3(0.32, 0.26, 0.38), Vector3(0.0, 1.92, 0.22), pelo)
	for sx: float in [-1.0, 1.0]:
		PaletasCulturales.cilindro(r, 0.03, 0.10, 0.52, Vector3(sx * 0.34, 2.18, 0.06), cuerno, 6, Vector3(10.0, 0.0, -sx * 48.0))
	PaletasCulturales.cilindro(r, 0.05, 0.05, 2.35, Vector3(0.56, 1.38, 0.30), p["madera"], 6, Vector3(22.0, 0.0, -10.0))
	PaletasCulturales.caja(r, Vector3(0.74, 0.46, 0.10), Vector3(0.68, 2.22, 0.62), bronce, Vector3(22.0, 0.0, -10.0))


static func _anubita(r: Node3D, p: Dictionary) -> void:
	var obsidiana: Material = PaletasCulturales.mat(Color(0.14, 0.15, 0.20), 0.60)
	_cuerpo_base(r, obsidiana, obsidiana, 1.28)
	PaletasCulturales.cilindro(r, 0.42, 0.32, 0.18, Vector3(0.0, 1.54, 0.0), p["oro"], 8)
	PaletasCulturales.caja(r, Vector3(0.24, 0.22, 0.44), Vector3(0.0, 1.82, 0.20), p["oro"])
	for sx: float in [-1.0, 1.0]:
		PaletasCulturales.prisma(r, Vector3(0.14, 0.44, 0.14), Vector3(sx * 0.16, 2.22, -0.04), p["oro"])
		PaletasCulturales.caja(r, Vector3(0.08, 0.96, 0.14), Vector3(sx * 0.52, 1.12, 0.38), p["oro"], Vector3(45.0, 0.0, -sx * 14.0))


static func _valquiria(r: Node3D, p: Dictionary, piel: Material) -> void:
	var plata: Material = PaletasCulturales.mat(Color(0.84, 0.88, 0.94), 0.30, 0.72)
	_cuerpo_base(r, plata, piel, 1.30)
	PaletasCulturales.esfera(r, 0.28, 0.36, Vector3(0.0, 1.98, 0.0), p["oro"], 8)
	for sx: float in [-1.0, 1.0]:
		PaletasCulturales.prisma(r, Vector3(0.46, 0.56, 0.10), Vector3(sx * 0.38, 2.12, -0.06), p["oro"], Vector3(0.0, 0.0, -sx * 32.0))
	PaletasCulturales.caja(r, Vector3(0.64, 1.15, 0.08), Vector3(0.0, 1.14, -0.34), p["bando"], Vector3(14.0, 0.0, 0.0))
	PaletasCulturales.cilindro(r, 0.04, 0.04, 2.55, Vector3(0.48, 1.48, 0.20), p["oro"], 6, Vector3(12.0, 0.0, 0.0))
	PaletasCulturales.prisma(r, Vector3(0.16, 0.42, 0.12), Vector3(0.48, 2.75, 0.46), p["brillo"], Vector3(12.0, 0.0, 0.0))
