extends Node

## Gestor de civilizaciones activas por equipo y sus modificadores asimétricos.

const RUTAS_CIVILIZACIONES: Array[String] = [
	"res://data/civilizations/griegos.tres",
	"res://data/civilizations/egipcios.tres",
	"res://data/civilizations/nordicos.tres",
]

var civilizacion_preseleccionada: bool = false

var _catalogo: Array[DatosCivilizacion] = []
var _por_equipo: Dictionary = {}


func _ready() -> void:
	_catalogo.clear()
	for ruta: String in RUTAS_CIVILIZACIONES:
		var civ: DatosCivilizacion = load(ruta) as DatosCivilizacion
		if civ != null:
			_catalogo.append(civ)
	if not _catalogo.is_empty():
		_por_equipo[0] = _catalogo[0]
		_por_equipo[1] = _catalogo[0]


func obtener_todas_civilizaciones() -> Array[DatosCivilizacion]:
	return _catalogo.duplicate()


func establecer_civilizacion(equipo_id: int, datos: DatosCivilizacion) -> void:
	if datos == null:
		return
	_por_equipo[equipo_id] = datos
	if EventBus != null:
		EventBus.notificar_civilizacion_cambiada(datos, equipo_id)


func obtener_civilizacion(equipo_id: int = 0) -> DatosCivilizacion:
	if _por_equipo.has(equipo_id):
		return _por_equipo[equipo_id] as DatosCivilizacion
	return _catalogo[0] if not _catalogo.is_empty() else null


func obtener_costo_edificio_ajustado(datos_edificio: DatosEdificio, equipo_id: int = 0) -> Dictionary:
	if datos_edificio == null:
		return {}
	var base: Dictionary = datos_edificio.obtener_diccionario_costos()
	var civ: DatosCivilizacion = obtener_civilizacion(equipo_id)
	var mult: float = civ.multiplicador_costo_edificios if civ != null else 1.0
	if is_equal_approx(mult, 1.0):
		return base
	var ajustado: Dictionary = {}
	for tipo_var: Variant in base.keys():
		var costo_base: int = int(base[tipo_var])
		ajustado[tipo_var] = maxi(int(round(float(costo_base) * mult)), 1)
	return ajustado


func obtener_multiplicador_construccion(equipo_id: int = 0) -> float:
	var civ: DatosCivilizacion = obtener_civilizacion(equipo_id)
	return civ.multiplicador_velocidad_construccion if civ != null else 1.0


func puede_construir_infanteria(equipo_id: int = 0) -> bool:
	var civ: DatosCivilizacion = obtener_civilizacion(equipo_id)
	return civ != null and civ.infanteria_puede_construir


func otorgar_prestigio_combate(equipo_atacante: int, elimino_objetivo: bool) -> void:
	if equipo_atacante < 0 or ResourceManager == null:
		return
	var civ: DatosCivilizacion = obtener_civilizacion(equipo_atacante)
	if civ == null or civ.metodo_prestigio != DatosCivilizacion.MetodoPrestigio.COMBATE_DANO:
		return
	var ganado: int = civ.prestigio_por_golpe + (civ.prestigio_por_baja if elimino_objetivo else 0)
	if ganado > 0:
		ResourceManager.agregar_recurso(ResourceManager.TipoRecurso.PRESTIGIO, ganado, equipo_atacante)
