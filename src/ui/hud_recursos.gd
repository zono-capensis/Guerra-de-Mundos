class_name HudRecursos
extends CanvasLayer

## Friso superior estilo AoM: recursos, contadores de aldeanos por recurso, botón ocioso y estandarte de Edad.

@onready var _panel_barra: PanelContainer = $RaizSuperior/PanelBarra as PanelContainer
@onready var _estandarte: PanelContainer = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/EstandarteEdad as PanelContainer
@onready var _label_estandarte: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/EstandarteEdad/MargenEstandarte/LabelEstandarte as Label
@onready var _boton_edad: Button = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/BotonAvanzarEdadTop as Button
@onready var _boton_audio: Button = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/BotonSilenciarAudio as Button
@onready var _boton_menu: Button = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/BotonMenuPausa as Button
@onready var _modal_pausa: ModalPausaPartida = $ModalPausaPartida as ModalPausaPartida
@onready var _boton_ocioso: Button = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/BotonOcioso as Button
@onready var _label_comida: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemComida/LabelComida as Label
@onready var _label_madera: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemMadera/LabelMadera as Label
@onready var _label_oro: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemOro/LabelOro as Label
@onready var _badge_comida: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemComida/BadgeComida as Label
@onready var _badge_madera: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemMadera/BadgeMadera as Label
@onready var _badge_oro: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemOro/BadgeOro as Label
@onready var _label_prestigio: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemPrestigio/LabelPrestigio as Label
@onready var _label_poblacion: Label = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemPoblacion/LabelPoblacion as Label
@onready var _icono_comida: TextureRect = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemComida/IconoComida as TextureRect
@onready var _icono_madera: TextureRect = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemMadera/IconoMadera as TextureRect
@onready var _icono_oro: TextureRect = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemOro/IconoOro as TextureRect
@onready var _icono_prestigio: TextureRect = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemPrestigio/IconoPrestigio as TextureRect
@onready var _icono_poblacion: TextureRect = $RaizSuperior/PanelBarra/Margen/ContenedorRecursos/ItemPoblacion/IconoPoblacion as TextureRect

var _etiquetas_por_tipo: Dictionary = {}
var _nombre_civ: String = "Griegos"
var _nombre_edad: String = "Edad Arcaica"
var _acumulador_aldeanos: float = 0.0
var _indice_ocioso: int = 0
var _cantidad_ociosos: int = 0


func _ready() -> void:
	_aplicar_estilo_mitologico()
	_etiquetas_por_tipo = {
		ResourceManager.TipoRecurso.COMIDA: _label_comida,
		ResourceManager.TipoRecurso.MADERA: _label_madera,
		ResourceManager.TipoRecurso.ORO: _label_oro,
		ResourceManager.TipoRecurso.PRESTIGIO: _label_prestigio,
	}
	_conectar_botones()
	var eq_loc: int = RedLAN.obtener_jugador_local() if RedLAN != null else 0
	if ResourceManager != null:
		_actualizar_todos(ResourceManager.obtener_todos(eq_loc), eq_loc)
		_al_actualizar_poblacion(ResourceManager.obtener_poblacion_actual(eq_loc), ResourceManager.obtener_poblacion_maxima(eq_loc), eq_loc)
	if EdadManager != null:
		_al_avanzar_edad(EdadManager.edad_actual, EdadManager.obtener_nombre_edad())
	if CivilizacionManager != null:
		_al_cambiar_civilizacion(CivilizacionManager.obtener_civilizacion(eq_loc), eq_loc)
	if EventBus != null:
		EventBus.recurso_cambiado.connect(_al_cambiar_recurso)
		EventBus.recursos_actualizados.connect(_actualizar_todos)
		EventBus.poblacion_actualizada.connect(_al_actualizar_poblacion)
		EventBus.edad_avanzada.connect(_al_avanzar_edad)
		EventBus.civilizacion_cambiada.connect(_al_cambiar_civilizacion)
	if GestorAudio != null:
		GestorAudio.configuracion_audio_cambiada.connect(_refrescar_boton_audio)
	_refrescar_boton_audio()
	call_deferred("_refrescar_trabajadores")

func _exit_tree() -> void:
	if GestorAudio != null and GestorAudio.configuracion_audio_cambiada.is_connected(_refrescar_boton_audio):
		GestorAudio.configuracion_audio_cambiada.disconnect(_refrescar_boton_audio)
	if EventBus == null: return
	for par: Array in [[EventBus.recurso_cambiado, _al_cambiar_recurso], [EventBus.recursos_actualizados, _actualizar_todos], [EventBus.poblacion_actualizada, _al_actualizar_poblacion], [EventBus.edad_avanzada, _al_avanzar_edad], [EventBus.civilizacion_cambiada, _al_cambiar_civilizacion]]:
		if (par[0] as Signal).is_connected(par[1] as Callable): (par[0] as Signal).disconnect(par[1] as Callable)


func _process(delta: float) -> void:
	_acumulador_aldeanos += delta
	if _acumulador_aldeanos >= 0.4:
		_acumulador_aldeanos = 0.0
		_refrescar_trabajadores()


func _aplicar_estilo_mitologico() -> void:
	_panel_barra.add_theme_stylebox_override("panel", TemaMitologico.crear_marco_piedra_bronce(2))
	_estandarte.add_theme_stylebox_override("panel", TemaMitologico.crear_estandarte_edad())
	_label_estandarte.add_theme_color_override("font_color", TemaMitologico.COLOR_ORO_BRILLANTE)
	TemaMitologico.aplicar_estilo_casilla(_boton_edad, GeneradorIconosAoM.obtener_icono("edad"), Vector2(52.0, 48.0))
	for btn: Button in [_boton_audio, _boton_menu]:
		TemaMitologico.aplicar_estilo_casilla(btn, null, Vector2(48.0, 48.0))
		btn.add_theme_color_override("font_color", TemaMitologico.COLOR_ORO_BRILLANTE)
	TemaMitologico.aplicar_estilo_casilla(_boton_ocioso, GeneradorIconosAoM.obtener_icono("aldeano"), Vector2(64.0, 48.0))
	_boton_ocioso.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var iconos: Array = [[_icono_comida, "comida"], [_icono_madera, "madera"], [_icono_oro, "oro"], [_icono_prestigio, "prestigio"], [_icono_poblacion, "poblacion"]]
	for par: Array in iconos: (par[0] as TextureRect).texture = GeneradorIconosAoM.obtener_icono(String(par[1]))
	for lbl: Label in [_label_comida, _label_madera, _label_oro, _label_prestigio, _label_poblacion]:
		lbl.add_theme_color_override("font_color", TemaMitologico.COLOR_MARFIL)
	for b: Label in [_badge_comida, _badge_madera, _badge_oro]:
		b.add_theme_color_override("font_color", TemaMitologico.COLOR_ORO_BRILLANTE)

func _conectar_botones() -> void:
	_boton_edad.pressed.connect(_al_pulsar_avanzar_edad)
	CatalogoUIAoM.conectar_tooltip(_boton_edad, func() -> void: EventBus.notificar_tooltip_accion(CatalogoUIAoM.construir_tooltip_edad()))
	_boton_audio.pressed.connect(func() -> void:
		if GestorAudio != null: GestorAudio.alternar_silencio())
	_boton_menu.pressed.connect(func() -> void:
		if _modal_pausa != null: _modal_pausa.alternar())
	_boton_ocioso.pressed.connect(_al_pulsar_ocioso)
	CatalogoUIAoM.conectar_tooltip(_boton_ocioso, _mostrar_tooltip_ocioso)


func _refrescar_trabajadores() -> void:
	var eq_loc: int = RedLAN.obtener_jugador_local() if RedLAN != null else 0
	var c: Dictionary = ContadorTrabajadores.contar_trabajadores(get_tree(), eq_loc)
	_badge_comida.text = "[%d]" % int(c["comida"])
	_badge_madera.text = "[%d]" % int(c["madera"])
	_badge_oro.text = "[%d]" % int(c["oro"])
	var ociosos: Array[Node3D] = c["ociosos"] as Array[Node3D]
	_cantidad_ociosos = ociosos.size()
	_boton_ocioso.text = str(_cantidad_ociosos)
	_boton_ocioso.disabled = _cantidad_ociosos == 0
	_boton_ocioso.modulate = Color(1.0, 0.94, 0.72, 1.0) if _cantidad_ociosos > 0 else Color(0.68, 0.66, 0.62, 0.85)


func _al_pulsar_ocioso() -> void:
	_indice_ocioso = ContadorTrabajadores.enfocar_siguiente_ocioso(get_tree(), _indice_ocioso)
	_refrescar_trabajadores()


func _mostrar_tooltip_ocioso() -> void:
	if EventBus == null: return
	EventBus.notificar_tooltip_accion({
		"titulo": "Aldeanos Inactivos (%d)" % _cantidad_ociosos,
		"descripcion": "Pulsa para seleccionar y centrar la cámara en el siguiente aldeano ocioso.",
		"costos": {},
		"aviso": "Todos trabajando." if _cantidad_ociosos == 0 else "",
	})


func _al_cambiar_recurso(tipo_recurso: int, nueva_cantidad: int, equipo_id: int = 0) -> void:
	if equipo_id != (RedLAN.obtener_jugador_local() if RedLAN != null else 0) or not _etiquetas_por_tipo.has(tipo_recurso): return
	var etiqueta: Label = _etiquetas_por_tipo[tipo_recurso] as Label
	if etiqueta != null: etiqueta.text = str(nueva_cantidad)
	_actualizar_estado_boton_edad()
func _actualizar_todos(recursos: Dictionary, equipo_id: int = 0) -> void:
	var eq_loc: int = RedLAN.obtener_jugador_local() if RedLAN != null else 0
	if equipo_id != eq_loc: return
	for tipo_var: Variant in recursos.keys(): _al_cambiar_recurso(int(tipo_var), int(recursos[tipo_var]), eq_loc)
func _al_actualizar_poblacion(actual: int, maxima: int, equipo_id: int = 0) -> void:
	if equipo_id == (RedLAN.obtener_jugador_local() if RedLAN != null else 0) and _label_poblacion != null: _label_poblacion.text = "%d / %d" % [actual, maxima]
func _al_avanzar_edad(_nueva_edad: int, nombre_edad: String) -> void:
	_nombre_edad = nombre_edad; _refrescar_estandarte(); _actualizar_estado_boton_edad()
func _al_cambiar_civilizacion(datos: DatosCivilizacion, equipo_id: int = 0) -> void:
	if equipo_id == (RedLAN.obtener_jugador_local() if RedLAN != null else 0) and datos != null: _nombre_civ = datos.nombre_visible; _refrescar_estandarte(); _actualizar_estado_boton_edad()
func _refrescar_estandarte() -> void:
	if _label_estandarte != null: _label_estandarte.text = "%s • %s" % [_nombre_civ.to_upper(), _nombre_edad.to_upper()]
func _obtener_avance_jugador() -> ComponenteAvanceEdad:
	var centro: CentroUrbano = AsistenteEspacialIA.buscar_centro_urbano_equipo(get_tree(), RedLAN.obtener_jugador_local() if RedLAN != null else 0)
	return BuscadorEntornoRTS.buscar_componente_avance_edad(centro) if centro != null else null
func _actualizar_estado_boton_edad() -> void:
	if _boton_edad == null or EdadManager == null or ResourceManager == null: return
	if not EdadManager.puede_avanzar_edad(): _boton_edad.disabled = true; return
	var avance: ComponenteAvanceEdad = _obtener_avance_jugador()
	if avance == null or avance.esta_avanzando(): _boton_edad.disabled = true; return
	_boton_edad.disabled = not ResourceManager.tiene_recursos(EdadManager.obtener_costos_siguiente_edad(), RedLAN.obtener_jugador_local() if RedLAN != null else 0)

func _al_pulsar_avanzar_edad() -> void:
	var avance: ComponenteAvanceEdad = _obtener_avance_jugador()
	if avance != null: avance.iniciar_avance(); _actualizar_estado_boton_edad()

func _refrescar_boton_audio() -> void:
	if _boton_audio == null: return
	var mute: bool = GestorAudio != null and GestorAudio.silenciado
	_boton_audio.text = "🔇" if mute else "🔊"
	_boton_audio.modulate = Color(0.82, 0.52, 0.48, 1.0) if mute else Color.WHITE
