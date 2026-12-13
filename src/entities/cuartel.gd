class_name Cuartel
extends StaticBody3D

## Edificio militar que permite entrenar Hoplitas y Arqueros mediante ComponenteEntrenamiento.

@export var equipo_id: int = 0

@onready var _seleccionable: ComponenteSeleccionable = $ComponenteSeleccionable as ComponenteSeleccionable
@onready var _salud: ComponenteSalud = $ComponenteSalud as ComponenteSalud
@onready var _entrenamiento: ComponenteEntrenamiento = $ComponenteEntrenamiento as ComponenteEntrenamiento


func _ready() -> void:
	BuscadorEntornoRTS.aplicar_tinte_equipo(self, equipo_id)


func obtener_componente_seleccionable() -> ComponenteSeleccionable:
	return _seleccionable


func obtener_componente_salud() -> ComponenteSalud:
	return _salud


func obtener_componente_entrenamiento() -> ComponenteEntrenamiento:
	return _entrenamiento
