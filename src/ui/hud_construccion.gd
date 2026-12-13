class_name HudConstruccion
extends CanvasLayer

## Panel inferior táctil/PC para iniciar o cancelar la colocación de edificios.

@export var datos_casa: DatosEdificio
@export var datos_templo: DatosEdificio
@export var datos_cuartel: DatosEdificio

@onready var _boton_casa: Button = $RaizInferior/PanelBarra/Margen/ContenedorBotones/BotonCasa as Button
@onready var _boton_templo: Button = $RaizInferior/PanelBarra/Margen/ContenedorBotones/BotonTemplo as Button
@onready var _boton_cuartel: Button = $RaizInferior/PanelBarra/Margen/ContenedorBotones/BotonCuartel as Button
@onready var _boton_cancelar: Button = $RaizInferior/PanelBarra/Margen/ContenedorBotones/BotonCancelar as Button


func _ready() -> void:
	if _boton_casa != null:
		_boton_casa.pressed.connect(func() -> void: _solicitar(datos_casa))
	if _boton_templo != null:
		_boton_templo.pressed.connect(func() -> void: _solicitar(datos_templo))
	if _boton_cuartel != null:
		_boton_cuartel.pressed.connect(func() -> void: _solicitar(datos_cuartel))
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


func _solicitar(datos: DatosEdificio) -> void:
	if datos != null and EventBus != null:
		EventBus.notificar_modo_construccion_solicitado(datos)


func _al_pulsar_cancelar() -> void:
	if EventBus != null:
		EventBus.notificar_modo_construccion_cancelado()


func _al_actualizar_recursos(_recursos: Dictionary, equipo_id: int = 0) -> void:
	if equipo_id == 0:
		_actualizar_disponibilidad_botones()


func _al_cambiar_modo_construccion(activo: bool) -> void:
	if _boton_cancelar != null:
		_boton_cancelar.visible = activo


func _actualizar_disponibilidad_botones() -> void:
	if ResourceManager == null:
		return
	_actualizar_boton(_boton_casa, datos_casa)
	_actualizar_boton(_boton_templo, datos_templo)
	_actualizar_boton(_boton_cuartel, datos_cuartel)


func _actualizar_boton(boton: Button, datos: DatosEdificio) -> void:
	if boton != null and datos != null:
		boton.disabled = not ResourceManager.tiene_recursos(datos.obtener_diccionario_costos())
