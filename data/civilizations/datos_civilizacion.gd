class_name DatosCivilizacion
extends Resource

## Ficha Data-Driven para civilizaciones asimétricas (Griegos, Egipcios, Nórdicos).

enum MetodoPrestigio {
	TEMPLO_ALDEANOS,
	MONUMENTO_PASIVO,
	COMBATE_DANO,
}

@export var id_civilizacion: String = ""
@export var nombre_visible: String = ""
@export var descripcion_corta: String = ""
@export var metodo_prestigio: int = MetodoPrestigio.TEMPLO_ALDEANOS
@export var multiplicador_costo_edificios: float = 1.0
@export var multiplicador_velocidad_construccion: float = 1.0
@export var infanteria_puede_construir: bool = false
@export var prestigio_por_golpe: int = 0
@export var prestigio_por_baja: int = 0
@export var prestigio_pasivo_ciclo: int = 0
@export var rutas_patrocinadores_clasica: Array[String] = []
@export var rutas_patrocinadores_heroica: Array[String] = []
@export var patrocinadores_clasica: Array[DatosPatrocinador] = []
@export var patrocinadores_heroica: Array[DatosPatrocinador] = []


func obtener_patrocinadores_para_edad(edad_objetivo: int) -> Array[DatosPatrocinador]:
	if edad_objetivo == 1:
		return _resolver_lista(patrocinadores_clasica, rutas_patrocinadores_clasica)
	if edad_objetivo == 2:
		return _resolver_lista(patrocinadores_heroica, rutas_patrocinadores_heroica)
	return []


func obtener_resumen_prestigio() -> String:
	match metodo_prestigio:
		MetodoPrestigio.TEMPLO_ALDEANOS:
			return "Prestigio: asignando Aldeanos en el Templo."
		MetodoPrestigio.MONUMENTO_PASIVO:
			return "Prestigio: pasivo (+%d/ciclo) en Monumentos/Templos." % prestigio_pasivo_ciclo
		MetodoPrestigio.COMBATE_DANO:
			return "Prestigio: en combate (+%d/golpe, +%d/baja)." % [prestigio_por_golpe, prestigio_por_baja]
	return ""


func _resolver_lista(actual: Array[DatosPatrocinador], rutas: Array[String]) -> Array[DatosPatrocinador]:
	if not actual.is_empty():
		return actual.duplicate()
	var cargados: Array[DatosPatrocinador] = []
	for ruta: String in rutas:
		var ficha: DatosPatrocinador = load(ruta) as DatosPatrocinador
		if ficha != null:
			cargados.append(ficha)
	return cargados
