class_name SistemaNieblaGuerra
extends Node3D

## Niebla de Guerra ligera (Image + ImageTexture) compatible con renderizador Mobile y ocultación de enemigos.

const GRUPO_NIEBLA: StringName = &"sistema_niebla_guerra"
const ESTADO_NO_EXPLORADO: int = 0
const ESTADO_PENUMBRA: int = 128
const ESTADO_ACTIVA: int = 255

@export var tamano_mapa: Vector2 = Vector2(260.0, 260.0)
@export var resolucion_rejilla: int = 96
@export var intervalo_actualizacion: float = 0.2
@export var radio_vision_unidad: float = 10.0
@export var radio_vision_edificio: float = 14.0
@export var altura_plano_niebla: float = 0.08
@export var revelar_todo: bool = false

var _celdas: PackedByteArray = PackedByteArray()
var _imagen: Image = null
var _textura: ImageTexture = null
var _plano_niebla: MeshInstance3D = null
var _acumulador: float = 0.0


func _ready() -> void:
	add_to_group(GRUPO_NIEBLA)
	_inicializar_textura_y_plano()
	call_deferred("actualizar_niebla")


func _process(delta: float) -> void:
	_acumulador += delta
	if _acumulador < maxf(intervalo_actualizacion, 0.05):
		return
	_acumulador = 0.0
	actualizar_niebla()


func actualizar_niebla() -> void:
	if _imagen == null or _textura == null:
		return
	if revelar_todo:
		_celdas.fill(ESTADO_ACTIVA)
	else:
		for i: int in range(_celdas.size()):
			if _celdas[i] == ESTADO_ACTIVA:
				_celdas[i] = ESTADO_PENUMBRA
		for entidad: Node3D in _recolectar_fuentes_vision_aliadas():
			_revelar_circulo(entidad.global_position, _obtener_radio_vision(entidad))
	_imagen.set_data(resolucion_rejilla, resolucion_rejilla, false, Image.FORMAT_L8, _celdas)
	_textura.update(_imagen)
	_actualizar_visibilidad_enemigos()


func establecer_revelar_todo(activo: bool) -> void:
	revelar_todo = activo
	actualizar_niebla()


func obtener_estado_en_posicion(pos_mundo: Vector3) -> int:
	var coord: Vector2i = _mundo_a_celda(pos_mundo)
	var indice: int = coord.y * resolucion_rejilla + coord.x
	if indice < 0 or indice >= _celdas.size():
		return ESTADO_NO_EXPLORADO
	return _celdas[indice]


func esta_en_vision_activa(pos_mundo: Vector3) -> bool:
	return obtener_estado_en_posicion(pos_mundo) == ESTADO_ACTIVA


func es_posicion_explorada(posicion_mundo: Vector3) -> bool:
	return obtener_estado_en_posicion(posicion_mundo) > ESTADO_NO_EXPLORADO


func obtener_celdas_niebla() -> PackedByteArray:
	return _celdas


func obtener_tamano_mapa() -> Vector2:
	return tamano_mapa


func _inicializar_textura_y_plano() -> void:
	var total: int = resolucion_rejilla * resolucion_rejilla
	_celdas.resize(total)
	_celdas.fill(ESTADO_NO_EXPLORADO)
	_imagen = Image.create_from_data(resolucion_rejilla, resolucion_rejilla, false, Image.FORMAT_L8, _celdas)
	_textura = ImageTexture.create_from_image(_imagen)

	var shader: Shader = load("res://assets/materials/niebla_guerra.gdshader") as Shader
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("textura_niebla", _textura)

	var plano_mesh: PlaneMesh = PlaneMesh.new()
	plano_mesh.size = tamano_mapa
	_plano_niebla = MeshInstance3D.new()
	_plano_niebla.name = "PlanoNieblaGuerra"
	_plano_niebla.mesh = plano_mesh
	_plano_niebla.material_override = material
	_plano_niebla.position = Vector3(0.0, altura_plano_niebla, 0.0)
	_plano_niebla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_plano_niebla)


func _recolectar_fuentes_vision_aliadas() -> Array[Node3D]:
	var fuentes: Array[Node3D] = []
	var registrados: Dictionary = {}
	for grupo: StringName in [ComponenteSalud.GRUPO_CON_SALUD, EdificioEnConstruccion.GRUPO_EN_CONSTRUCCION, ComponenteSeleccionable.GRUPO_SELECCIONABLES]:
		for nodo: Node in get_tree().get_nodes_in_group(grupo):
			var entidad: Node3D = (nodo as ComponenteSeleccionable).obtener_entidad_padre() if nodo is ComponenteSeleccionable else (nodo as Node3D)
			if entidad == null or entidad.is_queued_for_deletion() or registrados.has(entidad.get_instance_id()):
				continue
			var eq_loc: int = RedLAN.obtener_jugador_local() if RedLAN != null else 0
			var eq_v: int = BuscadorEntornoRTS.obtener_equipo(entidad)
			if eq_v == eq_loc or (GameState != null and GameState.son_aliados(eq_loc, eq_v)):
				registrados[entidad.get_instance_id()] = true
				fuentes.append(entidad)
	return fuentes


func _actualizar_visibilidad_enemigos() -> void:
	var procesados: Dictionary = {}
	for grupo: StringName in [ComponenteSalud.GRUPO_CON_SALUD, EdificioEnConstruccion.GRUPO_EN_CONSTRUCCION]:
		for nodo: Node in get_tree().get_nodes_in_group(grupo):
			var entidad: Node3D = nodo as Node3D
			if entidad == null or entidad.is_queued_for_deletion() or procesados.has(entidad.get_instance_id()):
				continue
			procesados[entidad.get_instance_id()] = true
			var eq_loc: int = RedLAN.obtener_jugador_local() if RedLAN != null else 0
			var eq_e: int = BuscadorEntornoRTS.obtener_equipo(entidad)
			var es_enemigo: bool = GameState.son_enemigos(eq_loc, eq_e) if GameState != null else (eq_e != eq_loc)
			if not es_enemigo:
				continue
			var estado: int = obtener_estado_en_posicion(entidad.global_position)
			if entidad is StaticBody3D:
				entidad.visible = estado != ESTADO_NO_EXPLORADO
			else:
				entidad.visible = estado == ESTADO_ACTIVA


func _revelar_circulo(centro: Vector3, radio_mundo: float) -> void:
	var c: Vector2i = _mundo_a_celda(centro)
	var escala_x: float = float(resolucion_rejilla) / maxf(tamano_mapa.x, 1.0)
	var escala_z: float = float(resolucion_rejilla) / maxf(tamano_mapa.y, 1.0)
	var r_celdas_x: int = ceili(radio_mundo * escala_x)
	var r_celdas_z: int = ceili(radio_mundo * escala_z)
	var r_sq: float = radio_mundo * radio_mundo
	var min_x: int = maxi(c.x - r_celdas_x, 0)
	var max_x: int = mini(c.x + r_celdas_x, resolucion_rejilla - 1)
	var min_z: int = maxi(c.y - r_celdas_z, 0)
	var max_z: int = mini(c.y + r_celdas_z, resolucion_rejilla - 1)
	for gz: int in range(min_z, max_z + 1):
		var dz: float = (float(gz) + 0.5) / escala_z - tamano_mapa.y * 0.5 - centro.z
		var dz_sq: float = dz * dz
		var fila: int = gz * resolucion_rejilla
		for gx: int in range(min_x, max_x + 1):
			var dx: float = (float(gx) + 0.5) / escala_x - tamano_mapa.x * 0.5 - centro.x
			if dx * dx + dz_sq <= r_sq:
				_celdas[fila + gx] = ESTADO_ACTIVA


func _mundo_a_celda(pos: Vector3) -> Vector2i:
	var ux: float = (pos.x + tamano_mapa.x * 0.5) / maxf(tamano_mapa.x, 1.0)
	var uz: float = (pos.z + tamano_mapa.y * 0.5) / maxf(tamano_mapa.y, 1.0)
	var cx: int = clampi(int(floor(ux * float(resolucion_rejilla))), 0, resolucion_rejilla - 1)
	var cz: int = clampi(int(floor(uz * float(resolucion_rejilla))), 0, resolucion_rejilla - 1)
	return Vector2i(cx, cz)


func _obtener_radio_vision(entidad: Node3D) -> float:
	var valor: Variant = entidad.get("radio_vision")
	if valor != null:
		return float(valor)
	return radio_vision_edificio if entidad is StaticBody3D else radio_vision_unidad
