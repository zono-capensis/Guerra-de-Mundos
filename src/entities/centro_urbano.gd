class_name CentroUrbano
extends StaticBody3D

## Edificio principal de depósito de recursos (grupo "punto_entrega").

const GRUPO_PUNTO_ENTREGA: StringName = &"punto_entrega"

@export var radio_entrega: float = 4.0

@onready var _componente_seleccionable: ComponenteSeleccionable = (
	$ComponenteSeleccionable as ComponenteSeleccionable
)


func _ready() -> void:
	add_to_group(GRUPO_PUNTO_ENTREGA)


func obtener_componente_seleccionable() -> ComponenteSeleccionable:
	return _componente_seleccionable


func obtener_radio_entrega() -> float:
	return radio_entrega
