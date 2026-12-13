class_name Granja
extends StaticBody3D

## Parcela cultivable infinita de Comida al ras del suelo: transitable y admite máximo 1 aldeano.

const GRUPO_GRANJAS: StringName = &"granjas_cultivables"

@export var equipo_id: int = 0
@export var radio_vision: float = 6.0

var aldeano_asignado: Node3D = null


func _ready() -> void:
	add_to_group(GRUPO_GRANJAS)
	collision_layer = 4
	collision_mask = 0
	BuscadorEntornoRTS.aplicar_tinte_equipo(self, equipo_id)


func esta_libre_para(aldeano: Node3D) -> bool:
	_depurar_asignacion()
	return aldeano_asignado == null or aldeano_asignado == aldeano


func asignar_aldeano(aldeano: Node3D) -> bool:
	if aldeano == null or not is_instance_valid(aldeano):
		return false
	if BuscadorEntornoRTS.obtener_equipo(aldeano) != equipo_id:
		return false
	if not esta_libre_para(aldeano):
		return false
	aldeano_asignado = aldeano
	return true


func liberar_aldeano(aldeano: Node3D) -> void:
	if aldeano_asignado == aldeano:
		aldeano_asignado = null


static func buscar_granja_libre_cercana(
	arbol: SceneTree,
	origen: Vector3,
	equipo: int,
	aldeano: Node3D,
	radio_max: float = INF
) -> Granja:
	if arbol == null:
		return null
	var mejor: Granja = null
	var menor_sq: float = radio_max * radio_max if is_finite(radio_max) else INF
	for nodo: Node in arbol.get_nodes_in_group(GRUPO_GRANJAS):
		var g: Granja = nodo as Granja
		if g == null or not is_instance_valid(g) or g.is_queued_for_deletion():
			continue
		if g.equipo_id != equipo or not g.esta_libre_para(aldeano):
			continue
		var d_sq: float = origen.distance_squared_to(g.global_position)
		if d_sq < menor_sq:
			menor_sq = d_sq
			mejor = g
	return mejor


static func resolver_para_aldeano(granja: Granja, aldeano: Node3D) -> Granja:
	if granja == null or aldeano == null:
		return null
	var eq: int = BuscadorEntornoRTS.obtener_equipo(aldeano)
	if granja.equipo_id == eq and granja.asignar_aldeano(aldeano):
		return granja
	var alternativa: Granja = buscar_granja_libre_cercana(granja.get_tree(), granja.global_position, eq, aldeano)
	if alternativa != null and alternativa.asignar_aldeano(aldeano):
		return alternativa
	return null


func _depurar_asignacion() -> void:
	if aldeano_asignado == null:
		return
	if not is_instance_valid(aldeano_asignado) or aldeano_asignado.is_queued_for_deletion():
		aldeano_asignado = null
		return
	var salud: ComponenteSalud = BuscadorEntornoRTS.buscar_componente_salud(aldeano_asignado)
	if salud != null and not salud.esta_vivo():
		aldeano_asignado = null
