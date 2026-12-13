class_name TemploGriego
extends StaticBody3D

## Templo/Monumento: genera Prestigio y entrena las Unidades Míticas desbloqueadas por Patrocinador.

@export var equipo_id: int = 0
@export var radio_vision: float = 12.0

@onready var _entrenamiento: ComponenteEntrenamiento = $ComponenteEntrenamiento as ComponenteEntrenamiento


func _ready() -> void:
	BuscadorEntornoRTS.aplicar_tinte_equipo(self, equipo_id)
	if EventBus != null:
		EventBus.patrocinador_seleccionado.connect(_al_seleccionar_patrocinador)
	sincronizar_unidades_miticas()


func _exit_tree() -> void:
	if EventBus != null and EventBus.patrocinador_seleccionado.is_connected(_al_seleccionar_patrocinador):
		EventBus.patrocinador_seleccionado.disconnect(_al_seleccionar_patrocinador)


func sincronizar_unidades_miticas() -> void:
	if _entrenamiento == null or equipo_id != 0 or EdadManager == null:
		return
	var lista: Array[DatosUnidad] = []
	for pat: DatosPatrocinador in EdadManager.patrocinadores_elegidos:
		if pat == null:
			continue
		var mitica: DatosUnidad = pat.obtener_unidad_mitica()
		if mitica != null and not lista.has(mitica):
			lista.append(mitica)
	_entrenamiento.unidades_entrenables = lista


func _al_seleccionar_patrocinador(_patrocinador: DatosPatrocinador) -> void:
	sincronizar_unidades_miticas()
