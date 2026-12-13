class_name PobladorMapaRTS
extends Node3D

## Poblador determinista para mapas épicos de 260x260 m: 4 esquinas, 4 Asentamientos y recursos ricos.

const RUTA_ARBOL: String = "res://src/entities/arbol.tscn"
const RUTA_MINA: String = "res://src/entities/mina_oro.tscn"
const RUTA_ARBUSTO: String = "res://src/entities/arbusto_comida.tscn"
const RUTA_ANIMAL: String = "res://src/entities/animal_cazable.tscn"
const RUTA_ASENTAMIENTO: String = "res://src/entities/asentamiento_neutral.tscn"

const BASES_5: Array[Vector3] = [
	Vector3(-92.0, 0.0, 92.0), Vector3(92.0, 0.0, 92.0),
	Vector3(92.0, 0.0, -92.0), Vector3(-92.0, 0.0, -92.0),
	Vector3(0.0, 0.0, -104.0),
]
const ASENTAMIENTOS_4: Array[Vector3] = [
	Vector3(-46.0, 0.0, 34.0), Vector3(46.0, 0.0, -34.0),
	Vector3(-46.0, 0.0, -34.0), Vector3(46.0, 0.0, 34.0),
]

@export_enum("Llanura", "PasoMontana", "ValleRio") var bioma: int = 0
@export var semilla: int = 2026

var _ps_arbol: PackedScene = null
var _ps_mina: PackedScene = null
var _ps_arbusto: PackedScene = null
var _ps_animal: PackedScene = null
var _ps_asentamiento: PackedScene = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _ocupadas: Array[Vector3] = []
var _evitar_edificios: Array[Vector3] = []
var _contador_id: int = 0


func _ready() -> void:
	_ps_arbol = load(RUTA_ARBOL) as PackedScene
	_ps_mina = load(RUTA_MINA) as PackedScene
	_ps_arbusto = load(RUTA_ARBUSTO) as PackedScene
	_ps_animal = load(RUTA_ANIMAL) as PackedScene
	_ps_asentamiento = load(RUTA_ASENTAMIENTO) as PackedScene
	_rng.seed = semilla + bioma * 97
	_asegurar_cuatro_asentamientos()
	_recolectar_zonas_prohibidas()
	for base: Vector3 in BASES_5:
		var dir_f: Vector3 = Vector3(signf(base.x), 0.0, signf(base.z))
		if dir_f.length_squared() < 0.01: dir_f = Vector3(0.0, 0.0, -1.0)
		_poblar_anillo_1_base(self, base, dir_f)
	_poblar_anillo_2_intermedio(self)
	_poblar_anillo_3_centro(self)
	_poblar_manadas_fauna(self)


func _asegurar_cuatro_asentamientos() -> void:
	var region: Node = get_parent().get_parent() if get_parent() != null else null
	var edificios: Node = region.get_node_or_null("Edificios") if region != null else null
	if edificios == null or _ps_asentamiento == null: return
	var existentes: Array[Node3D] = []
	for h: Node in edificios.get_children():
		if h is AsentamientoNeutral: existentes.append(h as Node3D)
	for i: int in range(ASENTAMIENTOS_4.size()):
		if i < existentes.size():
			existentes[i].position = ASENTAMIENTOS_4[i]
		else:
			var a: Node3D = _ps_asentamiento.instantiate() as Node3D
			a.name = "AsentamientoNeutral%d" % (i + 1)
			a.position = ASENTAMIENTOS_4[i]
			edificios.add_child.call_deferred(a)


func _recolectar_zonas_prohibidas() -> void:
	_evitar_edificios = BASES_5.duplicate()
	for pos_a: Vector3 in ASENTAMIENTOS_4: _evitar_edificios.append(pos_a)
	for hermano: Node in get_parent().get_children():
		if hermano != self and hermano is Node3D: _ocupadas.append((hermano as Node3D).position)


func _poblar_anillo_1_base(padre: Node3D, centro: Vector3, dir_fondo: Vector3) -> void:
	var df: Vector3 = Vector3(dir_fondo.x, 0.0, dir_fondo.z).normalized()
	var lat: Vector3 = Vector3(-df.z, 0.0, df.x)
	_crear_bosque(padre, centro + df * 18.0, 16, 7.2, "ArbolAnillo1")
	_crear_bosque(padre, centro + lat * 22.0, 10, 6.0, "ArbolFlanco")
	for k: int in range(4):
		var pos_b: Vector3 = centro + lat * (12.0 + float(k) * 2.4) + df * (2.0 + float(k % 2) * 2.8)
		_instanciar_recurso(padre, _ps_arbusto, pos_b, 400, 1.0, "ArbustoAnillo1")
	_instanciar_recurso(padre, _ps_mina, centro - lat * 14.5 - df * 1.5, 1600, 1.04, "MinaAnillo1")
	_instanciar_recurso(padre, _ps_mina, centro - df * 22.0 + lat * 12.0, 1800, 1.08, "MinaBase2")


func _poblar_anillo_2_intermedio(padre: Node3D) -> void:
	var bosq: Array[Vector3] = [
		Vector3(-82.0, 0.0, 26.0), Vector3(82.0, 0.0, -26.0), Vector3(-82.0, 0.0, -26.0), Vector3(82.0, 0.0, 26.0),
		Vector3(-28.0, 0.0, 78.0), Vector3(28.0, 0.0, -78.0), Vector3(28.0, 0.0, 78.0), Vector3(-28.0, 0.0, -78.0),
	]
	for b: Vector3 in bosq: _crear_bosque(padre, b, 12, 6.5, "ArbolAnillo2")
	var bayas: Array[Vector3] = [
		Vector3(-66.0, 0.0, 56.0), Vector3(66.0, 0.0, -56.0), Vector3(-66.0, 0.0, -56.0), Vector3(66.0, 0.0, 56.0),
		Vector3(0.0, 0.0, 66.0), Vector3(0.0, 0.0, -66.0),
	]
	for g: Vector3 in bayas:
		for k: int in range(4):
			_instanciar_recurso(padre, _ps_arbusto, g + Vector3(cos(float(k) * 1.57) * 2.6, 0.0, sin(float(k) * 1.57) * 2.6), 400, 1.0, "ArbustoAnillo2")
	var minas: Array[Vector3] = [
		Vector3(-68.0, 0.0, 22.0), Vector3(68.0, 0.0, -22.0), Vector3(-68.0, 0.0, -22.0), Vector3(68.0, 0.0, 22.0),
		Vector3(-22.0, 0.0, 56.0), Vector3(22.0, 0.0, -56.0), Vector3(22.0, 0.0, 56.0), Vector3(-22.0, 0.0, -56.0),
	]
	for m: Vector3 in minas: _instanciar_recurso(padre, _ps_mina, m, 2000, 1.12, "MinaAnillo2")


func _poblar_anillo_3_centro(padre: Node3D) -> void:
	var minas_c: Array[Vector3] = [Vector3(0.0, 0.0, 0.0), Vector3(-20.0, 0.0, -18.0), Vector3(20.0, 0.0, 18.0), Vector3(-20.0, 0.0, 18.0), Vector3(20.0, 0.0, -18.0)]
	var bosq_c: Array[Vector3] = [Vector3(-34.0, 0.0, -14.0), Vector3(34.0, 0.0, 14.0), Vector3(-16.0, 0.0, 34.0), Vector3(16.0, 0.0, -34.0)]
	if bioma == 2:
		minas_c = [Vector3(0.0, 0.0, 20.0), Vector3(0.0, 0.0, -20.0), Vector3(-42.0, 0.0, 20.0), Vector3(42.0, 0.0, -20.0)]
	for m: Vector3 in minas_c: _instanciar_recurso(padre, _ps_mina, m, 3000, 1.26, "MinaRicaCentro")
	for bc: Vector3 in bosq_c: _crear_bosque(padre, bc, 12, 6.4, "ArbolCentro")


func _poblar_manadas_fauna(padre: Node3D) -> void:
	if _ps_animal == null: return
	var centros: Array[Vector3] = [
		Vector3(-74.0, 0.0, 74.0), Vector3(74.0, 0.0, 74.0), Vector3(74.0, 0.0, -74.0), Vector3(-74.0, 0.0, -74.0),
		Vector3(-28.0, 0.0, 22.0), Vector3(28.0, 0.0, -22.0), Vector3(0.0, 0.0, 48.0), Vector3(0.0, 0.0, -48.0),
	]
	for i: int in range(centros.size()):
		for k: int in range(3):
			var pos: Vector3 = centros[i] + Vector3(cos(float(k) * 2.1) * 2.8, 0.0, sin(float(k) * 2.1) * 2.8)
			if not _es_posicion_valida(pos): continue
			var animal: AnimalCazable = _ps_animal.instantiate() as AnimalCazable
			if animal == null: continue
			_contador_id += 1; animal.name = "Fauna_%d" % _contador_id; animal.especie = i % 2
			animal.position = Vector3(pos.x, 0.0, pos.z)
			var comp: ComponenteRecurso = animal.get_node_or_null("ComponenteRecurso") as ComponenteRecurso
			if comp != null: comp.cantidad_actual = 500
			padre.add_child(animal); _ocupadas.append(animal.position)


func _crear_bosque(padre: Node3D, centro: Vector3, cantidad: int, radio: float, prefijo: String) -> void:
	var creados: int = 0
	for _i: int in range(cantidad * 4):
		if creados >= cantidad: break
		var ang: float = _rng.randf_range(0.0, TAU)
		var pos: Vector3 = centro + Vector3(cos(ang), 0.0, sin(ang)) * (sqrt(_rng.randf()) * radio)
		if _instanciar_recurso(padre, _ps_arbol, pos, 300, _rng.randf_range(0.92, 1.16), prefijo):
			creados += 1


func _instanciar_recurso(padre: Node3D, escena: PackedScene, pos: Vector3, cantidad: int, escala: float, prefijo: String) -> bool:
	if escena == null or not _es_posicion_valida(pos): return false
	var nodo: Node3D = escena.instantiate() as Node3D
	if nodo == null: return false
	_contador_id += 1; nodo.name = "%s_%d" % [prefijo, _contador_id]
	nodo.position = Vector3(pos.x, 0.0, pos.z); nodo.rotation.y = _rng.randf_range(0.0, TAU)
	if not is_equal_approx(escala, 1.0): nodo.scale = Vector3.ONE * escala
	var comp: ComponenteRecurso = nodo.get_node_or_null("ComponenteRecurso") as ComponenteRecurso
	if comp != null: comp.cantidad_actual = cantidad
	padre.add_child(nodo); _ocupadas.append(nodo.position)
	return true


func _es_posicion_valida(pos: Vector3) -> bool:
	if absf(pos.x) > 120.0 or absf(pos.z) > 120.0: return false
	if bioma == 2 and absf(pos.z) < 12.0: return false
	if bioma == 1 and absf(pos.z) < 14.0 and absf(pos.x) > 18.0 and absf(pos.x) < 106.0: return false
	for ed: Vector3 in _evitar_edificios:
		if Vector2(pos.x - ed.x, pos.z - ed.z).length() < 10.5: return false
	for oc: Vector3 in _ocupadas:
		if Vector2(pos.x - oc.x, pos.z - oc.z).length() < 2.8: return false
	return true
