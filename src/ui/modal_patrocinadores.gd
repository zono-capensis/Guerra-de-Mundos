class_name ModalPatrocinadores
extends CanvasLayer

## Selector modal táctil/PC que bloquea el mapa 3D y permite elegir entre 2 Patrocinadores.

@onready var _fondo: ColorRect = $FondoBloqueante as ColorRect
@onready var _titulo: Label = $FondoBloqueante/Centro/PanelModal/Margen/VBox/TituloModal as Label
@onready var _contenedor_tarjetas: HBoxContainer = (
	$FondoBloqueante/Centro/PanelModal/Margen/VBox/ContenedorTarjetas as HBoxContainer
)


func _ready() -> void:
	if _fondo != null:
		_fondo.visible = false
		_fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	if EventBus != null:
		EventBus.selector_patrocinador_solicitado.connect(_mostrar_candidatos)


func _exit_tree() -> void:
	if EventBus != null and EventBus.selector_patrocinador_solicitado.is_connected(_mostrar_candidatos):
		EventBus.selector_patrocinador_solicitado.disconnect(_mostrar_candidatos)


func esta_abierto() -> bool:
	return _fondo != null and _fondo.visible


func _mostrar_candidatos(candidatos: Array[DatosPatrocinador]) -> void:
	if candidatos.is_empty() or _fondo == null or _contenedor_tarjetas == null:
		return
	for hijo: Node in _contenedor_tarjetas.get_children():
		hijo.queue_free()
	var edad_destino: String = EdadManager.obtener_nombre_edad(candidatos[0].edad_objetivo) if EdadManager != null else "Nueva Edad"
	if _titulo != null:
		_titulo.text = "Avance a %s — Elige tu Patrocinador" % edad_destino
	for datos: DatosPatrocinador in candidatos:
		if datos != null:
			_contenedor_tarjetas.add_child(_crear_tarjeta_patrocinador(datos))
	_fondo.visible = true


func _crear_tarjeta_patrocinador(datos: DatosPatrocinador) -> Button:
	var tarjeta: Button = Button.new()
	tarjeta.custom_minimum_size = Vector2(310.0, 230.0)
	tarjeta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tarjeta.add_theme_font_size_override("font_size", 15)
	tarjeta.text = "%s\n\nBono pasivo:\n%s\n\nDecreto Táctico (1 uso):\n%s\n%s" % [
		datos.nombre_visible.to_upper(),
		datos.obtener_texto_bono_pasivo(),
		datos.nombre_decreto,
		datos.descripcion_decreto,
	]
	tarjeta.pressed.connect(func() -> void: _elegir_patrocinador(datos))
	return tarjeta


func _elegir_patrocinador(datos: DatosPatrocinador) -> void:
	if _fondo != null:
		_fondo.visible = false
	if EdadManager != null:
		EdadManager.aplicar_patrocinador(datos)
