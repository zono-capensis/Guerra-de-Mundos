extends Node

## Gestor central de Edades (Arcaica -> Clásica -> Heroica), Patrocinadores, bonos pasivos y Decreto Táctico.

const EDAD_MAXIMA: int = 2
const NOMBRES_EDADES: Array[String] = ["Edad Arcaica", "Edad Clásica", "Edad Heroica"]
const RUTAS_PATROCINADORES: Array[String] = [
	"res://data/ages_patrons/pericles.tres",
	"res://data/ages_patrons/arquimedes.tres",
	"res://data/ages_patrons/leonidas.tres",
	"res://data/ages_patrons/temistocles.tres",
]

var edad_actual: int = 0
var patrocinadores_elegidos: Array[DatosPatrocinador] = []
var multiplicador_recoleccion: float = 1.0
var multiplicador_dano_tropas: float = 1.0
var multiplicador_salud_tropas: float = 1.0
var decreto_activo_disponible: DatosPatrocinador = null

var _catalogo: Array[DatosPatrocinador] = []


func _ready() -> void:
	_catalogo.clear()
	for ruta: String in RUTAS_PATROCINADORES:
		var ficha: DatosPatrocinador = load(ruta) as DatosPatrocinador
		if ficha != null:
			_catalogo.append(ficha)


func obtener_nombre_edad(indice_edad: int = -1) -> String:
	var edad: int = edad_actual if indice_edad < 0 else indice_edad
	if edad >= 0 and edad < NOMBRES_EDADES.size():
		return NOMBRES_EDADES[edad]
	return "Edad Heroica"


func puede_avanzar_edad() -> bool:
	return edad_actual < EDAD_MAXIMA and not obtener_candidatos_siguiente_edad().is_empty()


func obtener_candidatos_siguiente_edad() -> Array[DatosPatrocinador]:
	var siguiente_edad: int = edad_actual + 1
	if CivilizacionManager != null:
		var civ: DatosCivilizacion = CivilizacionManager.obtener_civilizacion(0)
		if civ != null:
			var candidatos_civ: Array[DatosPatrocinador] = civ.obtener_patrocinadores_para_edad(siguiente_edad)
			if not candidatos_civ.is_empty():
				return candidatos_civ
	var candidatos: Array[DatosPatrocinador] = []
	for ficha: DatosPatrocinador in _catalogo:
		if ficha.edad_objetivo == siguiente_edad:
			candidatos.append(ficha)
	return candidatos


func obtener_costos_siguiente_edad() -> Dictionary:
	var candidatos: Array[DatosPatrocinador] = obtener_candidatos_siguiente_edad()
	if candidatos.is_empty():
		return {}
	return candidatos[0].obtener_diccionario_costos()


func solicitar_eleccion_patrocinador() -> void:
	var candidatos: Array[DatosPatrocinador] = obtener_candidatos_siguiente_edad()
	if candidatos.is_empty():
		return
	if EventBus != null:
		EventBus.notificar_selector_patrocinador(candidatos)


func aplicar_patrocinador(patrocinador: DatosPatrocinador) -> void:
	if patrocinador == null:
		return
	edad_actual = clampi(patrocinador.edad_objetivo, 0, EDAD_MAXIMA)
	patrocinadores_elegidos.append(patrocinador)
	match patrocinador.tipo_bono_pasivo:
		DatosPatrocinador.TipoBono.VELOCIDAD_RECOLECCION:
			multiplicador_recoleccion += patrocinador.valor_bono_pasivo
		DatosPatrocinador.TipoBono.DANO_TROPAS:
			multiplicador_dano_tropas += patrocinador.valor_bono_pasivo
		DatosPatrocinador.TipoBono.SALUD_TROPAS:
			multiplicador_salud_tropas += patrocinador.valor_bono_pasivo
	decreto_activo_disponible = patrocinador
	if EventBus != null:
		EventBus.notificar_edad_avanzada(edad_actual, obtener_nombre_edad())
		EventBus.notificar_patrocinador_seleccionado(patrocinador)
		EventBus.notificar_decreto_disponible(decreto_activo_disponible)


func consumir_decreto() -> void:
	if decreto_activo_disponible == null:
		return
	decreto_activo_disponible = null
	if EventBus != null:
		EventBus.notificar_decreto_disponible(null)


func reiniciar() -> void:
	edad_actual = 0
	patrocinadores_elegidos.clear()
	multiplicador_recoleccion = 1.0
	multiplicador_dano_tropas = 1.0
	multiplicador_salud_tropas = 1.0
	decreto_activo_disponible = null
	if EventBus != null:
		EventBus.notificar_edad_avanzada(edad_actual, obtener_nombre_edad())
		EventBus.notificar_decreto_disponible(null)
