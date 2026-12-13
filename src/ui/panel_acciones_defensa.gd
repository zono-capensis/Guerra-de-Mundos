class_name PanelAccionesDefensa
extends HBoxContainer

## Casillas contextuales 54x54 px para Murallas (Convertir en Puerta) y Puertas (Bloquear/Abrir).

@onready var _boton_convertir: Button = $BotonConvertirPuerta as Button
@onready var _boton_bloquear: Button = $BotonBloquearPuerta as Button

var _muralla_actual: Muralla = null
var _puerta_actual: PuertaMuralla = null


func _ready() -> void:
	visible = false
	if _boton_convertir != null:
		TemaMitologico.aplicar_estilo_casilla(_boton_convertir, GeneradorIconosAoM.obtener_icono("puerta"), Vector2(54.0, 54.0))
		_boton_convertir.text = ""
		_boton_convertir.pressed.connect(_al_pulsar_convertir)
		_boton_convertir.mouse_entered.connect(_tooltip_convertir)
		_boton_convertir.button_down.connect(_tooltip_convertir)
		_boton_convertir.mouse_exited.connect(_ocultar_tooltip)
	if _boton_bloquear != null:
		TemaMitologico.aplicar_estilo_casilla(_boton_bloquear, GeneradorIconosAoM.obtener_icono("bloquear"), Vector2(54.0, 54.0))
		_boton_bloquear.text = ""
		_boton_bloquear.pressed.connect(_al_pulsar_bloquear)
		_boton_bloquear.mouse_entered.connect(_tooltip_bloquear)
		_boton_bloquear.button_down.connect(_tooltip_bloquear)
		_boton_bloquear.mouse_exited.connect(_ocultar_tooltip)


func mostrar_para_entidad(entidad: Node3D) -> bool:
	_muralla_actual = entidad as Muralla
	_puerta_actual = entidad as PuertaMuralla
	if _muralla_actual == null and _puerta_actual == null:
		ocultar()
		return false
	visible = true
	refrescar()
	return true


func ocultar() -> void:
	_muralla_actual = null
	_puerta_actual = null
	visible = false


func refrescar() -> void:
	if _boton_convertir != null:
		_boton_convertir.visible = is_instance_valid(_muralla_actual) and _muralla_actual.tiene_vecinos_para_puerta()
		if _boton_convertir.visible:
			var c: Dictionary = _muralla_actual.obtener_costo_conversion_puerta()
			_boton_convertir.disabled = ResourceManager == null or not ResourceManager.tiene_recursos(c, 0)
	if _boton_bloquear != null:
		_boton_bloquear.visible = is_instance_valid(_puerta_actual)
		if _boton_bloquear.visible:
			_boton_bloquear.modulate = Color(1.0, 0.65, 0.55, 1.0) if _puerta_actual.bloqueada_manualmente else Color(1.0, 1.0, 1.0, 1.0)


func _al_pulsar_convertir() -> void:
	if is_instance_valid(_muralla_actual):
		var nueva: PuertaMuralla = _muralla_actual.convertir_en_puerta()
		if nueva != null:
			ocultar()
			_ocultar_tooltip()


func _al_pulsar_bloquear() -> void:
	if is_instance_valid(_puerta_actual):
		_puerta_actual.alternar_bloqueo()
		refrescar()
		_tooltip_bloquear()


func _tooltip_convertir() -> void:
	if not is_instance_valid(_muralla_actual) or EventBus == null:
		return
	EventBus.notificar_tooltip_accion({
		"titulo": "Convertir en Puerta",
		"descripcion": "Transforma este tramo de muralla en una Puerta automática que deja pasar a tus unidades.",
		"costos": _muralla_actual.obtener_costo_conversion_puerta(),
		"aviso": "",
	})


func _tooltip_bloquear() -> void:
	if not is_instance_valid(_puerta_actual) or EventBus == null:
		return
	var blq: bool = _puerta_actual.bloqueada_manualmente
	EventBus.notificar_tooltip_accion({
		"titulo": "Abrir Puerta" if blq else "Bloquear Puerta",
		"descripcion": "Restaura el paso automático de aliados." if blq else "Cierra la puerta manualmente impidiendo todo tránsito.",
		"costos": {},
		"aviso": "Estado: Cerrada" if blq else "Estado: Automática",
	})


func _ocultar_tooltip() -> void:
	if EventBus != null:
		EventBus.notificar_tooltip_ocultar()
