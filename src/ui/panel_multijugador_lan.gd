class_name PanelMultijugadorLAN
extends VBoxContainer

## Panel táctil (>= 48 px) para elegir Local, Crear Sala LAN (Host) o Unirse a Sala LAN por IP.

var _btn_local: Button = null
var _btn_host: Button = null
var _btn_cliente: Button = null
var _box_host: HBoxContainer = null
var _lbl_ip_host: Label = null
var _btn_copiar: Button = null
var _box_cliente: HBoxContainer = null
var _input_ip: LineEdit = null
var _btn_conectar: Button = null
var _lbl_estado: Label = null
var _modo_ui: int = 0


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	_construir_ui()
	if RedLAN != null:
		RedLAN.estado_red_cambiado.connect(_al_cambiar_estado)
		RedLAN.lobby_sincronizado.connect(_refrescar)
		_modo_ui = RedLAN.modo_red
	_refrescar()


func _exit_tree() -> void:
	if RedLAN == null: return
	if RedLAN.estado_red_cambiado.is_connected(_al_cambiar_estado): RedLAN.estado_red_cambiado.disconnect(_al_cambiar_estado)
	if RedLAN.lobby_sincronizado.is_connected(_refrescar): RedLAN.lobby_sincronizado.disconnect(_refrescar)


func _construir_ui() -> void:
	var fila_modo: HBoxContainer = HBoxContainer.new()
	fila_modo.add_theme_constant_override("separation", 6)
	_btn_local = _crear_btn("Local", Vector2(104.0, 48.0), _al_pulsar_local)
	_btn_host = _crear_btn("Crear LAN", Vector2(124.0, 48.0), _al_pulsar_host)
	_btn_cliente = _crear_btn("Unirse LAN", Vector2(128.0, 48.0), _al_pulsar_unirse_modo)
	for b: Button in [_btn_local, _btn_host, _btn_cliente]: fila_modo.add_child(b)
	add_child(fila_modo)

	_box_host = HBoxContainer.new()
	_box_host.add_theme_constant_override("separation", 6)
	_lbl_ip_host = Label.new()
	_lbl_ip_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_ip_host.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_ip_host.custom_minimum_size = Vector2(180.0, 48.0)
	_lbl_ip_host.add_theme_font_size_override("font_size", 14)
	_lbl_ip_host.add_theme_color_override("font_color", TemaMitologico.COLOR_ORO_BRILLANTE)
	_btn_copiar = _crear_btn("Copiar IP", Vector2(114.0, 48.0), _al_copiar_ip)
	_box_host.add_child(_lbl_ip_host); _box_host.add_child(_btn_copiar)
	add_child(_box_host)

	_box_cliente = HBoxContainer.new()
	_box_cliente.add_theme_constant_override("separation", 6)
	_input_ip = LineEdit.new()
	_input_ip.name = "InputIpServidor"
	_input_ip.custom_minimum_size = Vector2(210.0, 48.0)
	_input_ip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input_ip.placeholder_text = "192.168.1.X"
	_input_ip.text = "192.168.1.100"
	_input_ip.add_theme_font_size_override("font_size", 15)
	_btn_conectar = _crear_btn("Conectar", Vector2(124.0, 48.0), _al_pulsar_conectar)
	_box_cliente.add_child(_input_ip); _box_cliente.add_child(_btn_conectar)
	add_child(_box_cliente)

	_lbl_estado = Label.new()
	_lbl_estado.add_theme_font_size_override("font_size", 12)
	_lbl_estado.add_theme_color_override("font_color", Color(0.84, 0.88, 0.78, 1.0))
	_lbl_estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_lbl_estado)


func _crear_btn(texto: String, tam: Vector2, accion: Callable) -> Button:
	var btn: Button = Button.new()
	btn.text = texto; btn.custom_minimum_size = tam; btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 13)
	btn.pressed.connect(accion)
	return btn


func _al_pulsar_local() -> void:
	_modo_ui = 0
	if RedLAN != null: RedLAN.desconectar_lan()
	_refrescar()


func _al_pulsar_host() -> void:
	_modo_ui = 1
	if RedLAN != null: RedLAN.crear_servidor_lan(RedLAN.PUERTO_DEFECTO)
	_refrescar()


func _al_pulsar_unirse_modo() -> void:
	_modo_ui = 2
	if RedLAN != null and RedLAN.modo_red == RedLAN.ModoRed.HOST: RedLAN.desconectar_lan()
	_refrescar()


func _al_pulsar_conectar() -> void:
	if RedLAN == null: return
	if RedLAN.modo_red == RedLAN.ModoRed.CLIENTE:
		RedLAN.desconectar_lan()
	else:
		RedLAN.unirse_servidor_lan(_input_ip.text, RedLAN.PUERTO_DEFECTO)
	_refrescar()


func _al_copiar_ip() -> void:
	if RedLAN == null: return
	var ip_local: String = RedLAN.obtener_ips_locales()[0]
	DisplayServer.clipboard_set(ip_local)
	_lbl_estado.text = "IP copiada al portapapeles: %s" % ip_local


func _al_cambiar_estado(txt: String) -> void:
	if _lbl_estado != null: _lbl_estado.text = txt
	_refrescar()


func _refrescar() -> void:
	if RedLAN == null: return
	var m_red: int = RedLAN.modo_red
	if m_red != RedLAN.ModoRed.LOCAL: _modo_ui = m_red
	_box_host.visible = _modo_ui == 1
	_box_cliente.visible = _modo_ui == 2
	if _box_host.visible:
		_lbl_ip_host.text = "IP Host: %s:%d" % [RedLAN.obtener_ips_locales()[0], RedLAN.PUERTO_DEFECTO]
	if _box_cliente.visible:
		_btn_conectar.text = "Salir" if m_red == RedLAN.ModoRed.CLIENTE else "Conectar"
	_lbl_estado.text = RedLAN.estado_texto
	var botones: Array[Button] = [_btn_local, _btn_host, _btn_cliente]
	for i: int in range(botones.size()):
		var act: bool = i == _modo_ui
		botones[i].add_theme_stylebox_override("normal", TemaMitologico.crear_boton_casilla_aom("hover" if act else "normal"))
		botones[i].add_theme_color_override("font_color", TemaMitologico.COLOR_ORO_BRILLANTE if act else TemaMitologico.COLOR_MARFIL)
	for b_aux: Button in [_btn_copiar, _btn_conectar]:
		b_aux.add_theme_stylebox_override("normal", TemaMitologico.crear_boton_casilla_aom("normal"))
		b_aux.add_theme_color_override("font_color", TemaMitologico.COLOR_MARFIL)
