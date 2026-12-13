class_name ComponentePuntoEntrega
extends Node

## Define qué tipos de recurso puede depositar un aldeano en este edificio operativo.

const GRUPO_PUNTO_ENTREGA: StringName = &"punto_entrega_recursos"

@export var acepta_comida: bool = false
@export var acepta_madera: bool = false
@export var acepta_oro: bool = false
@export var radio_entrega: float = 3.4


func _ready() -> void:
	var padre: Node = get_parent()
	if padre != null and not (padre is EdificioEnConstruccion):
		if not padre.is_in_group(GRUPO_PUNTO_ENTREGA):
			padre.add_to_group(GRUPO_PUNTO_ENTREGA)


func acepta_tipo_recurso(tipo_recurso: int) -> bool:
	var padre: Node3D = get_parent() as Node3D
	if padre == null or not is_instance_valid(padre) or padre.is_queued_for_deletion():
		return false
	if padre is EdificioEnConstruccion:
		return false
	var salud: ComponenteSalud = BuscadorEntornoRTS.buscar_componente_salud(padre)
	if salud != null and not salud.esta_vivo():
		return false
	match tipo_recurso:
		ResourceManager.TipoRecurso.COMIDA:
			return acepta_comida
		ResourceManager.TipoRecurso.MADERA:
			return acepta_madera
		ResourceManager.TipoRecurso.ORO:
			return acepta_oro
	return false


func obtener_radio_entrega() -> float:
	return radio_entrega
