class_name AmbientacionMapaVisual
extends Node

## Iluminación Hora Dorada (AoM), terreno PBR multi-capa, agua animada y decoración ambiental Mobile.

enum Bioma { LLANURA, PASO_MONTANA, VALLE_RIO }

const RUTA_SHADER_TERRENO: String = "res://assets/materials/terreno_organico.gdshader"
const RUTA_SHADER_AGUA: String = "res://assets/materials/agua_rio.gdshader"

@export var bioma: Bioma = Bioma.LLANURA


func _ready() -> void:
	_configurar_iluminacion_dorada()
	_aplicar_terreno_pbr()
	if bioma == Bioma.VALLE_RIO: _mejorar_rio_y_puentes()
	elif bioma == Bioma.PASO_MONTANA: _estilizar_montanas()
	if EventBus != null and not EventBus.civilizacion_cambiada.is_connected(_al_cambiar_civilizacion):
		EventBus.civilizacion_cambiada.connect(_al_cambiar_civilizacion)
	call_deferred("_poblar_decoracion_ambiental")

func _exit_tree() -> void:
	if EventBus != null and EventBus.civilizacion_cambiada.is_connected(_al_cambiar_civilizacion):
		EventBus.civilizacion_cambiada.disconnect(_al_cambiar_civilizacion)

func _al_cambiar_civilizacion(_datos: DatosCivilizacion, equipo_id: int) -> void:
	for nodo: Node in get_tree().get_nodes_in_group(ComponenteSalud.GRUPO_CON_SALUD):
		var ent: Node3D = nodo as Node3D
		if ent != null and is_instance_valid(ent) and BuscadorEntornoRTS.obtener_equipo(ent) == equipo_id:
			BuscadorEntornoRTS.aplicar_tinte_equipo(ent, equipo_id)


func _configurar_iluminacion_dorada() -> void:
	var raiz: Node = get_parent()
	if raiz == null: return
	var luz: DirectionalLight3D = raiz.find_child("DirectionalLight3D", false, false) as DirectionalLight3D
	if luz != null:
		luz.light_color = Color(1.0, 0.91, 0.74, 1.0); luz.light_energy = 1.32; luz.shadow_enabled = true
		luz.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		luz.directional_shadow_blend_splits = true; luz.shadow_blur = 1.4; luz.directional_shadow_max_distance = 200.0
		luz.rotation_degrees = Vector3(-46.0, 34.0, 0.0)
	var entorno_nodo: WorldEnvironment = raiz.find_child("WorldEnvironment", false, false) as WorldEnvironment
	if entorno_nodo == null or entorno_nodo.environment == null: return
	var env: Environment = entorno_nodo.environment
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_sky_contribution = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 1.06
	env.glow_enabled = true; env.glow_intensity = 0.35; env.glow_bloom = 0.12; env.glow_hdr_threshold = 1.05
	env.sdfgi_enabled = false; env.ssao_enabled = false; env.ssr_enabled = false
	if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
		var cielo: ProceduralSkyMaterial = env.sky.sky_material as ProceduralSkyMaterial
		cielo.sky_top_color = Color(0.22, 0.52, 0.88, 1.0); cielo.sky_horizon_color = Color(0.92, 0.79, 0.58, 1.0)
		cielo.ground_horizon_color = Color(0.68, 0.59, 0.43, 1.0); cielo.ground_bottom_color = Color(0.22, 0.25, 0.18, 1.0)


var _shader_terreno: ShaderMaterial = null


func _aplicar_terreno_pbr() -> void:
	var shader: Shader = load(RUTA_SHADER_TERRENO) as Shader
	var mat_terreno: Material = FabricaTexturasPBR.obtener_material_terreno("cesped_rico")
	if shader != null:
		var pal: Dictionary = FabricaTexturasPBR.obtener_paleta_kaykit_terreno()
		var sm: ShaderMaterial = ShaderMaterial.new()
		sm.shader = shader
		sm.set_shader_parameter("color_cesped", pal["cesped"] as Color); sm.set_shader_parameter("color_pradera", pal["pradera"] as Color)
		sm.set_shader_parameter("color_tierra", pal["tierra"] as Color); sm.set_shader_parameter("color_arena", pal["arena"] as Color)
		sm.set_shader_parameter("tiene_rio", bioma == Bioma.VALLE_RIO); sm.set_shader_parameter("ancho_orilla_rio", 7.2)
		sm.set_shader_parameter("factor_tierra", 0.50 if bioma == Bioma.PASO_MONTANA else 0.34)
		sm.set_shader_parameter("textura_normal_terreno", FabricaTexturasPBR.obtener_normal_terreno("cesped_rico"))
		sm.set_shader_parameter("profundidad_normal", 0.32)
		_shader_terreno = sm; mat_terreno = sm
	for nodo: Node in get_tree().get_nodes_in_group("terreno"):
		var malla: MeshInstance3D = nodo.find_child("MallaTerreno", true, false) as MeshInstance3D
		if malla != null: malla.material_override = mat_terreno


func _mejorar_rio_y_puentes() -> void:
	var raiz: Node = get_parent()
	if raiz == null: return
	var agua: MeshInstance3D = raiz.find_child("AguaVisual", true, false) as MeshInstance3D
	var shader_agua: Shader = load(RUTA_SHADER_AGUA) as Shader
	if agua != null and shader_agua != null:
		var mat_agua: ShaderMaterial = ShaderMaterial.new()
		mat_agua.shader = shader_agua
		agua.material_override = mat_agua
		agua.position.y = 0.015
		agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat_madera: StandardMaterial3D = FabricaTexturasPBR.obtener_material_arquitectura("madera_nordica")
	var mat_piedra: StandardMaterial3D = FabricaTexturasPBR.obtener_material_terreno("roca_montana")
	for nombre: String in ["PuenteOeste", "PuenteEste"]:
		var puente: MeshInstance3D = raiz.find_child(nombre, true, false) as MeshInstance3D
		if puente == null: continue
		puente.material_override = mat_madera
		for lx: float in [-8.6, 8.6]:
			for lz: float in [-4.8, 4.8]:
				PaletasCulturales.caja(puente, Vector3(0.7, 0.85, 0.7), Vector3(lx, 0.42, lz), mat_piedra)


func _estilizar_montanas() -> void:
	var raiz: Node = get_parent()
	if raiz == null: return
	var mat_roca: StandardMaterial3D = FabricaTexturasPBR.obtener_material_terreno("roca_montana")
	var mat_musgo: StandardMaterial3D = FabricaTexturasPBR.obtener_material_terreno("cesped_rico")
	for nombre: String in ["BarreraOeste", "BarreraEste"]:
		var barrera: Node3D = raiz.find_child(nombre, true, false) as Node3D
		if barrera == null: continue
		for hijo: Node in barrera.get_children():
			if hijo is MeshInstance3D: (hijo as MeshInstance3D).material_override = mat_roca
		var offsets_x: Array[float] = [-26.0, -16.0, -6.0, 4.0, 15.0, 26.0]
		for i: int in range(offsets_x.size()):
			var alt: float = 5.6 + float((i * 17) % 4) * 1.4
			var z_off: float = -1.0 if i % 2 == 0 else 1.2
			PaletasCulturales.cilindro(barrera, 0.25, 4.2 + float(i % 2) * 1.1, alt, Vector3(offsets_x[i], alt * 0.5 + 1.2, z_off), mat_roca, 6, Vector3(0.0, float(i * 37), 0.0))
			if i % 2 == 0:
				PaletasCulturales.esfera(barrera, 1.55, 2.0, Vector3(offsets_x[i] + 1.6, 3.6, 2.4), mat_musgo, 6)


func _poblar_decoracion_ambiental() -> void:
	var raiz: Node = get_parent()
	if raiz == null: return
	var deco: Node3D = Node3D.new()
	deco.name = "DecoracionAmbiental"
	raiz.add_child(deco)
	var mat_roca: StandardMaterial3D = FabricaTexturasPBR.obtener_material_terreno("roca_montana")
	var mat_cesped: StandardMaterial3D = FabricaTexturasPBR.obtener_material_terreno("cesped_rico")
	var mat_bronce: StandardMaterial3D = FabricaTexturasPBR.obtener_material_arquitectura("metal_bronce")
	var mat_fuego: StandardMaterial3D = PaletasCulturales.mat_emisivo(Color(1.0, 0.56, 0.14, 1.0), 2.1)
	for nodo: Node in get_tree().get_nodes_in_group("recurso_recolectable"):
		if nodo.name.contains("Mina") and nodo.get_node_or_null("VisualRecursoGLB") == null:
			for h: Node in nodo.get_children():
				if h is MeshInstance3D and h.name.begins_with("Roca"): (h as MeshInstance3D).material_override = mat_roca
	var centros_tierra: PackedVector2Array = PackedVector2Array()
	var radios_tierra: PackedFloat32Array = PackedFloat32Array()
	for nodo: Node in get_tree().get_nodes_in_group(ComponenteSalud.GRUPO_CON_SALUD):
		var ent: Node3D = nodo as Node3D
		if ent is CentroUrbano:
			centros_tierra.append(Vector2(ent.global_position.x, ent.global_position.z))
			radios_tierra.append(8.5)
			_brasero(deco, ent.global_position + Vector3(-3.3, 0.0, 3.2), mat_bronce, mat_fuego)
			_brasero(deco, ent.global_position + Vector3(3.3, 0.0, 3.2), mat_bronce, mat_fuego)
		elif ent is TemploGriego:
			_brasero(deco, ent.global_position + Vector3(-2.4, 0.0, 2.6), mat_bronce, mat_fuego)
			_brasero(deco, ent.global_position + Vector3(2.4, 0.0, 2.6), mat_bronce, mat_fuego)
	for nodo: Node in get_tree().get_nodes_in_group(AsentamientoNeutral.GRUPO_ASENTAMIENTOS):
		if nodo is Node3D:
			var p_a: Vector3 = (nodo as Node3D).global_position
			centros_tierra.append(Vector2(p_a.x, p_a.z))
			radios_tierra.append(6.4)
	if _shader_terreno != null and not centros_tierra.is_empty():
		_shader_terreno.set_shader_parameter("cantidad_centros_tierra", mini(centros_tierra.size(), 6))
		_shader_terreno.set_shader_parameter("centros_tierra", centros_tierra)
		_shader_terreno.set_shader_parameter("radios_tierra", radios_tierra)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4091 + int(bioma) * 97
	for _i: int in range(65):
		var pos: Vector3 = Vector3(rng.randf_range(-82.0, 82.0), 0.0, rng.randf_range(-82.0, 82.0))
		if (bioma == Bioma.VALLE_RIO and absf(pos.z) < 6.2) or pos.distance_to(Vector3(-62.0, 0.0, 62.0)) < 11.0 or pos.distance_to(Vector3(62.0, 0.0, -62.0)) < 11.0:
			continue
		if rng.randf() < 0.36:
			var r: float = rng.randf_range(0.28, 0.62)
			var roca: MeshInstance3D = PaletasCulturales.esfera(deco, r, r * 1.1, Vector3(pos.x, r * 0.35, pos.z), mat_roca, 6)
			roca.rotation_degrees.y = rng.randf_range(0.0, 360.0); roca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			var h: float = rng.randf_range(0.32, 0.60)
			var mata: MeshInstance3D = PaletasCulturales.prisma(deco, Vector3(0.42, h, 0.14), Vector3(pos.x, h * 0.45, pos.z), mat_cesped, Vector3(0.0, rng.randf_range(0.0, 180.0), 0.0))
			mata.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if bioma == Bioma.VALLE_RIO:
		for x_j: int in range(-78, 80, 6):
			if absf(float(x_j) + 28.0) < 11.0 or absf(float(x_j) - 28.0) < 11.0: continue
			for lado_z: float in [-4.9, 4.9]:
				var junco: MeshInstance3D = PaletasCulturales.cilindro(deco, 0.02, 0.06, 1.05, Vector3(float(x_j) + rng.randf_range(-1.2, 1.2), 0.52, lado_z), mat_cesped, 5)
				junco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _brasero(padre: Node3D, pos: Vector3, mat_bronce: Material, mat_fuego: Material) -> void:
	PaletasCulturales.cilindro(padre, 0.24, 0.34, 0.78, Vector3(pos.x, 0.39, pos.z), mat_bronce, 7)
	PaletasCulturales.cilindro(padre, 0.36, 0.20, 0.24, Vector3(pos.x, 0.86, pos.z), mat_bronce, 7)
	PaletasCulturales.prisma(padre, Vector3(0.32, 0.46, 0.32), Vector3(pos.x, 1.12, pos.z), mat_fuego).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
