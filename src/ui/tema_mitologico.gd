class_name TemaMitologico
extends RefCounted

## Fábrica centralizada de StyleBoxFlat clásicos (piedra tallada, bronce envejecido, oro y pergamino).

const COLOR_PIEDRA: Color = Color(0.14, 0.12, 0.10, 0.94)
const COLOR_PIEDRA_CLARA: Color = Color(0.20, 0.17, 0.13, 0.96)
const COLOR_BRONCE: Color = Color(0.76, 0.60, 0.28, 1.0)
const COLOR_ORO_BRILLANTE: Color = Color(0.96, 0.80, 0.38, 1.0)
const COLOR_MARFIL: Color = Color(0.95, 0.92, 0.84, 1.0)
const COLOR_PERGAMINO: Color = Color(0.16, 0.13, 0.09, 0.96)
const COLOR_SOMBRA: Color = Color(0.0, 0.0, 0.0, 0.52)


static func crear_marco_piedra_bronce(grosor_borde: int = 3) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = COLOR_PIEDRA
	s.border_color = COLOR_BRONCE
	s.set_border_width_all(grosor_borde)
	s.set_corner_radius_all(6)
	s.shadow_color = COLOR_SOMBRA
	s.shadow_size = 6
	s.shadow_offset = Vector2(0.0, 3.0)
	return s


static func crear_estandarte_edad() -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(0.22, 0.16, 0.10, 0.97)
	s.border_color = COLOR_ORO_BRILLANTE
	s.set_border_width_all(2)
	s.border_width_bottom = 3
	s.set_corner_radius_all(5)
	s.shadow_color = COLOR_SOMBRA
	s.shadow_size = 4
	return s


static func crear_boton_casilla_aom(estado: String) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.set_corner_radius_all(4)
	match estado:
		"hover":
			s.bg_color = Color(0.28, 0.22, 0.14, 0.98)
			s.border_color = COLOR_ORO_BRILLANTE
			s.set_border_width_all(3)
		"pressed":
			s.bg_color = Color(0.11, 0.09, 0.07, 0.98)
			s.border_color = Color(0.62, 0.46, 0.20, 1.0)
			s.set_border_width_all(3)
			s.border_width_top = 4
		"disabled":
			s.bg_color = Color(0.12, 0.11, 0.10, 0.72)
			s.border_color = Color(0.35, 0.31, 0.26, 0.78)
			s.set_border_width_all(2)
		_:
			s.bg_color = COLOR_PIEDRA_CLARA
			s.border_color = COLOR_BRONCE
			s.set_border_width_all(2)
			s.border_width_bottom = 3
	return s


static func crear_pergamino_tooltip() -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = COLOR_PERGAMINO
	s.border_color = COLOR_ORO_BRILLANTE
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0.0, 4.0)
	return s


static func crear_barra_estilizada(color_relleno: Color) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = color_relleno
	s.set_corner_radius_all(3)
	return s


static func aplicar_estilo_casilla(boton: Button, icono: Texture2D = null, tamano: Vector2 = Vector2(54.0, 54.0)) -> void:
	if boton == null:
		return
	boton.custom_minimum_size = tamano
	boton.add_theme_stylebox_override("normal", crear_boton_casilla_aom("normal"))
	boton.add_theme_stylebox_override("hover", crear_boton_casilla_aom("hover"))
	boton.add_theme_stylebox_override("focus", crear_boton_casilla_aom("hover"))
	boton.add_theme_stylebox_override("pressed", crear_boton_casilla_aom("pressed"))
	boton.add_theme_stylebox_override("disabled", crear_boton_casilla_aom("disabled"))
	boton.add_theme_color_override("font_color", COLOR_MARFIL)
	boton.add_theme_color_override("font_hover_color", COLOR_ORO_BRILLANTE)
	boton.add_theme_color_override("font_disabled_color", Color(0.55, 0.52, 0.48, 0.85))
	if icono != null:
		boton.icon = icono
		boton.expand_icon = true
		boton.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		boton.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
