class_name AmbientacionMapa
extends Node

## Aplica terreno procedural orgánico, atmósfera dorada AoM, agua animada y detalles Low Poly por bioma.

enum Bioma { LLANURA, PASO_MONTANA, VALLE_RIO }

const RUTA_SHADER_TERRENO: String = "res://assets/materials/terreno_organico.gdshader"
const RUTA_SHADER_AGUA: String = "res://assets/materials/agua_rio.gdshader"

@export var bioma: Bioma = Bioma.LLANURA


func _ready() -> void:
	_configurar_atmosfera()
	_aplicar_shader_terreno()
	if bioma == Bioma.VALLE_RIO:
		_mejorar_rio_y_puentes()
	elif bioma == Bioma.PASO_MONTANA:
		_estilizar_montanas()
	if EventBus != null and not EventBus.civilizacion_cambiada.is_connected(_al_cambiar_civilizacion):
		EventBus.civilizacion_cambiada.connect(_al_cambiar_civilizacion)


func _exit_tree() -> void:
	if EventBus != null and EventBus.civilizacion_cambiada.is_connected(_al_cambiar_civilizacion):
		EventBus.civilizacion_cambiada.disconnect(_al_cambiar_civilizacion)


func _al_cambiar_civilizacion(_datos: DatosCivilizacion, equipo_id: int) -> void:
	for nodo: Node in get_tree().get_nodes_in_group(ComponenteSalud.GRUPO_CON_SALUD):
		var ent: Node3D = nodo as Node3D
		if ent != null and is_instance_valid(ent) and BuscadorEntornoRTS.obtener_equipo(ent) == equipo_id:
			BuscadorEntornoRTS.aplicar_tinte_equipo(ent, equipo_id)


func _configurar_atmosfera() -> void:
	var raiz: Node = get_parent()
	if raiz == null:
		return
	var luz: DirectionalLight3D = raiz.find_child("DirectionalLight3D", false, false) as DirectionalLight3D
	if luz != null:
		luz.light_color = Color(1.0, 0.92, 0.78, 1.0)
		luz.light_energy = 1.25
		luz.shadow_enabled = true
		luz.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	var entorno_nodo: WorldEnvironment = raiz.find_child("WorldEnvironment", false, false) as WorldEnvironment
	if entorno_nodo == null or entorno_nodo.environment == null:
		return
	var env: Environment = entorno_nodo.environment
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
		var cielo: ProceduralSkyMaterial = env.sky.sky_material as ProceduralSkyMaterial
		cielo.sky_top_color = Color(0.24, 0.54, 0.88, 1.0)
		cielo.sky_horizon_color = Color(0.84, 0.78, 0.64, 1.0)
		cielo.ground_horizon_color = Color(0.66, 0.62, 0.50, 1.0)
		cielo.ground_bottom_color = Color(0.24, 0.26, 0.19, 1.0)


func _aplicar_shader_terreno() -> void:
	var shader: Shader = load(RUTA_SHADER_TERRENO) as Shader
	if shader == null:
		return
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("tiene_rio", bioma == Bioma.VALLE_RIO)
	mat.set_shader_parameter("ancho_orilla_rio", 6.8)
	mat.set_shader_parameter("factor_tierra", 0.58 if bioma == Bioma.PASO_MONTANA else 0.42)
	for nodo: Node in get_tree().get_nodes_in_group("terreno"):
		var malla: MeshInstance3D = nodo.find_child("MallaTerreno", true, false) as MeshInstance3D
		if malla != null:
			malla.material_override = mat


func _mejorar_rio_y_puentes() -> void:
	var raiz: Node = get_parent()
	if raiz == null:
		return
	var agua: MeshInstance3D = raiz.find_child("AguaVisual", true, false) as MeshInstance3D
	var shader_agua: Shader = load(RUTA_SHADER_AGUA) as Shader
	if agua != null and shader_agua != null:
		var mat_agua: ShaderMaterial = ShaderMaterial.new()
		mat_agua.shader = shader_agua
		agua.material_override = mat_agua
		agua.position.y = 0.015
		agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat_madera: StandardMaterial3D = _crear_material_mate(Color(0.56, 0.40, 0.24, 1.0), 0.90)
	var mat_piedra: StandardMaterial3D = _crear_material_mate(Color(0.66, 0.62, 0.54, 1.0), 0.92)
	for nombre: String in ["PuenteOeste", "PuenteEste"]:
		var puente: MeshInstance3D = raiz.find_child(nombre, true, false) as MeshInstance3D
		if puente == null:
			continue
		puente.material_override = mat_madera
		for lado_x: float in [-8.6, 8.6]:
			for lado_z: float in [-4.8, 4.8]:
				var pilar: MeshInstance3D = MeshInstance3D.new()
				var caja: BoxMesh = BoxMesh.new()
				caja.size = Vector3(0.7, 0.85, 0.7)
				pilar.mesh = caja
				pilar.material_override = mat_piedra
				pilar.position = Vector3(lado_x, 0.42, lado_z)
				puente.add_child(pilar)


func _estilizar_montanas() -> void:
	var raiz: Node = get_parent()
	if raiz == null:
		return
	var mat_granito: StandardMaterial3D = _crear_material_mate(Color(0.46, 0.45, 0.43, 1.0), 0.94)
	var mat_caliza: StandardMaterial3D = _crear_material_mate(Color(0.62, 0.60, 0.55, 1.0), 0.90)
	var mat_musgo: StandardMaterial3D = _crear_material_mate(Color(0.24, 0.44, 0.20, 1.0), 0.92)
	for nombre: String in ["BarreraOeste", "BarreraEste"]:
		var barrera: Node3D = raiz.find_child(nombre, true, false) as Node3D
		if barrera == null:
			continue
		var offsets_x: Array[float] = [-26.0, -16.0, -6.0, 4.0, 15.0, 26.0]
		for i: int in range(offsets_x.size()):
			var x_pos: float = offsets_x[i]
			var altura: float = 5.5 + float((i * 17) % 4) * 1.4
			var pico: MeshInstance3D = MeshInstance3D.new()
			var cono: CylinderMesh = CylinderMesh.new()
			cono.top_radius = 0.25
			cono.bottom_radius = 4.2 + float(i % 2) * 1.1
			cono.height = altura
			cono.radial_segments = 6
			pico.mesh = cono
			pico.material_override = mat_caliza if i % 2 == 0 else mat_granito
			pico.position = Vector3(x_pos, altura * 0.5 + 1.2, -1.0 if i % 2 == 0 else 1.2)
			pico.rotation_degrees.y = float(i * 37)
			barrera.add_child(pico)
			if i % 2 == 0:
				var arbusto: MeshInstance3D = MeshInstance3D.new()
				var copa: SphereMesh = SphereMesh.new()
				copa.radius = 1.6
				copa.height = 2.0
				copa.radial_segments = 6
				copa.rings = 3
				arbusto.mesh = copa
				arbusto.material_override = mat_musgo
				arbusto.position = Vector3(x_pos + 1.6, 3.6, 2.4)
				barrera.add_child(arbusto)


func _crear_material_mate(color: Color, rugosidad: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rugosidad
	return m
