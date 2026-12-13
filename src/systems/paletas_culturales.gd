class_name PaletasCulturales
extends RefCounted

## Paletas de materiales Mobile por civilización (Griegos, Egipcios, Nórdicos) y primitivos ligeros.

const CIV_GRIEGOS: int = 0
const CIV_EGIPCIOS: int = 1
const CIV_NORDICOS: int = 2

static var _cache_mat: Dictionary = {}


static func obtener_indice_civilizacion(equipo_id: int) -> int:
	if CivilizacionManager == null:
		return CIV_GRIEGOS
	var civ: DatosCivilizacion = CivilizacionManager.obtener_civilizacion(maxi(equipo_id, 0))
	if civ == null:
		return CIV_GRIEGOS
	var id_c: String = civ.id_civilizacion.to_lower()
	if id_c == "egipcios": return CIV_EGIPCIOS
	if id_c == "nordicos": return CIV_NORDICOS
	return CIV_GRIEGOS


static func obtener_color_bando(equipo_id: int, civ_idx: int) -> Color:
	if equipo_id == 1:
		return Color(0.84, 0.18, 0.18, 1.0)
	if civ_idx == CIV_EGIPCIOS:
		return Color(0.14, 0.72, 0.76, 1.0)
	if civ_idx == CIV_NORDICOS:
		return Color(0.76, 0.22, 0.20, 1.0)
	return Color(0.18, 0.44, 0.88, 1.0)


static func obtener_paleta(equipo_id: int) -> Dictionary:
	var civ: int = obtener_indice_civilizacion(equipo_id)
	var bando: Color = obtener_color_bando(equipo_id, civ)
	if civ == CIV_EGIPCIOS:
		return {
			"civ": civ,
			"muro": mat(Color(0.86, 0.75, 0.50), 0.90),
			"piedra": mat(Color(0.72, 0.58, 0.36), 0.92),
			"techo": mat(Color(0.90, 0.84, 0.68), 0.88),
			"madera": mat(Color(0.54, 0.37, 0.20), 0.90),
			"oro": mat(Color(0.95, 0.78, 0.22), 0.26, 0.78),
			"bando": mat(bando, 0.75),
			"brillo": mat_emisivo(Color(1.0, 0.74, 0.22), 0.85),
			"hierro": mat(Color(0.60, 0.62, 0.66), 0.38, 0.65),
			"tierra": mat(Color(0.42, 0.30, 0.16), 0.95),
			"cultivo": mat(Color(0.82, 0.70, 0.24), 0.88),
		}
	if civ == CIV_NORDICOS:
		return {
			"civ": civ,
			"muro": mat(Color(0.36, 0.24, 0.14), 0.92),
			"piedra": mat(Color(0.48, 0.48, 0.46), 0.94),
			"techo": mat(Color(0.56, 0.48, 0.26), 0.92),
			"madera": mat(Color(0.46, 0.30, 0.16), 0.90),
			"oro": mat(Color(0.88, 0.72, 0.26), 0.32, 0.68),
			"bando": mat(bando, 0.75),
			"brillo": mat_emisivo(Color(1.0, 0.54, 0.18), 0.90),
			"hierro": mat(Color(0.52, 0.55, 0.60), 0.35, 0.72),
			"tierra": mat(Color(0.38, 0.28, 0.16), 0.95),
			"cultivo": mat(Color(0.48, 0.64, 0.24), 0.88),
		}
	return {
		"civ": civ,
		"muro": mat(Color(0.92, 0.90, 0.84), 0.84),
		"piedra": mat(Color(0.74, 0.72, 0.66), 0.90),
		"techo": mat(Color(0.76, 0.34, 0.22), 0.86),
		"madera": mat(Color(0.52, 0.34, 0.18), 0.90),
		"oro": mat(Color(0.94, 0.76, 0.24), 0.28, 0.75),
		"bando": mat(bando, 0.75),
		"brillo": mat_emisivo(Color(1.0, 0.68, 0.20), 0.85),
		"hierro": mat(Color(0.68, 0.70, 0.74), 0.34, 0.70),
		"tierra": mat(Color(0.44, 0.31, 0.17), 0.95),
		"cultivo": mat(Color(0.86, 0.74, 0.24), 0.86),
	}


static func mat(color: Color, rugosidad: float = 0.86, metalico: float = 0.0) -> StandardMaterial3D:
	var clave: String = "%s_%.2f_%.2f" % [color.to_html(false), rugosidad, metalico]
	if _cache_mat.has(clave): return _cache_mat[clave] as StandardMaterial3D
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rugosidad
	m.metallic = metalico
	_cache_mat[clave] = m
	return m


static func mat_emisivo(color: Color, energia: float = 0.8) -> StandardMaterial3D:
	var clave: String = "em_%s_%.2f" % [color.to_html(false), energia]
	if _cache_mat.has(clave): return _cache_mat[clave] as StandardMaterial3D
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energia
	m.roughness = 0.4
	_cache_mat[clave] = m
	return m


static func caja(padre: Node3D, tam: Vector3, pos: Vector3, material: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = tam
	m.mesh = mesh
	m.material_override = material
	m.position = pos
	if rot_deg != Vector3.ZERO: m.rotation_degrees = rot_deg
	padre.add_child(m)
	return m


static func cilindro(padre: Node3D, r_sup: float, r_inf: float, alt: float, pos: Vector3, material: Material, segs: int = 8, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = r_sup; mesh.bottom_radius = r_inf; mesh.height = alt; mesh.radial_segments = segs
	m.mesh = mesh
	m.material_override = material
	m.position = pos
	if rot_deg != Vector3.ZERO: m.rotation_degrees = rot_deg
	padre.add_child(m)
	return m


static func prisma(padre: Node3D, tam: Vector3, pos: Vector3, material: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	var mesh: PrismMesh = PrismMesh.new()
	mesh.size = tam
	m.mesh = mesh
	m.material_override = material
	m.position = pos
	if rot_deg != Vector3.ZERO: m.rotation_degrees = rot_deg
	padre.add_child(m)
	return m


static func esfera(padre: Node3D, radio: float, alt: float, pos: Vector3, material: Material, segs: int = 8) -> MeshInstance3D:
	var m: MeshInstance3D = MeshInstance3D.new()
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radio; mesh.height = alt; mesh.radial_segments = segs; mesh.rings = 4
	m.mesh = mesh
	m.material_override = material
	m.position = pos
	padre.add_child(m)
	return m
