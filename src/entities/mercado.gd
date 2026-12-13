class_name Mercado
extends StaticBody3D

## Mercado comercial (Edad Clásica): trueque dinámico de recursos y entrenamiento de Caravanas de Llamas.

@export var equipo_id: int = 0
@export var radio_vision: float = 10.0


func _ready() -> void:
	BuscadorEntornoRTS.aplicar_tinte_equipo(self, equipo_id)
