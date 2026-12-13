class_name DatosUnidad
extends Resource

## Ficha Data-Driven para estadísticas, costos, categoría táctica y bonificadores de una unidad.

enum CategoriaUnidad { ALDEANO, INFANTERIA, ARQUERO, CABALLERIA, ASEDIO, MITICA }

@export var id_unidad: String = ""
@export var nombre_visible: String = ""
@export var categoria: int = CategoriaUnidad.INFANTERIA
@export var costo_comida: int = 0
@export var costo_madera: int = 0
@export var costo_oro: int = 0
@export var costo_prestigio: int = 0
@export var costo_poblacion: int = 1
@export var tiempo_entrenamiento: float = 4.0
@export var salud_maxima: float = 100.0
@export var dano_ataque: float = 10.0
@export var rango_ataque: float = 2.0
@export var cadencia_ataque: float = 1.2
@export var es_distancia: bool = false
@export var proyectil_piedra: bool = false
@export var es_mitica: bool = false
@export var velocidad_movimiento: float = 4.5
@export var mult_contra_infanteria: float = 1.0
@export var mult_contra_arqueros: float = 1.0
@export var mult_contra_caballeria: float = 1.0
@export var mult_contra_asedio: float = 1.0
@export var mult_contra_edificios: float = 1.0
@export var escena_unidad: PackedScene


func obtener_diccionario_costos() -> Dictionary:
	var costos: Dictionary = {}
	if costo_comida > 0: costos[ResourceManager.TipoRecurso.COMIDA] = costo_comida
	if costo_madera > 0: costos[ResourceManager.TipoRecurso.MADERA] = costo_madera
	if costo_oro > 0: costos[ResourceManager.TipoRecurso.ORO] = costo_oro
	if costo_prestigio > 0: costos[ResourceManager.TipoRecurso.PRESTIGIO] = costo_prestigio
	return costos


func obtener_multiplicador_contra(objetivo: Node3D) -> float:
	if objetivo == null:
		return 1.0
	if objetivo is StaticBody3D:
		return mult_contra_edificios
	var cat_obj: int = -1
	if objetivo is UnidadMilitar and (objetivo as UnidadMilitar).datos_unidad != null:
		cat_obj = (objetivo as UnidadMilitar).datos_unidad.categoria
	elif objetivo is Aldeano:
		cat_obj = CategoriaUnidad.ALDEANO
	match cat_obj:
		CategoriaUnidad.INFANTERIA: return mult_contra_infanteria
		CategoriaUnidad.ARQUERO: return mult_contra_arqueros
		CategoriaUnidad.CABALLERIA: return mult_contra_caballeria
		CategoriaUnidad.ASEDIO: return mult_contra_asedio
	return 1.0
