class_name HudConstruccion
extends CanvasLayer

## Panel inferior táctil/PC para iniciar o cancelar la colocación de edificios con costos por civilización.

@export var datos_casa: DatosEdificio
@export var datos_granero: DatosEdificio
@export var datos_almacen: DatosEdificio
@export var datos_granja: DatosEdificio
@export var datos_templo: DatosEdificio
@export var datos_cuartel: DatosEdificio

@onready var _boton_casa: Button = $RaizInferior/PanelBarra/Margen/ContenedorBotones/BotonCasa as Button
@onready var _boton_granero: Button = $RaizInferior/PanelBarra/Margen/ContenedorBotones/BotonGranero as Button
@onready var _boton_almacen: Button = $RaizInferior/PanelBarra/Margen/ContenedorBotones/BotonAlmacen as Button
@onready var _boton_granja: Button = $RaizInferior/PanelBarra/Margen/ContenedorBotones/BotonGranja as Button
@onready var _boton_templo: Button = $RaizInferior/PanelBarra/Margen/ContenedorBotones/BotonTemplo as Button
@onready var _boton_cuartel: Button = $RaizInferior/PanelBarra/Margen/ContenedorBotones/BotonCuartel as Button
@onready var _boton_cancelar: Button = $RaizInferior/PanelBarra/Margen/ContenedorBotones/BotonCancelar as Button


func _ready() -> void:
	for par: Array in [
		[_boton_casa, datos_casa],
		[_boton_granero, datos_granero],
		[_boton_almacen, datos_almacen],
		[_boton_granja, datos_granja],
		[_boton_templo, datos_templo],
		[_boton_cuartel, datos_cuartel],
	]:
		var btn: Button = par[0] as Button
		var datos: DatosEdificio = par[1] as DatosEdificio
		if btn != null:
			btn.pressed.connect(func() -> void: _solicitar(datos))
	if _boton_cancelar != null:
		_boton_cancelar.visible = false
		_boton_cancelar.pressed.connect(_al_pulsar_cancelar)
	if EventBus != null:
		EventBus.recursos_actualizados.connect(_al_actualizar_recursos)
		EventBus.estado_modo_construccion_cambiado.connect(_al_cambiar_modo_construccion)
		EventBus.civilizacion_cambiada.connect(_al_cambiar_civilizacion)
	_actualizar_disponibilidad_botones()


func _exit_tree() -> void:
	if EventBus == null:
		return
	for par: Array in [
		[EventBus.recursos_actualizados, _al_actualizar_recursos],
		[EventBus.estado_modo_construccion_cambiado, _al_cambiar_modo_construccion],
		[EventBus.civilizacion_cambiada, _al_cambiar_civilizacion],
	]:
		if (par[0] as Signal).is_connected(par[1] as Callable):
			(par[0] as Signal).disconnect(par[1] as Callable)


func _solicitar(datos: DatosEdificio) -> void:
	if datos != null and EventBus != null:
		EventBus.notificar_modo_construccion_solicitado(datos)


func _al_pulsar_cancelar() -> void:
	if EventBus != null:
		EventBus.notificar_modo_construccion_cancelado()


func _al_actualizar_recursos(_recursos: Dictionary, equipo_id: int = 0) -> void:
	if equipo_id == 0:
		_actualizar_disponibilidad_botones()


func _al_cambiar_civilizacion(_datos: DatosCivilizacion, equipo_id: int = 0) -> void:
	if equipo_id == 0:
		_actualizar_disponibilidad_botones()


func _al_cambiar_modo_construccion(activo: bool) -> void:
	if _boton_cancelar != null:
		_boton_cancelar.visible = activo


func _actualizar_disponibilidad_botones() -> void:
	if ResourceManager == null:
		return
	_actualizar_boton(_boton_casa, datos_casa, "Casa")
	_actualizar_boton(_boton_granero, datos_granero, "Granero")
	_actualizar_boton(_boton_almacen, datos_almacen, "Almacén")
	_actualizar_boton(_boton_granja, datos_granja, "Granja")
	_actualizar_boton(_boton_cuartel, datos_cuartel, "Cuartel")
	var civ: DatosCivilizacion = CivilizacionManager.obtener_civilizacion(0) if CivilizacionManager != null else null
	if _boton_templo != null and civ != null and civ.metodo_prestigio == DatosCivilizacion.MetodoPrestigio.COMBATE_DANO:
		_boton_templo.text = "Templo\n(Por combate)"
		_boton_templo.disabled = true
	else:
		_actualizar_boton(_boton_templo, datos_templo, "Templo")


func _actualizar_boton(boton: Button, datos: DatosEdificio, etiqueta: String) -> void:
	if boton == null or datos == null:
		return
	var costos: Dictionary = _obtener_costos(datos)
	boton.text = "%s\n%s" % [etiqueta, _formatear_costos(costos)]
	boton.disabled = not ResourceManager.tiene_recursos(costos, 0)


func _obtener_costos(datos: DatosEdificio) -> Dictionary:
	if CivilizacionManager != null:
		return CivilizacionManager.obtener_costo_edificio_ajustado(datos, 0)
	return datos.obtener_diccionario_costos()


func _formatear_costos(costos: Dictionary) -> String:
	var p: Array[String] = []
	if costos.has(ResourceManager.TipoRecurso.MADERA): p.append("%d Mad" % int(costos[ResourceManager.TipoRecurso.MADERA]))
	if costos.has(ResourceManager.TipoRecurso.ORO): p.append("%d Oro" % int(costos[ResourceManager.TipoRecurso.ORO]))
	if costos.has(ResourceManager.TipoRecurso.COMIDA): p.append("%d Com" % int(costos[ResourceManager.TipoRecurso.COMIDA]))
	return " / ".join(p)
