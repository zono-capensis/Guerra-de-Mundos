class_name PanelControlesAudio
extends VBoxContainer

## Controles táctiles (>= 48 px de alto) de Volumen Música y Volumen Efectos (SFX) sincronizados con GestorAudio.

var _slider_musica: HSlider = null
var _slider_sfx: HSlider = null
var _lbl_musica: Label = null
var _lbl_sfx: Label = null
var _actualizando: bool = false


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	var par_m: Dictionary = _crear_fila("Música", _al_cambiar_musica)
	_slider_musica = par_m["slider"] as HSlider
	_lbl_musica = par_m["valor"] as Label
	var par_s: Dictionary = _crear_fila("Efectos (SFX)", _al_cambiar_sfx)
	_slider_sfx = par_s["slider"] as HSlider
	_lbl_sfx = par_s["valor"] as Label
	if GestorAudio != null:
		GestorAudio.configuracion_audio_cambiada.connect(_refrescar_desde_gestor)
	_refrescar_desde_gestor()


func _exit_tree() -> void:
	if GestorAudio != null and GestorAudio.configuracion_audio_cambiada.is_connected(_refrescar_desde_gestor):
		GestorAudio.configuracion_audio_cambiada.disconnect(_refrescar_desde_gestor)


func obtener_slider_musica() -> HSlider: return _slider_musica
func obtener_slider_sfx() -> HSlider: return _slider_sfx


func _crear_fila(etiqueta: String, callback: Callable) -> Dictionary:
	var fila: HBoxContainer = HBoxContainer.new()
	fila.custom_minimum_size = Vector2(260.0, 48.0)
	fila.add_theme_constant_override("separation", 10)
	var lbl: Label = Label.new()
	lbl.text = etiqueta
	lbl.custom_minimum_size = Vector2(106.0, 48.0)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", TemaMitologico.COLOR_MARFIL)
	fila.add_child(lbl)
	var slider: HSlider = HSlider.new()
	slider.name = "Slider_" + etiqueta.replace(" ", "_")
	slider.custom_minimum_size = Vector2(140.0, 48.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(callback)
	fila.add_child(slider)
	var lbl_val: Label = Label.new()
	lbl_val.custom_minimum_size = Vector2(44.0, 48.0)
	lbl_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_val.add_theme_font_size_override("font_size", 13)
	lbl_val.add_theme_color_override("font_color", TemaMitologico.COLOR_ORO_BRILLANTE)
	fila.add_child(lbl_val)
	add_child(fila)
	return {"slider": slider, "valor": lbl_val}


func _refrescar_desde_gestor() -> void:
	if GestorAudio == null: return
	_actualizando = true
	_slider_musica.value = GestorAudio.volumen_musica
	_slider_sfx.value = GestorAudio.volumen_sfx
	_lbl_musica.text = "%d%%" % int(round(GestorAudio.volumen_musica * 100.0))
	_lbl_sfx.text = "%d%%" % int(round(GestorAudio.volumen_sfx * 100.0))
	_actualizando = false


func _al_cambiar_musica(valor: float) -> void:
	if _actualizando or GestorAudio == null: return
	GestorAudio.establecer_volumen_musica(valor)


func _al_cambiar_sfx(valor: float) -> void:
	if _actualizando or GestorAudio == null: return
	GestorAudio.establecer_volumen_sfx(valor)
	GestorAudio.reproducir_ui("ui_clic", 0.08)
