class_name HudConstruccion
extends CanvasLayer

## Panel inferior táctil/PC para iniciar o cancelar la colocación de edificios.

@export var datos_casa: DatosEdificio
@export var datos_templo: DatosEdificio

@onready var _boton_casa: Button = (
	$RaizInferior/PanelBarra/Margen/ContenedorBotones/BotonCasa as Button
)
@onready var _boton_templo: Button = (
	$RaizInferior/PanelBarra/Margen/ContenedorBotones/BotonTemplo as Button
)
@onready var _boton_cancelar: Button = (
	$RaizInferior/PanelBarra/Margen/ContenedorBotones/BotonCancelar as Button
)


func _ready() -> void:
	if _boton_casa != null:
		_boton_casa.pressed.connect(_al_pulsar_casa)
	if _boton_templo != null:
		_boton_templo.pressed.connect(_al_pulsar_templo)
	if _boton_cancelar != null:
		_boton_cancelar.visible = false
		_boton_cancelar.pressed.connect(_al_pulsar_cancelar)
	if EventBus != null:
		EventBus.recursos_actualizados.connect(_al_actualizar_recursos)
		EventBus.estado_modo_construccion_cambiado.connect(_al_cambiar_modo_construccion)
	_actualizar_disponibilidad_botones()


func _exit_tree() -> void:
	if EventBus == null:
		return
	if EventBus.recursos_actualizados.is_connected(_al_actualizar_recursos):
		EventBus.recursos_actualizados.disconnect(_al_actualizar_recursos)
	if EventBus.estado_modo_construccion_cambiado.is_connected(_al_cambiar_modo_construccion):
		EventBus.estado_modo_construccion_cambiado.disconnect(_al_cambiar_modo_construccion)


func _al_pulsar_casa() -> void:
	if datos_casa != null and EventBus != null:
		EventBus.notificar_modo_construccion_solicitado(datos_casa)


func _al_pulsar_templo() -> void:
	if datos_templo != null and EventBus != null:
		EventBus.notificar_modo_construccion_solicitado(datos_templo)


func _al_pulsar_cancelar() -> void:
	if EventBus != null:
		EventBus.notificar_modo_construccion_cancelado()


func _al_actualizar_recursos(_recursos: Dictionary) -> void:
	_actualizar_disponibilidad_botones()


func _al_cambiar_modo_construccion(activo: bool) -> void:
	if _boton_cancelar != null:
		_boton_cancelar.visible = activo


func _actualizar_disponibilidad_botones() -> void:
	if ResourceManager == null:
		return
	if _boton_casa != null and datos_casa != null:
		_boton_casa.disabled = not ResourceManager.tiene_recursos(datos_casa.obtener_diccionario_costos())
	if _boton_templo != null and datos_templo != null:
		_boton_templo.disabled = not ResourceManager.tiene_recursos(datos_templo.obtener_diccionario_costos())
