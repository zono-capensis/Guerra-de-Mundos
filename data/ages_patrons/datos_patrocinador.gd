class_name DatosPatrocinador
extends Resource

## Ficha Data-Driven para patrocinadores históricos, costos de avance, bono pasivo y Decreto Táctico.

enum TipoBono {
	VELOCIDAD_RECOLECCION,
	DANO_TROPAS,
	SALUD_TROPAS,
}

enum TipoDecreto {
	REFUERZO_TROPAS,
	LLUVIA_FLECHAS_AREA,
	BENDICION_RECURSOS,
}

@export var id_patrocinador: String = ""
@export var nombre_visible: String = ""
@export var descripcion_corta: String = ""
@export var edad_objetivo: int = 1
@export var costo_comida: int = 200
@export var costo_oro: int = 150
@export var costo_prestigio: int = 30
@export var tipo_bono_pasivo: int = TipoBono.VELOCIDAD_RECOLECCION
@export var valor_bono_pasivo: float = 0.20
@export var nombre_decreto: String = ""
@export var descripcion_decreto: String = ""
@export var tipo_decreto: int = TipoDecreto.BENDICION_RECURSOS
@export var radio_efecto: float = 6.0
@export var valor_efecto: float = 80.0
@export var escena_refuerzo: PackedScene
@export var unidad_mitica: DatosUnidad = null
@export_file("*.tres") var ruta_unidad_mitica: String = ""


func obtener_unidad_mitica() -> DatosUnidad:
	if unidad_mitica != null:
		return unidad_mitica
	if not ruta_unidad_mitica.is_empty():
		unidad_mitica = load(ruta_unidad_mitica) as DatosUnidad
	return unidad_mitica


func obtener_diccionario_costos() -> Dictionary:
	var costos: Dictionary = {}
	if costo_comida > 0:
		costos[ResourceManager.TipoRecurso.COMIDA] = costo_comida
	if costo_oro > 0:
		costos[ResourceManager.TipoRecurso.ORO] = costo_oro
	if costo_prestigio > 0:
		costos[ResourceManager.TipoRecurso.PRESTIGIO] = costo_prestigio
	return costos


func obtener_texto_bono_pasivo() -> String:
	var pct: int = int(round(valor_bono_pasivo * 100.0))
	match tipo_bono_pasivo:
		TipoBono.VELOCIDAD_RECOLECCION:
			return "+%d%% velocidad de recolección" % pct
		TipoBono.DANO_TROPAS:
			return "+%d%% daño de tropas" % pct
		TipoBono.SALUD_TROPAS:
			return "+%d%% salud de tropas" % pct
	return "+%d%% bonificación" % pct
