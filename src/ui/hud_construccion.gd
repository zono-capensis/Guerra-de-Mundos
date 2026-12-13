class_name HudConstruccion
extends CanvasLayer

## Matriz inferior 2x6 estilo Age of Mythology (casillas 54x54 px con iconos y tooltips de pergamino).

@export var datos_casa: DatosEdificio
@export var datos_granero: DatosEdificio
@export var datos_almacen: DatosEdificio
@export var datos_granja: DatosEdificio
@export var datos_templo: DatosEdificio
@export var datos_cuartel: DatosEdificio
@export var datos_establo: DatosEdificio
@export var datos_taller: DatosEdificio
@export var datos_muralla: DatosEdificio
@export var datos_torre: DatosEdificio
@export var datos_centro_urbano: DatosEdificio
@export var datos_mercado: DatosEdificio

@onready var _panel_barra: PanelContainer = $RaizInferior/PanelBarra as PanelContainer
@onready var _panel_cancelar: PanelContainer = $RaizInferior/PanelCancelar as PanelContainer
@onready var _boton_casa: Button = $RaizInferior/PanelBarra/Margen/MatrizEdificios/BotonCasa as Button
@onready var _boton_granero: Button = $RaizInferior/PanelBarra/Margen/MatrizEdificios/BotonGranero as Button
@onready var _boton_almacen: Button = $RaizInferior/PanelBarra/Margen/MatrizEdificios/BotonAlmacen as Button
@onready var _boton_granja: Button = $RaizInferior/PanelBarra/Margen/MatrizEdificios/BotonGranja as Button
@onready var _boton_templo: Button = $RaizInferior/PanelBarra/Margen/MatrizEdificios/BotonTemplo as Button
@onready var _boton_cuartel: Button = $RaizInferior/PanelBarra/Margen/MatrizEdificios/BotonCuartel as Button
@onready var _boton_establo: Button = $RaizInferior/PanelBarra/Margen/MatrizEdificios/BotonEstablo as Button
@onready var _boton_taller: Button = $RaizInferior/PanelBarra/Margen/MatrizEdificios/BotonTaller as Button
@onready var _boton_muralla: Button = $RaizInferior/PanelBarra/Margen/MatrizEdificios/BotonMuralla as Button
@onready var _boton_torre: Button = $RaizInferior/PanelBarra/Margen/MatrizEdificios/BotonTorre as Button
@onready var _boton_centro_urbano: Button = $RaizInferior/PanelBarra/Margen/MatrizEdificios/BotonCentroUrbano as Button
@onready var _boton_mercado: Button = $RaizInferior/PanelBarra/Margen/MatrizEdificios/BotonMercado as Button
@onready var _boton_rotar: Button = $RaizInferior/PanelBarra/Margen/MatrizEdificios/BotonRotar as Button
@onready var _boton_cancelar: Button = $RaizInferior/PanelCancelar/MargenCancelar/BotonCancelar as Button

var _entradas: Array[Dictionary] = []


func _ready() -> void:
	_panel_barra.add_theme_stylebox_override("panel", TemaMitologico.crear_marco_piedra_bronce(3))
	_panel_cancelar.add_theme_stylebox_override("panel", TemaMitologico.crear_marco_piedra_bronce(2))
	_registrar_casillas()
	_configurar_botones_contextuales()
	if EventBus != null:
		EventBus.recursos_actualizados.connect(_al_actualizar_recursos)
		EventBus.estado_modo_construccion_cambiado.connect(_al_cambiar_modo_construccion)
		EventBus.civilizacion_cambiada.connect(_al_cambiar_civilizacion)
		EventBus.edad_avanzada.connect(_al_avanzar_edad)
	_actualizar_disponibilidad_botones()


func _exit_tree() -> void:
	if EventBus == null:
		return
	for par: Array in [
		[EventBus.recursos_actualizados, _al_actualizar_recursos],
		[EventBus.estado_modo_construccion_cambiado, _al_cambiar_modo_construccion],
		[EventBus.civilizacion_cambiada, _al_cambiar_civilizacion],
		[EventBus.edad_avanzada, _al_avanzar_edad],
	]:
		if (par[0] as Signal).is_connected(par[1] as Callable):
			(par[0] as Signal).disconnect(par[1] as Callable)


func _registrar_casillas() -> void:
	_entradas = [
		{"btn": _boton_casa, "datos": datos_casa, "icono": "casa", "desc": "Aumenta el límite de población en +5 habitantes."},
		{"btn": _boton_granero, "datos": datos_granero, "icono": "granero", "desc": "Punto de entrega de Comida e investigación agrícola."},
		{"btn": _boton_almacen, "datos": datos_almacen, "icono": "almacen", "desc": "Punto de entrega de Madera y Oro, con mejoras de herramientas."},
		{"btn": _boton_granja, "datos": datos_granja, "icono": "granja", "desc": "Fuente renovable e infinita de Comida para un aldeano."},
		{"btn": _boton_templo, "datos": datos_templo, "icono": "templo", "desc": "Genera Prestigio y recluta Unidades Míticas de tu civilización."},
		{"btn": _boton_cuartel, "datos": datos_cuartel, "icono": "cuartel", "desc": "Entrena Hoplitas y Arqueros e investiga armas y escudos."},
		{"btn": _boton_establo, "datos": datos_establo, "icono": "establo", "desc": "Entrena Caballería rápida, fuerte contra Arqueros y Asedio."},
		{"btn": _boton_taller, "datos": datos_taller, "icono": "taller_asedio", "desc": "Construye Catapultas de largo alcance para derribar murallas."},
		{"btn": _boton_muralla, "datos": datos_muralla, "icono": "muralla", "desc": "Traza una muralla continua (inicio -> fin). Selecciona un tramo central para convertirlo en Puerta."},
		{"btn": _boton_torre, "datos": datos_torre, "icono": "torre", "desc": "Torre defensiva con gran visión y disparo automático de flechas."},
		{"btn": _boton_centro_urbano, "datos": datos_centro_urbano, "icono": "centro_urbano", "desc": "Funda un Centro Urbano sobre un Asentamiento Neutral libre. Eleva el tope de población a 100."},
		{"btn": _boton_mercado, "datos": datos_mercado, "icono": "mercado", "desc": "Intercambia Comida/Madera por Oro con precios dinámicos y entrena Caravanas de Llamas."},
	]
	for e: Dictionary in _entradas:
		var btn: Button = e["btn"] as Button
		var datos: DatosEdificio = e["datos"] as DatosEdificio
		var icono_key: String = String(e["icono"])
		var desc: String = String(e["desc"])
		if btn == null:
			continue
		TemaMitologico.aplicar_estilo_casilla(btn, CatalogoUIAoM.obtener_icono_ui(icono_key, get_tree()), Vector2(48.0, 48.0))
		btn.pressed.connect(func() -> void: _solicitar(datos))
		btn.mouse_entered.connect(func() -> void: _mostrar_tooltip_edificio(datos, desc))
		btn.button_down.connect(func() -> void: _mostrar_tooltip_edificio(datos, desc))
		btn.mouse_exited.connect(_ocultar_tooltip)


func _configurar_botones_contextuales() -> void:
	TemaMitologico.aplicar_estilo_casilla(_boton_rotar, GeneradorIconosAoM.obtener_icono("rotar"), Vector2(54.0, 54.0))
	TemaMitologico.aplicar_estilo_casilla(_boton_cancelar, GeneradorIconosAoM.obtener_icono("cancelar"), Vector2(54.0, 54.0))
	_boton_rotar.visible = false
	_panel_cancelar.visible = false
	_boton_rotar.pressed.connect(func() -> void: EventBus.notificar_rotar_construccion())
	_boton_cancelar.pressed.connect(func() -> void: EventBus.notificar_modo_construccion_cancelado())
	_boton_rotar.mouse_entered.connect(func() -> void: _mostrar_tooltip_simple("Rotar 90° (Tecla R)", "Gira la orientación de la estructura antes de colocarla."))
	_boton_rotar.button_down.connect(func() -> void: _mostrar_tooltip_simple("Rotar 90° (Tecla R)", "Gira la orientación de la estructura antes de colocarla."))
	_boton_rotar.mouse_exited.connect(_ocultar_tooltip)
	_boton_cancelar.mouse_entered.connect(func() -> void: _mostrar_tooltip_simple("Cancelar Obra", "Abandona el modo de colocación de edificio."))
	_boton_cancelar.button_down.connect(func() -> void: _mostrar_tooltip_simple("Cancelar Obra", "Abandona el modo de colocación de edificio."))
	_boton_cancelar.mouse_exited.connect(_ocultar_tooltip)


func _solicitar(datos: DatosEdificio) -> void:
	if datos != null and EventBus != null:
		EventBus.notificar_modo_construccion_solicitado(datos)


func _al_actualizar_recursos(_r: Dictionary, eq: int = 0) -> void:
	if eq == (RedLAN.obtener_jugador_local() if RedLAN != null else 0): _actualizar_disponibilidad_botones()

func _al_cambiar_civilizacion(_d: DatosCivilizacion, eq: int = 0) -> void:
	if eq == (RedLAN.obtener_jugador_local() if RedLAN != null else 0): _actualizar_disponibilidad_botones()


func _al_avanzar_edad(_edad: int, _nombre: String) -> void:
	_actualizar_disponibilidad_botones()


func _al_cambiar_modo_construccion(activo: bool) -> void:
	_boton_rotar.visible = activo
	_panel_cancelar.visible = activo


func _actualizar_disponibilidad_botones() -> void:
	if ResourceManager == null:
		return
	var edad_actual: int = EdadManager.edad_actual if EdadManager != null else 0
	for e: Dictionary in _entradas:
		var btn: Button = e["btn"] as Button
		var datos: DatosEdificio = e["datos"] as DatosEdificio
		if btn == null or datos == null:
			continue
		if datos.edad_requerida > edad_actual:
			btn.disabled = true
			continue
		var eq_loc: int = RedLAN.obtener_jugador_local() if RedLAN != null else 0
		var costos: Dictionary = CivilizacionManager.obtener_costo_edificio_ajustado(datos, eq_loc) if CivilizacionManager != null else datos.obtener_diccionario_costos()
		btn.disabled = not ResourceManager.tiene_recursos(costos, eq_loc)


func _mostrar_tooltip_edificio(datos: DatosEdificio, desc: String) -> void:
	if datos == null or EventBus == null: return
	var edad_actual: int = EdadManager.edad_actual if EdadManager != null else 0
	var eq_loc: int = RedLAN.obtener_jugador_local() if RedLAN != null else 0
	var costos: Dictionary = CivilizacionManager.obtener_costo_edificio_ajustado(datos, eq_loc) if CivilizacionManager != null else datos.obtener_diccionario_costos()
	var desc_final: String = _descripcion_templo_civilizacion() if datos == datos_templo else desc
	var aviso: String = "Requiere %s" % EdadManager.obtener_nombre_edad(datos.edad_requerida) if (datos.edad_requerida > edad_actual and EdadManager != null) else ""
	EventBus.notificar_tooltip_accion({"titulo": datos.nombre_visible, "descripcion": desc_final, "costos": costos, "aviso": aviso})


func _descripcion_templo_civilizacion() -> String:
	var eq_loc: int = RedLAN.obtener_jugador_local() if RedLAN != null else 0
	var civ: DatosCivilizacion = CivilizacionManager.obtener_civilizacion(eq_loc) if CivilizacionManager != null else null
	var id_c: String = civ.id_civilizacion.to_lower() if civ != null else "griegos"
	if id_c == "egipcios":
		return "Genera Prestigio pasivo y entrena la Unidad Mítica: Anubita (al elegir Patrocinador)."
	if id_c == "nordicos":
		return "Santuario nórdico que entrena la Unidad Mítica: Valquiria (al elegir Patrocinador)."
	return "Genera Prestigio con aldeanos y entrena la Unidad Mítica: Minotauro (al elegir Patrocinador)."


func _mostrar_tooltip_simple(titulo: String, desc: String) -> void:
	if EventBus != null:
		EventBus.notificar_tooltip_accion({"titulo": titulo, "descripcion": desc, "costos": {}, "aviso": ""})


func _ocultar_tooltip() -> void:
	if EventBus != null:
		EventBus.notificar_tooltip_ocultar()
