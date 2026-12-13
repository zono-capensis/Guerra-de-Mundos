class_name Casa
extends StaticBody3D

## Edificio residencial que aporta capacidad de población (+5) al jugador.

@export var equipo_id: int = 0
@export var aporte_poblacion: int = 5

var _capacidad_registrada: bool = false


func _ready() -> void:
	if equipo_id == 0 and ResourceManager != null:
		ResourceManager.agregar_capacidad_poblacion(aporte_poblacion)
		_capacidad_registrada = true


func _exit_tree() -> void:
	if _capacidad_registrada and ResourceManager != null:
		ResourceManager.remover_capacidad_poblacion(aporte_poblacion)
		_capacidad_registrada = false
