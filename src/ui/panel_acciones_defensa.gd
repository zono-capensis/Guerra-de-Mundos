class_name PanelAccionesDefensa
extends HBoxContainer

## Botones contextuales táctiles (>= 48x48 px) para Murallas (Convertir en Puerta) y Puertas (Bloquear).

@onready var _boton_convertir: Button = $BotonConvertirPuerta as Button
@onready var _boton_bloquear: Button = $BotonBloquearPuerta as Button

var _muralla_actual: Muralla = null
var _puerta_actual: PuertaMuralla = null


func _ready() -> void:
	visible = false
	if _boton_convertir != null:
		_boton_convertir.pressed.connect(_al_pulsar_convertir)
	if _boton_bloquear != null:
		_boton_bloquear.pressed.connect(_al_pulsar_bloquear)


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
		_boton_convertir.visible = is_instance_valid(_muralla_actual)
		if _boton_convertir.visible:
			var c: Dictionary = _muralla_actual.obtener_costo_conversion_puerta()
			var mad: int = int(c.get(ResourceManager.TipoRecurso.MADERA, 20))
			var oro: int = int(c.get(ResourceManager.TipoRecurso.ORO, 15))
			_boton_convertir.text = "Convertir en Puerta (%d Mad / %d Oro)" % [mad, oro]
			_boton_convertir.disabled = ResourceManager == null or not ResourceManager.tiene_recursos(c, 0)
	if _boton_bloquear != null:
		_boton_bloquear.visible = is_instance_valid(_puerta_actual)
		if _boton_bloquear.visible:
			_boton_bloquear.text = "Abrir / Desbloquear Puerta" if _puerta_actual.bloqueada_manualmente else "Bloquear / Cerrar Puerta"


func _al_pulsar_convertir() -> void:
	if is_instance_valid(_muralla_actual):
		var nueva: PuertaMuralla = _muralla_actual.convertir_en_puerta()
		if nueva != null:
			ocultar()


func _al_pulsar_bloquear() -> void:
	if is_instance_valid(_puerta_actual):
		_puerta_actual.alternar_bloqueo()
		refrescar()
