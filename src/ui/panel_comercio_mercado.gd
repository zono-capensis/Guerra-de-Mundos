class_name PanelComercioMercado
extends HBoxContainer

## Botones táctiles de trueque dinámico (Vender/Comprar Comida y Madera por Oro) al seleccionar Mercado.

var _btn_v_com: Button = null
var _btn_v_mad: Button = null
var _btn_c_com: Button = null
var _btn_c_mad: Button = null
var _activo: bool = false


func _ready() -> void:
	visible = false
	add_theme_constant_override("separation", 5)
	_btn_v_com = _crear_boton(func() -> void: _operar(true, ResourceManager.TipoRecurso.COMIDA), func() -> void: _tip(true, ResourceManager.TipoRecurso.COMIDA))
	_btn_v_mad = _crear_boton(func() -> void: _operar(true, ResourceManager.TipoRecurso.MADERA), func() -> void: _tip(true, ResourceManager.TipoRecurso.MADERA))
	_btn_c_com = _crear_boton(func() -> void: _operar(false, ResourceManager.TipoRecurso.COMIDA), func() -> void: _tip(false, ResourceManager.TipoRecurso.COMIDA))
	_btn_c_mad = _crear_boton(func() -> void: _operar(false, ResourceManager.TipoRecurso.MADERA), func() -> void: _tip(false, ResourceManager.TipoRecurso.MADERA))


func mostrar_para_entidad(entidad: Node3D) -> void:
	var eq_loc: int = RedLAN.obtener_jugador_local() if RedLAN != null else 0
	_activo = entidad is Mercado and BuscadorEntornoRTS.obtener_equipo(entidad) == eq_loc
	visible = _activo
	if _activo:
		refrescar()


func ocultar() -> void:
	_activo = false
	visible = false


func refrescar() -> void:
	if not _activo or ResourceManager == null:
		return
	var vc: int = SistemaComercioAoM.obtener_tasa_venta(ResourceManager.TipoRecurso.COMIDA)
	var vm: int = SistemaComercioAoM.obtener_tasa_venta(ResourceManager.TipoRecurso.MADERA)
	var cc: int = SistemaComercioAoM.obtener_tasa_compra(ResourceManager.TipoRecurso.COMIDA)
	var cm: int = SistemaComercioAoM.obtener_tasa_compra(ResourceManager.TipoRecurso.MADERA)
	_btn_v_com.text = "-100C\n+%dO" % vc
	_btn_v_mad.text = "-100M\n+%dO" % vm
	_btn_c_com.text = "+100C\n-%dO" % cc
	_btn_c_mad.text = "+100M\n-%dO" % cm
	var eq_loc: int = RedLAN.obtener_jugador_local() if RedLAN != null else 0
	_btn_v_com.disabled = not ResourceManager.tiene_recursos({ResourceManager.TipoRecurso.COMIDA: 100}, eq_loc)
	_btn_v_mad.disabled = not ResourceManager.tiene_recursos({ResourceManager.TipoRecurso.MADERA: 100}, eq_loc)
	_btn_c_com.disabled = not ResourceManager.tiene_recursos({ResourceManager.TipoRecurso.ORO: cc}, eq_loc)
	_btn_c_mad.disabled = not ResourceManager.tiene_recursos({ResourceManager.TipoRecurso.ORO: cm}, eq_loc)


func _operar(es_venta: bool, tipo: int) -> void:
	var eq_loc: int = RedLAN.obtener_jugador_local() if RedLAN != null else 0
	if RedLAN != null and RedLAN.esta_en_red():
		var sync: SincronizadorPartidaLAN = SincronizadorPartidaLAN.obtener_activo(get_tree())
		if sync != null: sync.enviar_comercio(es_venta, tipo, eq_loc); refrescar(); return
	if es_venta:
		SistemaComercioAoM.vender_recurso(tipo, eq_loc)
	else:
		SistemaComercioAoM.comprar_recurso(tipo, eq_loc)
	refrescar()


func _tip(es_venta: bool, tipo: int) -> void:
	if EventBus == null:
		return
	var nom: String = "Comida" if tipo == ResourceManager.TipoRecurso.COMIDA else "Madera"
	if es_venta:
		var oro: int = SistemaComercioAoM.obtener_tasa_venta(tipo)
		EventBus.notificar_tooltip_accion({
			"titulo": "Vender 100 %s" % nom,
			"descripcion": "Recibes +%d Oro. El precio baja -3 Oro por venta (mín. 25) y se recupera con el tiempo." % oro,
			"costos": {tipo: 100},
			"aviso": "",
		})
	else:
		var oro: int = SistemaComercioAoM.obtener_tasa_compra(tipo)
		EventBus.notificar_tooltip_accion({
			"titulo": "Comprar 100 %s" % nom,
			"descripcion": "Cuesta %d Oro. El precio sube +4 Oro por compra y baja gradualmente." % oro,
			"costos": {ResourceManager.TipoRecurso.ORO: oro},
			"aviso": "",
		})


func _crear_boton(al_pulsar: Callable, al_tip: Callable) -> Button:
	var btn: Button = Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 11)
	TemaMitologico.aplicar_estilo_casilla(btn, null, Vector2(56.0, 54.0))
	btn.add_theme_color_override("font_color", TemaMitologico.COLOR_ORO_BRILLANTE)
	btn.pressed.connect(al_pulsar)
	CatalogoUIAoM.conectar_tooltip(btn, al_tip)
	add_child(btn)
	return btn
