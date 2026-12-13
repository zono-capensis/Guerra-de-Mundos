class_name CentroUrbano
extends StaticBody3D

## Edificio principal de depósito, población (+5) y entrenamiento de Aldeanos por equipo.

const GRUPO_PUNTO_ENTREGA: StringName = &"punto_entrega"

@export var equipo_id: int = 0
@export var aporte_poblacion: int = 5
@export var radio_entrega: float = 4.0

@onready var _componente_seleccionable: ComponenteSeleccionable = $ComponenteSeleccionable as ComponenteSeleccionable
@onready var _componente_entrenamiento: ComponenteEntrenamiento = $ComponenteEntrenamiento as ComponenteEntrenamiento

var _capacidad_registrada: bool = false


func _ready() -> void:
	add_to_group(GRUPO_PUNTO_ENTREGA)
	BuscadorEntornoRTS.aplicar_tinte_equipo(self, equipo_id)
	if equipo_id >= 0 and ResourceManager != null:
		ResourceManager.agregar_capacidad_poblacion(aporte_poblacion, equipo_id)
		_capacidad_registrada = true


func _exit_tree() -> void:
	if _capacidad_registrada and ResourceManager != null:
		ResourceManager.remover_capacidad_poblacion(aporte_poblacion, equipo_id)
		_capacidad_registrada = false


func obtener_componente_seleccionable() -> ComponenteSeleccionable:
	return _componente_seleccionable


func obtener_componente_entrenamiento() -> ComponenteEntrenamiento:
	return _componente_entrenamiento


func obtener_radio_entrega() -> float:
	return radio_entrega
