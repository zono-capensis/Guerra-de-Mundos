class_name AsentamientoNeutral
extends StaticBody3D

## Ruina estratégica neutral donde construir un Centro Urbano adicional (Edad Clásica+, tope Pob 100).

const GRUPO_ASENTAMIENTOS: StringName = &"asentamientos_neutrales"
const RUTA_DATOS_CENTRO: String = "res://data/buildings/centro_urbano.tres"
const RUTA_OBRA: String = "res://src/entities/edificio_en_construccion.tscn"

var ocupado: bool = false
var _datos_centro: DatosEdificio = null


func _ready() -> void:
	add_to_group(GRUPO_ASENTAMIENTOS)
	add_to_group(&"asentamiento_neutral")
	_datos_centro = load(RUTA_DATOS_CENTRO) as DatosEdificio


func esta_libre() -> bool:
	return not ocupado and not is_queued_for_deletion()


func obtener_datos_centro() -> DatosEdificio:
	if _datos_centro == null:
		_datos_centro = load(RUTA_DATOS_CENTRO) as DatosEdificio
	return _datos_centro


func puede_construir_centro(equipo_id: int = 0) -> bool:
	if not esta_libre() or ResourceManager == null:
		return false
	var datos: DatosEdificio = obtener_datos_centro()
	if datos == null:
		return false
	var es_qa: bool = equipo_id == 0 and GameState != null and GameState.modo_prueba
	if equipo_id == 0 and not es_qa and EdadManager != null and EdadManager.edad_actual < datos.edad_requerida:
		return false
	var costos: Dictionary = CivilizacionManager.obtener_costo_edificio_ajustado(datos, equipo_id) if CivilizacionManager != null else datos.obtener_diccionario_costos()
	return ResourceManager.tiene_recursos(costos, equipo_id)


func iniciar_expansion_centro(unidades: Array[Node3D], equipo_id: int = 0) -> EdificioEnConstruccion:
	if not puede_construir_centro(equipo_id) or unidades.is_empty():
		return null
	var datos: DatosEdificio = obtener_datos_centro()
	var costos: Dictionary = CivilizacionManager.obtener_costo_edificio_ajustado(datos, equipo_id) if CivilizacionManager != null else datos.obtener_diccionario_costos()
	if not ResourceManager.gastar_recursos(costos, equipo_id):
		return null
	var ps_obra: PackedScene = load(RUTA_OBRA) as PackedScene
	var padre: Node = get_parent()
	if ps_obra == null or padre == null:
		return null
	var obra: EdificioEnConstruccion = ps_obra.instantiate() as EdificioEnConstruccion
	if obra == null:
		return null
	ocupado = true
	obra.equipo_id = equipo_id
	padre.add_child(obra)
	obra.global_position = global_position
	obra.configurar(datos, equipo_id)
	InicializadorNavegacion.solicitar_rehorneado_activo(get_tree())
	if CommandBus != null:
		CommandBus.emitir_orden_construir(unidades, obra, equipo_id)
	liberar_asentamiento()
	return obra


func liberar_asentamiento() -> void:
	ocupado = true
	if EventBus != null:
		EventBus.notificar_unidad_deseleccionada(self)
	if not is_queued_for_deletion():
		queue_free()
