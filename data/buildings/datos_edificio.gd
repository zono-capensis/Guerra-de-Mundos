class_name DatosEdificio
extends Resource

## Ficha de datos (Data-Driven) que define costos, huella, trabajo y escena final de un edificio.

@export var id_edificio: String = ""
@export var nombre_visible: String = ""
@export var costo_madera: int = 0
@export var costo_oro: int = 0
@export var costo_comida: int = 0
@export var trabajo_total: float = 8.0
@export var salud_maxima: float = 350.0
@export var edad_requerida: int = 0
@export var es_granja_cultivable: bool = false
@export var tamano_huella: Vector3 = Vector3(3.0, 2.5, 3.0)
@export var escena_final: PackedScene


func obtener_diccionario_costos() -> Dictionary:
	var costos: Dictionary = {}
	if costo_comida > 0:
		costos[ResourceManager.TipoRecurso.COMIDA] = costo_comida
	if costo_madera > 0:
		costos[ResourceManager.TipoRecurso.MADERA] = costo_madera
	if costo_oro > 0:
		costos[ResourceManager.TipoRecurso.ORO] = costo_oro
	return costos
