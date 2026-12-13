class_name HudConstruccion
extends CanvasLayer

## Panel inferior de 2 filas táctil/PC para construir edificios (con requisito de edad), rotar 90° y cancelar.

@export var datos_casa: DatosEdificio
@export var datos_granero: DatosEdificio
@export var datos_almacen: DatosEdificio
@export var datos_granja: DatosEdificio
@export var datos_templo: DatosEdificio
@export var datos_cuartel: DatosEdificio
@export var datos_establo: DatosEdificio
@export var datos_taller: DatosEdificio
@export var datos_muralla: DatosEdificio
@export var datos_puerta: DatosEdificio
@export var datos_torre: DatosEdificio

@onready var _boton_casa: Button = $RaizInferior/PanelBarra/Margen/Filas/FilaEconomia/BotonCasa as Button
@onready var _boton_granero: Button = $RaizInferior/PanelBarra/Margen/Filas/FilaEconomia/BotonGranero as Button
@onready var _boton_almacen: Button = $RaizInferior/PanelBarra/Margen/Filas/FilaEconomia/BotonAlmacen as Button
@onready var _boton_granja: Button = $RaizInferior/PanelBarra/Margen/Filas/FilaEconomia/BotonGranja as Button
@onready var _boton_templo: Button = $RaizInferior/PanelBarra/Margen/Filas/FilaEconomia/BotonTemplo as Button
@onready var _boton_cuartel: Button = $RaizInferior/PanelBarra/Margen/Filas/FilaEconomia/BotonCuartel as Button
@onready var _boton_establo: Button = $RaizInferior/PanelBarra/Margen/Filas/FilaMilitar/BotonEstablo as Button
@onready var _boton_taller: Button = $RaizInferior/PanelBarra/Margen/Filas/FilaMilitar/BotonTaller as Button
@onready var _boton_muralla: Button = $RaizInferior/PanelBarra/Margen/Filas/FilaMilitar/BotonMuralla as Button
@onready var _boton_puerta: Button = $RaizInferior/PanelBarra/Margen/Filas/FilaMilitar/BotonPuerta as Button
@onready var _boton_torre: Button = $RaizInferior/PanelBarra/Margen/Filas/FilaMilitar/BotonTorre as Button
@onready var _boton_rotar: Button = $RaizInferior/PanelBarra/Margen/Filas/FilaMilitar/BotonRotar as Button
@onready var _boton_cancelar: Button = $RaizInferior/PanelBarra/Margen/Filas/FilaMilitar/BotonCancelar as Button

func _ready() -> void:
	for par: Array in [
		[_boton_casa, datos_casa], [_boton_granero, datos_granero], [_boton_almacen, datos_almacen],
		[_boton_granja, datos_granja], [_boton_templo, datos_templo], [_boton_cuartel, datos_cuartel],
		[_boton_establo, datos_establo], [_boton_taller, datos_taller], [_boton_muralla, datos_muralla],
		[_boton_puerta, datos_puerta], [_boton_torre, datos_torre],
	]:
		var btn: Button = par[0] as Button
		var datos: DatosEdificio = par[1] as DatosEdificio
		if btn != null: btn.pressed.connect(func() -> void: _solicitar(datos))
	if _boton_rotar != null:
		_boton_rotar.visible = false
		_boton_rotar.pressed.connect(_al_pulsar_rotar)
	if _boton_cancelar != null:
		_boton_cancelar.visible = false
		_boton_cancelar.pressed.connect(_al_pulsar_cancelar)
	if EventBus != null:
		EventBus.recursos_actualizados.connect(_al_actualizar_recursos)
		EventBus.estado_modo_construccion_cambiado.connect(_al_cambiar_modo_construccion)
		EventBus.civilizacion_cambiada.connect(_al_cambiar_civilizacion)
		EventBus.edad_avanzada.connect(_al_avanzar_edad)
	_actualizar_disponibilidad_botones()

func _exit_tree() -> void:
	if EventBus == null: return
	for par: Array in [
		[EventBus.recursos_actualizados, _al_actualizar_recursos],
		[EventBus.estado_modo_construccion_cambiado, _al_cambiar_modo_construccion],
		[EventBus.civilizacion_cambiada, _al_cambiar_civilizacion],
		[EventBus.edad_avanzada, _al_avanzar_edad],
	]:
		if (par[0] as Signal).is_connected(par[1] as Callable):
			(par[0] as Signal).disconnect(par[1] as Callable)

func _solicitar(datos: DatosEdificio) -> void:
	if datos != null and EventBus != null: EventBus.notificar_modo_construccion_solicitado(datos)

func _al_pulsar_rotar() -> void:
	if EventBus != null: EventBus.notificar_rotar_construccion()

func _al_pulsar_cancelar() -> void:
	if EventBus != null: EventBus.notificar_modo_construccion_cancelado()

func _al_actualizar_recursos(_r: Dictionary, eq: int = 0) -> void:
	if eq == 0: _actualizar_disponibilidad_botones()

func _al_cambiar_civilizacion(_d: DatosCivilizacion, eq: int = 0) -> void:
	if eq == 0: _actualizar_disponibilidad_botones()

func _al_avanzar_edad(_edad: int, _nombre: String) -> void:
	_actualizar_disponibilidad_botones()

func _al_cambiar_modo_construccion(activo: bool) -> void:
	if _boton_rotar != null: _boton_rotar.visible = activo
	if _boton_cancelar != null: _boton_cancelar.visible = activo

func _actualizar_disponibilidad_botones() -> void:
	if ResourceManager == null: return
	_actualizar_boton(_boton_casa, datos_casa, "Casa")
	_actualizar_boton(_boton_granero, datos_granero, "Granero")
	_actualizar_boton(_boton_almacen, datos_almacen, "Almacén")
	_actualizar_boton(_boton_granja, datos_granja, "Granja")
	_actualizar_boton(_boton_cuartel, datos_cuartel, "Cuartel")
	_actualizar_boton(_boton_establo, datos_establo, "Establo")
	_actualizar_boton(_boton_taller, datos_taller, "Taller Asedio")
	_actualizar_boton(_boton_muralla, datos_muralla, "Muralla")
	_actualizar_boton(_boton_puerta, datos_puerta, "Puerta")
	_actualizar_boton(_boton_torre, datos_torre, "Torre")
	var civ: DatosCivilizacion = CivilizacionManager.obtener_civilizacion(0) if CivilizacionManager != null else null
	if _boton_templo != null and civ != null and civ.metodo_prestigio == DatosCivilizacion.MetodoPrestigio.COMBATE_DANO:
		_boton_templo.text = "Templo\n(Por combate)"
		_boton_templo.disabled = true
	else:
		_actualizar_boton(_boton_templo, datos_templo, "Templo")

func _actualizar_boton(boton: Button, datos: DatosEdificio, etiqueta: String) -> void:
	if boton == null or datos == null: return
	var edad_actual: int = EdadManager.edad_actual if EdadManager != null else 0
	if datos.edad_requerida > edad_actual:
		var nom_edad: String = EdadManager.obtener_nombre_edad(datos.edad_requerida) if EdadManager != null else ("Edad %d" % datos.edad_requerida)
		boton.text = "%s\n(Req. %s)" % [etiqueta, nom_edad]
		boton.disabled = true
		return
	var costos: Dictionary = CivilizacionManager.obtener_costo_edificio_ajustado(datos, 0) if CivilizacionManager != null else datos.obtener_diccionario_costos()
	boton.text = "%s\n%s" % [etiqueta, _formatear_costos(costos)]
	boton.disabled = not ResourceManager.tiene_recursos(costos, 0)

func _formatear_costos(costos: Dictionary) -> String:
	var p: Array[String] = []
	if costos.has(ResourceManager.TipoRecurso.MADERA): p.append("%d Mad" % int(costos[ResourceManager.TipoRecurso.MADERA]))
	if costos.has(ResourceManager.TipoRecurso.ORO): p.append("%d Oro" % int(costos[ResourceManager.TipoRecurso.ORO]))
	if costos.has(ResourceManager.TipoRecurso.COMIDA): p.append("%d Com" % int(costos[ResourceManager.TipoRecurso.COMIDA]))
	return " / ".join(p)
