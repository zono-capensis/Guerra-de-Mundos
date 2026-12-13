class_name TooltipAccionAoM
extends CanvasLayer

## Tooltip flotante estilo pergamino oscuro con título dorado, descripción táctica y costos con iconos.

@onready var _panel: PanelContainer = $RaizTooltip/PanelPergamino as PanelContainer
@onready var _titulo: Label = $RaizTooltip/PanelPergamino/Margen/VBox/LabelTitulo as Label
@onready var _descripcion: Label = $RaizTooltip/PanelPergamino/Margen/VBox/LabelDescripcion as Label
@onready var _fila_costos: HBoxContainer = $RaizTooltip/PanelPergamino/Margen/VBox/FilaCostos as HBoxContainer
@onready var _aviso: Label = $RaizTooltip/PanelPergamino/Margen/VBox/LabelAviso as Label

const COLOR_DISPONIBLE: Color = Color(0.95, 0.86, 0.48, 1.0)
const COLOR_FALTA: Color = Color(0.96, 0.34, 0.28, 1.0)


func _ready() -> void:
	if _panel != null:
		_panel.add_theme_stylebox_override("panel", TemaMitologico.crear_pergamino_tooltip())
		_panel.visible = false
	if EventBus != null:
		EventBus.tooltip_accion_solicitado.connect(mostrar_info)
		EventBus.tooltip_accion_ocultado.connect(ocultar)


func _exit_tree() -> void:
	if EventBus == null: return
	if EventBus.tooltip_accion_solicitado.is_connected(mostrar_info):
		EventBus.tooltip_accion_solicitado.disconnect(mostrar_info)
	if EventBus.tooltip_accion_ocultado.is_connected(ocultar):
		EventBus.tooltip_accion_ocultado.disconnect(ocultar)


func mostrar_info(info: Dictionary) -> void:
	if _panel == null or info.is_empty():
		return
	if _titulo != null:
		_titulo.text = String(info.get("titulo", ""))
	if _descripcion != null:
		var desc: String = String(info.get("descripcion", ""))
		_descripcion.text = desc
		_descripcion.visible = not desc.is_empty()
	_construir_fila_costos(info.get("costos", {}) as Dictionary, int(info.get("poblacion", 0)))
	if _aviso != null:
		var aviso_txt: String = String(info.get("aviso", ""))
		_aviso.text = aviso_txt
		_aviso.visible = not aviso_txt.is_empty()
		var es_ok: bool = bool(info.get("aviso_ok", false))
		_aviso.add_theme_color_override("font_color", Color(0.45, 0.88, 0.48) if es_ok else COLOR_FALTA)
	_panel.visible = true


func ocultar() -> void:
	if _panel != null:
		_panel.visible = false


func _construir_fila_costos(costos: Dictionary, costo_pob: int) -> void:
	if _fila_costos == null: return
	for hijo: Node in _fila_costos.get_children():
		hijo.queue_free()
	var mapa_iconos: Dictionary = {
		ResourceManager.TipoRecurso.COMIDA: "comida",
		ResourceManager.TipoRecurso.MADERA: "madera",
		ResourceManager.TipoRecurso.ORO: "oro",
		ResourceManager.TipoRecurso.PRESTIGIO: "prestigio",
	}
	var hay_items: bool = false
	for tipo: int in [0, 1, 2, 3]:
		var cant: int = int(costos.get(tipo, 0))
		if cant <= 0: continue
		hay_items = true
		var disponible: bool = ResourceManager == null or ResourceManager.obtener_recurso(tipo, 0) >= cant
		_agregar_chip_costo(String(mapa_iconos[tipo]), str(cant), disponible)
	if costo_pob > 0:
		hay_items = true
		var hay_pob: bool = ResourceManager == null or ResourceManager.hay_espacio_poblacion(costo_pob, 0)
		_agregar_chip_costo("poblacion", str(costo_pob), hay_pob)
	_fila_costos.visible = hay_items


func _agregar_chip_costo(clave_icono: String, texto: String, disponible: bool) -> void:
	var item: HBoxContainer = HBoxContainer.new()
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_theme_constant_override("separation", 4)
	var icono: TextureRect = TextureRect.new()
	icono.texture = GeneradorIconosAoM.obtener_icono(clave_icono)
	icono.custom_minimum_size = Vector2(20.0, 20.0)
	icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lbl: Label = Label.new()
	lbl.text = texto
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", COLOR_DISPONIBLE if disponible else COLOR_FALTA)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_child(icono)
	item.add_child(lbl)
	_fila_costos.add_child(item)
