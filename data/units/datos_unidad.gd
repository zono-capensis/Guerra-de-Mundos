class_name DatosUnidad
extends Resource

## Ficha de datos (Data-Driven) para estadísticas, costos, entrenamiento y combate de una unidad.

@export var id_unidad: String = ""
@export var nombre_visible: String = ""
@export var costo_comida: int = 0
@export var costo_madera: int = 0
@export var costo_oro: int = 0
@export var costo_poblacion: int = 1
@export var tiempo_entrenamiento: float = 4.0
@export var salud_maxima: float = 100.0
@export var dano_ataque: float = 10.0
@export var rango_ataque: float = 2.0
@export var cadencia_ataque: float = 1.2
@export var es_distancia: bool = false
@export var velocidad_movimiento: float = 4.5
@export var escena_unidad: PackedScene


func obtener_diccionario_costos() -> Dictionary:
	var costos: Dictionary = {}
	if costo_comida > 0:
		costos[ResourceManager.TipoRecurso.COMIDA] = costo_comida
	if costo_madera > 0:
		costos[ResourceManager.TipoRecurso.MADERA] = costo_madera
	if costo_oro > 0:
		costos[ResourceManager.TipoRecurso.ORO] = costo_oro
	return costos
