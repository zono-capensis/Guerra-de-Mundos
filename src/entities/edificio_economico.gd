class_name EdificioEconomico
extends StaticBody3D

## Edificio económico de depósito e investigación (Granero, Almacén) con soporte de equipo y visión.

@export var equipo_id: int = 0
@export var radio_vision: float = 10.0


func _ready() -> void:
	BuscadorEntornoRTS.aplicar_tinte_equipo(self, equipo_id)
