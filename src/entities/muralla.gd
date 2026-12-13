class_name Muralla
extends StaticBody3D

## Segmento defensivo de muralla que bloquea el paso y se convierte en Puerta si forma un frente >= 3.

const GRUPO_MURALLAS: StringName = &"murallas_defensivas"
const COSTO_BASE_MADERA: int = 20
const COSTO_BASE_ORO: int = 15
const RUTA_PUERTA: String = "res://src/entities/puerta_muralla.tscn"

@export var equipo_id: int = 0
@export var radio_vision: float = 6.0


func _ready() -> void:
	add_to_group(GRUPO_MURALLAS)
	BuscadorEntornoRTS.aplicar_tinte_equipo(self, equipo_id)


func tiene_vecinos_para_puerta() -> bool:
	var arbol: SceneTree = get_tree()
	if arbol == null:
		return false
	var eje_x: Vector3 = Vector3(global_basis.x.x, 0.0, global_basis.x.z).normalized()
	var izq: bool = false
	var der: bool = false
	for nodo: Node in arbol.get_nodes_in_group(GRUPO_MURALLAS):
		var otra: Muralla = nodo as Muralla
		if otra == null or otra == self or not is_instance_valid(otra) or otra.is_queued_for_deletion():
			continue
		if otra.equipo_id != equipo_id:
			continue
		var delta: Vector3 = Vector3(otra.global_position.x - global_position.x, 0.0, otra.global_position.z - global_position.z)
		var dist: float = delta.length()
		if dist < 2.2 or dist > 4.6:
			continue
		var proy: float = delta.normalized().dot(eje_x)
		if proy >= 0.72:
			der = true
		elif proy <= -0.72:
			izq = true
		if izq and der:
			return true
	return false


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
	if not tiene_vecinos_para_puerta():
		return null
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
