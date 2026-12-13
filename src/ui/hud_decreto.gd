class_name HudDecreto
extends CanvasLayer

## Botón táctil estilo AoM del Decreto Táctico de un solo uso (visible cuando hay uno disponible).

@onready var _boton_decreto: Button = $RaizDecreto/BotonDecreto as Button

var _patrocinador_actual: DatosPatrocinador = null
var _en_punteria: bool = false


func _ready() -> void:
	if _boton_decreto != null:
		_boton_decreto.visible = false
		TemaMitologico.aplicar_estilo_casilla(_boton_decreto, GeneradorIconosAoM.obtener_icono("decreto"), Vector2(236.0, 54.0))
		_boton_decreto.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_boton_decreto.pressed.connect(_al_pulsar_boton)
		_boton_decreto.mouse_entered.connect(_mostrar_tooltip)
		_boton_decreto.button_down.connect(_mostrar_tooltip)
		_boton_decreto.mouse_exited.connect(_ocultar_tooltip)
	if EventBus != null:
		EventBus.decreto_disponible_cambiado.connect(_al_cambiar_decreto)
		EventBus.estado_modo_decreto_cambiado.connect(_al_cambiar_modo_punteria)
	if EdadManager != null:
		_al_cambiar_decreto(EdadManager.decreto_activo_disponible)


func _exit_tree() -> void:
	if EventBus == null:
		return
	if EventBus.decreto_disponible_cambiado.is_connected(_al_cambiar_decreto):
		EventBus.decreto_disponible_cambiado.disconnect(_al_cambiar_decreto)
	if EventBus.estado_modo_decreto_cambiado.is_connected(_al_cambiar_modo_punteria):
		EventBus.estado_modo_decreto_cambiado.disconnect(_al_cambiar_modo_punteria)


func _al_pulsar_boton() -> void:
	if EventBus == null:
		return
	if _en_punteria:
		EventBus.notificar_modo_decreto_cancelado()
	elif _patrocinador_actual != null:
		EventBus.notificar_modo_decreto_solicitado()


func _al_cambiar_decreto(patrocinador: DatosPatrocinador) -> void:
	_patrocinador_actual = patrocinador
	if patrocinador == null:
		_en_punteria = false
	_actualizar_boton()


func _al_cambiar_modo_punteria(activo: bool) -> void:
	_en_punteria = activo
	_actualizar_boton()


func _actualizar_boton() -> void:
	if _boton_decreto == null:
		return
	if _patrocinador_actual == null:
		_boton_decreto.visible = false
		return
	_boton_decreto.visible = true
	_boton_decreto.text = "Toca el mapa (Cancelar)" if _en_punteria else "Decreto: %s" % _patrocinador_actual.nombre_decreto


func _mostrar_tooltip() -> void:
	if EventBus == null or _patrocinador_actual == null:
		return
	EventBus.notificar_tooltip_accion({
		"titulo": "Decreto: %s" % _patrocinador_actual.nombre_decreto,
		"descripcion": _patrocinador_actual.descripcion_corta,
		"costos": {},
		"aviso": "Toca una zona del mapa para lanzarlo." if _en_punteria else "Poder único del Patrocinador",
	})


func _ocultar_tooltip() -> void:
	if EventBus != null:
		EventBus.notificar_tooltip_ocultar()
