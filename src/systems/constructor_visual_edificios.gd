class_name ConstructorVisualEdificios
extends RefCounted

## Viste edificios con arquitectura cultural por civilización y gestiona andamios progresivos de obra.

const NOMBRE_VISUAL: String = "VisualCultural"
const NOMBRE_ANDAMIO: String = "AndamioVisual"
const NOMBRE_EMERGENTE: String = "MallaEmergente"


static func vestir_edificio(entidad: Node3D, equipo_id: int) -> void:
	if entidad == null or entidad is EdificioEnConstruccion:
		return
	var tipo: String = detectar_tipo_edificio(entidad)
	if tipo.is_empty():
		return
	var paleta: Dictionary = PaletasCulturales.obtener_paleta(equipo_id)
	_ocultar_mallas_base(entidad, tipo == "puerta")
	if tipo == "puerta":
		var porton: MeshInstance3D = entidad.get_node_or_null("PortonVisual") as MeshInstance3D
		if porton != null:
			porton.material_override = paleta["madera"]
	var previo: Node = entidad.get_node_or_null(NOMBRE_VISUAL)
	if previo != null:
		previo.name = "_VisualAnterior"
		previo.queue_free()
	var raiz: Node3D = Node3D.new()
	raiz.name = NOMBRE_VISUAL
	entidad.add_child(raiz)
	var modelo_glb: Node3D = CargadorModelosGLB.intentar_cargar_modelo(tipo, "buildings", equipo_id, entidad)
	if modelo_glb != null:
		raiz.add_child(modelo_glb)
	else:
		ModelosEdificiosAoM.construir(tipo, raiz, paleta)


static func crear_andamios_obra(obra: Node3D, huella: Vector3, datos: DatosEdificio, equipo_id: int) -> void:
	if obra == null or datos == null:
		return
	for n_viejo: String in [NOMBRE_ANDAMIO, NOMBRE_EMERGENTE]:
		var viejo: Node = obra.get_node_or_null(n_viejo)
		if viejo != null:
			viejo.name = "_" + n_viejo
			viejo.queue_free()
	var paleta: Dictionary = PaletasCulturales.obtener_paleta(equipo_id)
	var andamio: Node3D = Node3D.new()
	andamio.name = NOMBRE_ANDAMIO
	obra.add_child(andamio)
	var hx: float = maxf(huella.x * 0.5 + 0.22, 0.9)
	var hz: float = maxf(huella.z * 0.5 + 0.22, 0.9)
	var alt: float = maxf(huella.y, 1.4)
	var mat_mad: Material = paleta["madera"]
	for sx: float in [-hx, hx]:
		for sz: float in [-hz, hz]:
			PaletasCulturales.caja(andamio, Vector3(0.14, alt, 0.14), Vector3(sx, alt * 0.5, sz), mat_mad)
	for nivel_y: float in [alt * 0.38, alt * 0.78]:
		PaletasCulturales.caja(andamio, Vector3(hx * 2.0 + 0.16, 0.10, 0.10), Vector3(0.0, nivel_y, hz), mat_mad)
		PaletasCulturales.caja(andamio, Vector3(hx * 2.0 + 0.16, 0.10, 0.10), Vector3(0.0, nivel_y, -hz), mat_mad)
		PaletasCulturales.caja(andamio, Vector3(0.10, 0.10, hz * 2.0 + 0.16), Vector3(hx, nivel_y, 0.0), mat_mad)
		PaletasCulturales.caja(andamio, Vector3(0.10, 0.10, hz * 2.0 + 0.16), Vector3(-hx, nivel_y, 0.0), mat_mad)
	var emergente: Node3D = Node3D.new()
	emergente.name = NOMBRE_EMERGENTE
	obra.add_child(emergente)
	var tipo: String = detectar_tipo_desde_id(datos.id_edificio)
	var glb_obra: Node3D = CargadorModelosGLB.intentar_cargar_modelo(tipo, "buildings", equipo_id, obra)
	if glb_obra != null:
		emergente.add_child(glb_obra)
	else:
		ModelosEdificiosAoM.construir(tipo, emergente, paleta)
	actualizar_progreso_obra(obra, 0.05)


static func actualizar_progreso_obra(obra: Node3D, progreso_norm: float) -> void:
	if obra == null:
		return
	var emergente: Node3D = obra.get_node_or_null(NOMBRE_EMERGENTE) as Node3D
	if emergente != null:
		var sy: float = clampf(lerpf(0.08, 1.0, progreso_norm), 0.08, 1.0)
		emergente.scale = Vector3(1.0, sy, 1.0)
	var andamio: Node3D = obra.get_node_or_null(NOMBRE_ANDAMIO) as Node3D
	if andamio != null:
		andamio.visible = progreso_norm < 0.99


static func detectar_tipo_edificio(entidad: Node3D) -> String:
	if entidad is CentroUrbano: return "centro_urbano"
	if entidad is Casa: return "casa"
	if entidad is Granja: return "granja"
	if entidad is TemploGriego: return "templo"
	if entidad is Cuartel: return "cuartel"
	if entidad is Mercado: return "mercado"
	if entidad is Muralla: return "muralla"
	if entidad is PuertaMuralla: return "puerta"
	return detectar_tipo_desde_id(entidad.name)


static func detectar_tipo_desde_id(texto: String) -> String:
	var n: String = texto.to_lower()
	if n.contains("centro"): return "centro_urbano"
	if n.contains("granero"): return "granero"
	if n.contains("almacen"): return "almacen"
	if n.contains("granja"): return "granja"
	if n.contains("templo"): return "templo"
	if n.contains("cuartel"): return "cuartel"
	if n.contains("establo"): return "establo"
	if n.contains("taller"): return "taller_asedio"
	if n.contains("mercado"): return "mercado"
	if n.contains("puerta"): return "puerta"
	if n.contains("muralla"): return "muralla"
	if n.contains("torre"): return "torre"
	if n.contains("casa"): return "casa"
	return ""


static func _ocultar_mallas_base(entidad: Node3D, conservar_porton: bool) -> void:
	for hijo: Node in entidad.get_children():
		if hijo is MeshInstance3D:
			var m: MeshInstance3D = hijo as MeshInstance3D
			if conservar_porton and m.name == "PortonVisual":
				continue
			m.visible = false
