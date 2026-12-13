class_name PobladorMapaRTS
extends Node3D

## Poblador procedural determinista por 3 anillos para mapas de 180x180 m sin obstruir bases ni pasos.

const RUTA_ARBOL: String = "res://src/entities/arbol.tscn"
const RUTA_MINA: String = "res://src/entities/mina_oro.tscn"
const RUTA_ARBUSTO: String = "res://src/entities/arbusto_comida.tscn"
const RUTA_ANIMAL: String = "res://src/entities/animal_cazable.tscn"

@export_enum("Llanura", "PasoMontana", "ValleRio") var bioma: int = 0
@export var semilla: int = 2026
@export var base_jugador: Vector3 = Vector3(-62.0, 0.0, 62.0)
@export var base_ia: Vector3 = Vector3(62.0, 0.0, -62.0)

var _ps_arbol: PackedScene = null
var _ps_mina: PackedScene = null
var _ps_arbusto: PackedScene = null
var _ps_animal: PackedScene = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _ocupadas: Array[Vector3] = []
var _evitar_edificios: Array[Vector3] = []
var _contador_id: int = 0


func _ready() -> void:
	_ps_arbol = load(RUTA_ARBOL) as PackedScene
	_ps_mina = load(RUTA_MINA) as PackedScene
	_ps_arbusto = load(RUTA_ARBUSTO) as PackedScene
	_ps_animal = load(RUTA_ANIMAL) as PackedScene
	_rng.seed = semilla + bioma * 97
	_recolectar_zonas_prohibidas()
	_poblar_anillo_1_base(self, base_jugador, Vector3(-1.0, 0.0, 1.0))
	_poblar_anillo_1_base(self, base_ia, Vector3(1.0, 0.0, -1.0))
	_poblar_anillo_2_intermedio(self)
	_poblar_anillo_3_centro(self)
	_poblar_manadas_fauna(self)


func _recolectar_zonas_prohibidas() -> void:
	_evitar_edificios = [base_jugador, base_ia]
	var region: Node = get_parent().get_parent() if get_parent() != null else null
	var edificios: Node = region.get_node_or_null("Edificios") if region != null else null
	if edificios != null:
		for hijo: Node in edificios.get_children():
			if hijo is Node3D:
				_evitar_edificios.append((hijo as Node3D).position)
	for hermano: Node in get_parent().get_children():
		if hermano != self and hermano is Node3D:
			_ocupadas.append((hermano as Node3D).position)


func _poblar_anillo_1_base(padre: Node3D, centro: Vector3, dir_fondo: Vector3) -> void:
	var dir_f: Vector3 = Vector3(dir_fondo.x, 0.0, dir_fondo.z).normalized()
	var lateral: Vector3 = Vector3(-dir_f.z, 0.0, dir_f.x)
	_crear_bosque(padre, centro + dir_f * 15.5, 12, 5.8, "ArbolAnillo1")
	for k: int in range(3):
		var pos_b: Vector3 = centro + lateral * (11.5 + float(k) * 2.2) + dir_f * (2.0 + float(k % 2) * 2.6)
		_instanciar_recurso(padre, _ps_arbusto, pos_b, 350, 1.0, "ArbustoAnillo1")
	var pos_m: Vector3 = centro - lateral * 13.5 - dir_f * 1.5
	_instanciar_recurso(padre, _ps_mina, pos_m, 1200, 1.0, "MinaAnillo1")


func _poblar_anillo_2_intermedio(padre: Node3D) -> void:
	var bosquecillos: Array[Vector3] = [
		Vector3(-56.0, 0.0, 18.0), Vector3(56.0, 0.0, -18.0),
		Vector3(-22.0, 0.0, 56.0), Vector3(22.0, 0.0, -56.0),
	]
	for b: Vector3 in bosquecillos:
		_crear_bosque(padre, b, 9, 5.2, "ArbolAnillo2")
	var grupos_bayas: Array[Vector3] = [
		Vector3(-54.0, 0.0, -34.0), Vector3(54.0, 0.0, 34.0),
		Vector3(-24.0, 0.0, 34.0), Vector3(24.0, 0.0, -34.0),
	]
	for g: Vector3 in grupos_bayas:
		for k: int in range(3):
			var off: Vector3 = Vector3(cos(float(k) * 2.1) * 2.4, 0.0, sin(float(k) * 2.1) * 2.4)
			_instanciar_recurso(padre, _ps_arbusto, g + off, 350, 1.0, "ArbustoAnillo2")
	var minas_med: Array[Vector3] = [
		Vector3(-44.0, 0.0, -48.0), Vector3(44.0, 0.0, 48.0),
		Vector3(-38.0, 0.0, 22.0), Vector3(38.0, 0.0, -22.0),
	]
	for m: Vector3 in minas_med:
		_instanciar_recurso(padre, _ps_mina, m, 1500, 1.08, "MinaAnillo2")


func _poblar_anillo_3_centro(padre: Node3D) -> void:
	var minas_ricas: Array[Vector3] = [Vector3(0.0, 0.0, 0.0), Vector3(-16.0, 0.0, -14.0), Vector3(16.0, 0.0, 14.0)]
	var bosques_centro: Array[Vector3] = [Vector3(-24.0, 0.0, -22.0), Vector3(24.0, 0.0, 22.0)]
	if bioma == 1:
		minas_ricas = [Vector3(0.0, 0.0, 0.0), Vector3(-13.0, 0.0, 15.0), Vector3(13.0, 0.0, -15.0)]
		bosques_centro = [Vector3(-28.0, 0.0, 26.0), Vector3(28.0, 0.0, -26.0)]
	elif bioma == 2:
		minas_ricas = [Vector3(0.0, 0.0, 16.0), Vector3(-28.0, 0.0, 15.0), Vector3(28.0, 0.0, -15.0)]
		bosques_centro = [Vector3(-12.0, 0.0, -22.0), Vector3(12.0, 0.0, 22.0)]
	for m: Vector3 in minas_ricas:
		_instanciar_recurso(padre, _ps_mina, m, 2500, 1.24, "MinaRicaCentro")
	for bc: Vector3 in bosques_centro:
		_crear_bosque(padre, bc, 10, 5.6, "ArbolCentro")


func _poblar_manadas_fauna(padre: Node3D) -> void:
	if _ps_animal == null: return
	var centros: Array[Vector3] = [
		base_jugador + Vector3(16.0, 0.0, -14.0),
		base_ia + Vector3(-16.0, 0.0, 14.0),
		Vector3(-34.0, 0.0, -24.0),
		Vector3(34.0, 0.0, 24.0),
		Vector3(0.0, 0.0, 38.0),
	]
	for i: int in range(centros.size()):
		for k: int in range(3):
			var off: Vector3 = Vector3(cos(float(k) * 2.1) * 2.6, 0.0, sin(float(k) * 2.1) * 2.6)
			var pos: Vector3 = centros[i] + off
			if not _es_posicion_valida(pos): continue
			var animal: AnimalCazable = _ps_animal.instantiate() as AnimalCazable
			if animal == null: continue
			_contador_id += 1
			animal.name = "Fauna_%d" % _contador_id
			animal.especie = i % 2
			animal.position = Vector3(pos.x, 0.0, pos.z)
			padre.add_child(animal)
			_ocupadas.append(animal.position)


func _crear_bosque(padre: Node3D, centro: Vector3, cantidad: int, radio: float, prefijo: String) -> void:
	var creados: int = 0
	for intento: int in range(cantidad * 4):
		if creados >= cantidad:
			break
		var ang: float = _rng.randf_range(0.0, TAU)
		var dist: float = sqrt(_rng.randf()) * radio
		var pos: Vector3 = centro + Vector3(cos(ang) * dist, 0.0, sin(ang) * dist)
		if _instanciar_recurso(padre, _ps_arbol, pos, 250, _rng.randf_range(0.92, 1.14), prefijo):
			creados += 1


func _instanciar_recurso(padre: Node3D, escena: PackedScene, pos: Vector3, cantidad: int, escala: float, prefijo: String) -> bool:
	if escena == null or not _es_posicion_valida(pos):
		return false
	var nodo: Node3D = escena.instantiate() as Node3D
	if nodo == null:
		return false
	_contador_id += 1
	nodo.name = "%s_%d" % [prefijo, _contador_id]
	nodo.position = Vector3(pos.x, 0.0, pos.z)
	nodo.rotation.y = _rng.randf_range(0.0, TAU)
	if not is_equal_approx(escala, 1.0):
		nodo.scale = Vector3.ONE * escala
	var comp: ComponenteRecurso = nodo.get_node_or_null("ComponenteRecurso") as ComponenteRecurso
	if comp != null:
		comp.cantidad_actual = cantidad
	padre.add_child(nodo)
	_ocupadas.append(nodo.position)
	return true


func _es_posicion_valida(pos: Vector3) -> bool:
	if absf(pos.x) > 82.0 or absf(pos.z) > 82.0:
		return false
	if bioma == 2 and absf(pos.z) < 10.5:
		return false
	if bioma == 1 and absf(pos.z) < 12.5 and absf(pos.x) > 15.0:
		return false
	for ed: Vector3 in _evitar_edificios:
		if Vector2(pos.x - ed.x, pos.z - ed.z).length() < 9.2:
			return false
	for oc: Vector3 in _ocupadas:
		if Vector2(pos.x - oc.x, pos.z - oc.z).length() < 2.6:
			return false
	return true
