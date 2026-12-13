class_name DatosTecnologia
extends Resource

## Ficha Data-Driven para tecnologías e investigaciones de economía y ejército.

enum TipoMejora {
	VELOCIDAD_RECOLECCION,
	DANO_TROPAS,
	SALUD_TROPAS,
	DANO_DEFENSAS,
}

@export var id_tecnologia: String = ""
@export var nombre_visible: String = ""
@export var descripcion_corta: String = ""
@export var costo_comida: int = 0
@export var costo_madera: int = 0
@export var costo_oro: int = 0
@export var costo_prestigio: int = 0
@export var tiempo_investigacion: float = 8.0
@export var edad_minima: int = 0
@export var tipo_mejora: int = TipoMejora.VELOCIDAD_RECOLECCION
@export var valor_mejora: float = 0.20


func obtener_diccionario_costos() -> Dictionary:
	var costos: Dictionary = {}
	if costo_comida > 0:
		costos[ResourceManager.TipoRecurso.COMIDA] = costo_comida
	if costo_madera > 0:
		costos[ResourceManager.TipoRecurso.MADERA] = costo_madera
	if costo_oro > 0:
		costos[ResourceManager.TipoRecurso.ORO] = costo_oro
	if costo_prestigio > 0:
		costos[ResourceManager.TipoRecurso.PRESTIGIO] = costo_prestigio
	return costos
