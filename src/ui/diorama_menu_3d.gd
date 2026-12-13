class_name DioramaMenu3D
extends Node3D

## Diorama 3D en vivo para el menú principal usando modelos KayKit con luz dorada y cámara orbital.

@onready var _pivote: Node3D = $PivoteCamara as Node3D

var _llamas_antorcha: Array[Node3D] = []
var _tiempo: float = 0.0


func _ready() -> void:
	_construir_isla_hex()
	_construir_aldea_kaykit()
	_construir_antorchas()


func _process(delta: float) -> void:
	_tiempo += delta
	if _pivote != null:
		_pivote.rotation.y += delta * 0.16
	for i: int in range(_llamas_antorcha.size()):
		var llama: Node3D = _llamas_antorcha[i]
		if is_instance_valid(llama):
			var pulso: float = 1.0 + sin(_tiempo * 7.5 + float(i) * 1.9) * 0.14
			llama.scale = Vector3(1.0, pulso, 1.0)


func _construir_isla_hex() -> void:
	var ps_cesped: PackedScene = load("res://assets/models/terrain/hex_cesped.glb") as PackedScene
	var ps_camino: PackedScene = load("res://assets/models/terrain/hex_camino.glb") as PackedScene
	var ps_montana: PackedScene = load("res://assets/models/terrain/hex_montana.glb") as PackedScene
	if ps_cesped == null:
		return
	var isla: Node3D = Node3D.new()
	isla.name = "IslaDiorama"
	add_child(isla)
	var esc: float = 2.0
	var dx: float = 2.0 * esc
	var dz: float = 2.3094 * esc * 0.75
	for r: int in range(-4, 5):
		var off_x: float = dx * 0.5 if (absi(r) % 2) == 1 else 0.0
		for c: int in range(-4, 5):
			var pos: Vector3 = Vector3(float(c) * dx + off_x, 0.0, float(r) * dz)
			var dist: float = Vector2(pos.x, pos.z).length()
			if dist > 16.5:
				continue
			var es_cam: bool = dist < 4.5 or (absf(pos.x) < 2.2 and pos.z > 0.0 and pos.z < 11.0)
			var ps: PackedScene = ps_camino if (es_cam and ps_camino != null) else ps_cesped
			var hex: Node3D = ps.instantiate() as Node3D
			hex.scale = Vector3.ONE * esc
			hex.position = pos
			isla.add_child(hex)
			if dist > 13.0 and ps_montana != null and ((r + c) % 2 == 0):
				var m: Node3D = ps_montana.instantiate() as Node3D
				m.scale = Vector3(esc, esc * 1.35, esc)
				m.position = pos
				m.rotation.y = float((r * 7 + c * 3) % 6) * (PI / 3.0)
				isla.add_child(m)


func _construir_aldea_kaykit() -> void:
	var aldea: Node3D = Node3D.new()
	aldea.name = "AldeaDiorama"
	add_child(aldea)
	_colocar(aldea, "centro_urbano", "buildings", 0, Vector3(-1.2, 0.0, -1.0), 0.35)
	_colocar(aldea, "casa", "buildings", 0, Vector3(-6.2, 0.0, 2.2), 0.9)
	_colocar(aldea, "casa", "buildings", 0, Vector3(4.8, 0.0, -4.4), -0.7)
	_colocar(aldea, "torre", "buildings", 0, Vector3(5.6, 0.0, 3.6), -0.4)
	_colocar(aldea, "mercado", "buildings", 0, Vector3(-5.2, 0.0, -5.6), 0.5)
	for pos_a: Vector3 in [
		Vector3(-9.8, 0.0, -2.0), Vector3(-8.4, 0.0, 6.2), Vector3(8.5, 0.0, -1.8),
		Vector3(7.4, 0.0, 7.2), Vector3(-2.4, 0.0, -9.2), Vector3(3.2, 0.0, -9.6),
	]:
		_colocar(aldea, "arbol", "resources", -1, pos_a, pos_a.x * 0.5)
	_colocar(aldea, "hoplita", "units", 0, Vector3(1.6, 0.0, 3.8), -0.3)
	_colocar(aldea, "hoplita", "units", 0, Vector3(-2.2, 0.0, 4.6), 0.4)
	_colocar(aldea, "aldeano", "units", 0, Vector3(-3.0, 0.0, 1.4), 1.1)
	_colocar(aldea, "aldeano", "units", 0, Vector3(2.4, 0.0, 0.4), -1.2)


func _colocar(padre: Node3D, clave: String, cat: String, eq: int, pos: Vector3, rot_y: float) -> void:
	var m: Node3D = CargadorModelosGLB.intentar_cargar_modelo(clave, cat, eq, null)
	if m == null:
		return
	m.position = pos
	m.rotation.y = rot_y
	padre.add_child(m)


func _construir_antorchas() -> void:
	var mat_bronce: StandardMaterial3D = FabricaTexturasPBR.obtener_material_arquitectura("metal_bronce")
	var mat_fuego: StandardMaterial3D = PaletasCulturales.mat_emisivo(Color(1.0, 0.58, 0.16, 1.0), 2.4)
	for pos: Vector3 in [Vector3(-3.4, 0.0, 2.2), Vector3(1.4, 0.0, 2.2), Vector3(3.6, 0.0, 5.2)]:
		PaletasCulturales.cilindro(self, 0.18, 0.26, 0.95, Vector3(pos.x, 0.47, pos.z), mat_bronce, 7)
		var llama: MeshInstance3D = PaletasCulturales.prisma(self, Vector3(0.32, 0.52, 0.32), Vector3(pos.x, 1.15, pos.z), mat_fuego)
		llama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_llamas_antorcha.append(llama)
