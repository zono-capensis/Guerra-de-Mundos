class_name UnidadMitica
extends UnidadMilitar

## Unidad Mítica desbloqueada por Patrocinador con modelo estilizado (Minotauro, Anubita, Valquiria).


func _aplicar_datos_unidad() -> void:
	super._aplicar_datos_unidad()
	if datos_unidad != null and is_node_ready():
		ConstructorVisualUnidades.vestir_unidad(self, equipo_id)
