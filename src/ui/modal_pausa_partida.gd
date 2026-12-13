class_name ModalPausaPartida
extends CanvasLayer

## Modal contextual de pausa en partida (Reanudar, Reiniciar y Rendirse / Volver al Menú).

@onready var _fondo: ColorRect = $FondoOscuro as ColorRect
@onready var _panel: PanelContainer = $FondoOscuro/Centro/PanelPausa as PanelContainer
@onready var _titulo: Label = $FondoOscuro/Centro/PanelPausa/Margen/VBox/LabelTitulo as Label
@onready var _btn_reanudar: Button = $FondoOscuro/Centro/PanelPausa/Margen/VBox/BotonReanudar as Button
@onready var _btn_reiniciar: Button = $FondoOscuro/Centro/PanelPausa/Margen/VBox/BotonReiniciar as Button
@onready var _btn_rendirse: Button = $FondoOscuro/Centro/PanelPausa/Margen/VBox/BotonRendirse as Button

var _construccion_activa: bool = false
var _decreto_activo: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fondo.visible = false
	_aplicar_estilo()
	_btn_reanudar.pressed.connect(cerrar)
	_btn_reiniciar.pressed.connect(_al_pulsar_reiniciar)
	_btn_rendirse.pressed.connect(_al_pulsar_rendirse)
	if EventBus != null:
		EventBus.estado_modo_construccion_cambiado.connect(_al_cambiar_construccion)
		EventBus.estado_modo_decreto_cambiado.connect(_al_cambiar_decreto)


func _exit_tree() -> void:
	if EventBus == null:
		return
	if EventBus.estado_modo_construccion_cambiado.is_connected(_al_cambiar_construccion):
		EventBus.estado_modo_construccion_cambiado.disconnect(_al_cambiar_construccion)
	if EventBus.estado_modo_decreto_cambiado.is_connected(_al_cambiar_decreto):
		EventBus.estado_modo_decreto_cambiado.disconnect(_al_cambiar_decreto)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var tecla: InputEventKey = event as InputEventKey
	if not tecla.pressed or tecla.echo or tecla.keycode != KEY_ESCAPE:
		return
	if _construccion_activa or _decreto_activo:
		return
	if GameState != null and not GameState.partida_activa:
		return
	alternar()
	get_viewport().set_input_as_handled()


func esta_abierto() -> bool:
	return _fondo != null and _fondo.visible


func alternar() -> void:
	if esta_abierto():
		cerrar()
	else:
		abrir()


func abrir() -> void:
	if GameState != null and not GameState.partida_activa:
		return
	_fondo.visible = true
	get_tree().paused = true


func cerrar() -> void:
	_fondo.visible = false
	if GameState == null or GameState.partida_activa:
		get_tree().paused = false


func _al_pulsar_reiniciar() -> void:
	_fondo.visible = false
	if GameState != null:
		GameState.reiniciar_partida()
	else:
		get_tree().paused = false
		get_tree().reload_current_scene()


func _al_pulsar_rendirse() -> void:
	_fondo.visible = false
	if GameState != null:
		GameState.ir_a_menu_principal()
	else:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://src/ui/menu_principal.tscn")


func _al_cambiar_construccion(activo: bool) -> void:
	_construccion_activa = activo


func _al_cambiar_decreto(activo: bool) -> void:
	_decreto_activo = activo


func _aplicar_estilo() -> void:
	_panel.add_theme_stylebox_override("panel", TemaMitologico.crear_marco_piedra_bronce(3))
	_titulo.add_theme_color_override("font_color", TemaMitologico.COLOR_ORO_BRILLANTE)
	for btn: Button in [_btn_reanudar, _btn_reiniciar, _btn_rendirse]:
		TemaMitologico.aplicar_estilo_casilla(btn, null, Vector2(240.0, 52.0))
		btn.add_theme_color_override("font_color", TemaMitologico.COLOR_MARFIL)
	_btn_rendirse.add_theme_color_override("font_color", Color(1.0, 0.72, 0.68, 1.0))
