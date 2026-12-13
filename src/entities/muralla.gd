class_name Muralla
extends StaticBody3D

## Segmento defensivo de muralla de piedra que bloquea el paso y puede convertirse en Puerta.

const COSTO_BASE_MADERA: int = 20
const COSTO_BASE_ORO: int = 15
const RUTA_PUERTA: String = "res://src/entities/puerta_muralla.tscn"

@export var equipo_id: int = 0
@export var radio_vision: float = 6.0


func _ready() -> void:
	BuscadorEntornoRTS.aplicar_tinte_equipo(self, equipo_id)


func obtener_costo_conversion_puerta() -> Dictionary:
	var factor: float = 1.0
	if CivilizacionManager != null:
		var civ: DatosCivilizacion = CivilizacionManager.obtener_civilizacion(equipo_id)
		if civ != null:
			factor = civ.multiplicador_costo_edificios
	return {
		ResourceManager.TipoRecurso.MADERA: maxi(roundi(float(COSTO_BASE_MADERA) * factor), 1),
		ResourceManager.TipoRecurso.ORO: maxi(roundi(float(COSTO_BASE_ORO) * factor), 1),
	}


func convertir_en_puerta() -> PuertaMuralla:
	var costos: Dictionary = obtener_costo_conversion_puerta()
	if ResourceManager == null or not ResourceManager.gastar_recursos(costos, equipo_id):
		return null
	var escena: PackedScene = load(RUTA_PUERTA) as PackedScene
	var padre: Node = get_parent()
	if escena == null or padre == null:
		return null
	var puerta: PuertaMuralla = escena.instantiate() as PuertaMuralla
	if puerta == null:
		return null
	puerta.equipo_id = equipo_id
	padre.add_child(puerta)
	puerta.global_transform = global_transform
	InicializadorNavegacion.solicitar_rehorneado_activo(get_tree())
	if EventBus != null:
		EventBus.notificar_seleccion_limpiada()
	queue_free()
	return puerta
