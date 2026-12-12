class_name RectanguloSeleccion
extends Control

## Control 2D no bloqueante para dibujar el rectángulo de selección múltiple en pantalla.

@export var color_relleno: Color = Color(0.2, 0.95, 0.35, 0.22)
@export var color_borde: Color = Color(0.25, 1.0, 0.4, 0.9)
@export var grosor_borde: float = 2.0

var _rectangulo: Rect2 = Rect2()
var _activo: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func mostrar_rectangulo(rect: Rect2) -> void:
	_rectangulo = rect
	_activo = true
	queue_redraw()


func ocultar_rectangulo() -> void:
	if not _activo:
		return
	_activo = false
	queue_redraw()


func _draw() -> void:
	if not _activo:
		return
	draw_rect(_rectangulo, color_relleno, true)
	draw_rect(_rectangulo, color_borde, false, grosor_borde)
