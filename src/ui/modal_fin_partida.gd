class_name ModalFinPartida
extends CanvasLayer

## Modal táctil/PC de Victoria o Derrota activo incluso con la partida pausada.

const COLOR_VICTORIA: Color = Color(0.95, 0.8, 0.28, 1.0)
const COLOR_DERROTA: Color = Color(0.92, 0.28, 0.25, 1.0)

@onready var _fondo: ColorRect = $FondoBloqueante as ColorRect
@onready var _titulo: Label = $FondoBloqueante/Centro/PanelFin/Margen/VBox/TituloResultado as Label
@onready var _subtitulo: Label = $FondoBloqueante/Centro/PanelFin/Margen/VBox/SubtituloResultado as Label
@onready var _boton_reiniciar: Button = $FondoBloqueante/Centro/PanelFin/Margen/VBox/FilaBotones/BotonReiniciar as Button
@onready var _boton_menu: Button = $FondoBloqueante/Centro/PanelFin/Margen/VBox/FilaBotones/BotonMenuPrincipal as Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _fondo != null:
		_fondo.visible = false
		_fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	if _boton_reiniciar != null:
		_boton_reiniciar.pressed.connect(_al_pulsar_reiniciar)
	if _boton_menu != null:
		_boton_menu.pressed.connect(_al_pulsar_menu_principal)
	if EventBus != null:
		EventBus.partida_finalizada.connect(_mostrar_resultado)


func _exit_tree() -> void:
	if EventBus != null and EventBus.partida_finalizada.is_connected(_mostrar_resultado):
		EventBus.partida_finalizada.disconnect(_mostrar_resultado)


func esta_abierto() -> bool:
	return _fondo != null and _fondo.visible


func _mostrar_resultado(victoria_jugador: bool) -> void:
	if _titulo != null:
		_titulo.text = "¡VICTORIA!" if victoria_jugador else "DERROTA"
		_titulo.add_theme_color_override("font_color", COLOR_VICTORIA if victoria_jugador else COLOR_DERROTA)
	if _subtitulo != null:
		if victoria_jugador:
			_subtitulo.text = "Has destruido el Centro Urbano enemigo."
		else:
			_subtitulo.text = "Tu Centro Urbano ha sido destruido."
	if _fondo != null:
		_fondo.visible = true


func _al_pulsar_reiniciar() -> void:
	if _fondo != null:
		_fondo.visible = false
	if GameState != null:
		GameState.reiniciar_partida()


func _al_pulsar_menu_principal() -> void:
	if _fondo != null:
		_fondo.visible = false
	if GameState != null:
		GameState.ir_a_menu_principal()
