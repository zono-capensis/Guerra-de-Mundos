class_name Casa
extends StaticBody3D

## Edificio residencial que aporta capacidad de población (+5) a su equipo.

@export var equipo_id: int = 0
@export var aporte_poblacion: int = 5

var _capacidad_registrada: bool = false


func _ready() -> void:
	BuscadorEntornoRTS.aplicar_tinte_equipo(self, equipo_id)
	if equipo_id >= 0 and ResourceManager != null:
		ResourceManager.agregar_capacidad_poblacion(aporte_poblacion, equipo_id)
		_capacidad_registrada = true


func _exit_tree() -> void:
	if _capacidad_registrada and ResourceManager != null:
		ResourceManager.remover_capacidad_poblacion(aporte_poblacion, equipo_id)
		_capacidad_registrada = false
