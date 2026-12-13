class_name PanelRanurasJugadores
extends VBoxContainer

## Configurador táctil de hasta 5 jugadores (Control, Equipo/Bando 1..5 y Civilización).

const NOMBRES_CONTROL: Array[String] = ["Cerrado", "Humano", "IA Fácil", "IA Normal", "IA Difícil"]
const NOMBRES_CIV: Array[String] = ["Griegos", "Egipcios", "Nórdicos"]

var _filas: Array[Dictionary] = []


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	_construir_filas()
	refrescar()


func _construir_filas() -> void:
	_filas.clear()
	for i: int in range(GameState.MAX_JUGADORES):
		var fila: HBoxContainer = HBoxContainer.new()
		fila.add_theme_constant_override("separation", 6)
		var muestra: ColorRect = ColorRect.new()
		muestra.custom_minimum_size = Vector2(18.0, 48.0)
		muestra.color = GameState.obtener_color_jugador(i) if GameState != null else Color.CORNFLOWER_BLUE
		fila.add_child(muestra)
		var lbl: Label = Label.new()
		lbl.custom_minimum_size = Vector2(34.0, 48.0)
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", TemaMitologico.COLOR_ORO_BRILLANTE)
		lbl.text = "J%d" % (i + 1)
		fila.add_child(lbl)

		var btn_ctrl: Button = _crear_boton(Vector2(114.0, 48.0), 13, func() -> void: _ciclar_control(i))
		var btn_eq: Button = _crear_boton(Vector2(76.0, 48.0), 13, func() -> void: _ciclar_bando(i))
		var btn_civ: Button = _crear_boton(Vector2(114.0, 48.0), 13, func() -> void: _ciclar_civ(i))
		if i == 0:
			btn_ctrl.disabled = true
		fila.add_child(btn_ctrl)
		fila.add_child(btn_eq)
		fila.add_child(btn_civ)
		add_child(fila)
		_filas.append({"muestra": muestra, "ctrl": btn_ctrl, "eq": btn_eq, "civ": btn_civ})


func refrescar() -> void:
	if GameState == null:
		return
	var es_cliente: bool = RedLAN != null and RedLAN.modo_red == RedLAN.ModoRed.CLIENTE
	var es_host: bool = RedLAN != null and RedLAN.modo_red == RedLAN.ModoRed.HOST
	var mi_ranura: int = RedLAN.obtener_jugador_local() if RedLAN != null else 0
	for i: int in range(_filas.size()):
		var f: Dictionary = _filas[i]
		var r: Dictionary = GameState.obtener_ranura(i)
		var ctrl: int = int(r["control"])
		var bando: int = int(r["bando"])
		var civ: int = int(r["civ"])
		var cerrado: bool = ctrl == GameState.ControlRanura.CERRADO
		var es_lan: bool = (es_host or es_cliente) and RedLAN.obtener_peer_de_ranura(i) > 1
		var btn_ctrl: Button = f["ctrl"] as Button
		var btn_eq: Button = f["eq"] as Button
		var btn_civ: Button = f["civ"] as Button
		btn_ctrl.text = "Humano LAN" if es_lan else NOMBRES_CONTROL[clampi(ctrl, 0, NOMBRES_CONTROL.size() - 1)]
		btn_ctrl.disabled = i == 0 or es_cliente or es_lan
		btn_eq.text = "Eq %d" % bando if not cerrado else "—"
		btn_civ.text = NOMBRES_CIV[clampi(civ, 0, NOMBRES_CIV.size() - 1)] if not cerrado else "—"
		var bloqueado_cliente: bool = es_cliente and i != mi_ranura
		btn_eq.disabled = cerrado or bloqueado_cliente
		btn_civ.disabled = cerrado or bloqueado_cliente
		(f["muestra"] as ColorRect).modulate.a = 0.45 if cerrado else 1.0
		_estilizar(btn_ctrl, not cerrado)
		_estilizar(btn_eq, not cerrado and bando == GameState.obtener_bando(mi_ranura))
		_estilizar(btn_civ, not cerrado)


func _ciclar_control(indice: int) -> void:
	if indice == 0 or GameState == null:
		return
	if RedLAN != null and RedLAN.modo_red == RedLAN.ModoRed.CLIENTE: return
	var r: Dictionary = GameState.obtener_ranura(indice)
	var orden: Array[int] = [
		GameState.ControlRanura.IA_FACIL,
		GameState.ControlRanura.IA_NORMAL,
		GameState.ControlRanura.IA_DIFICIL,
		GameState.ControlRanura.CERRADO,
	]
	var pos: int = orden.find(int(r["control"]))
	var siguiente: int = orden[(pos + 1) % orden.size()]
	GameState.configurar_ranura(indice, siguiente, int(r["bando"]), int(r["civ"]))
	if RedLAN != null and RedLAN.modo_red == RedLAN.ModoRed.HOST: RedLAN.difundir_lobby_desde_host()
	refrescar()


func _ciclar_bando(indice: int) -> void:
	if GameState == null: return
	var r: Dictionary = GameState.obtener_ranura(indice)
	var sig_bando: int = (int(r["bando"]) % GameState.MAX_JUGADORES) + 1
	if RedLAN != null and RedLAN.modo_red == RedLAN.ModoRed.CLIENTE:
		if indice == RedLAN.obtener_jugador_local(): RedLAN.solicitar_cambio_cliente(sig_bando, int(r["civ"]))
		return
	GameState.configurar_ranura(indice, int(r["control"]), sig_bando, int(r["civ"]))
	if RedLAN != null and RedLAN.modo_red == RedLAN.ModoRed.HOST: RedLAN.difundir_lobby_desde_host()
	refrescar()


func _ciclar_civ(indice: int) -> void:
	if GameState == null: return
	var r: Dictionary = GameState.obtener_ranura(indice)
	var sig_civ: int = (int(r["civ"]) + 1) % NOMBRES_CIV.size()
	if RedLAN != null and RedLAN.modo_red == RedLAN.ModoRed.CLIENTE:
		if indice == RedLAN.obtener_jugador_local(): RedLAN.solicitar_cambio_cliente(int(r["bando"]), sig_civ)
		return
	GameState.configurar_ranura(indice, int(r["control"]), int(r["bando"]), sig_civ)
	if RedLAN != null and RedLAN.modo_red == RedLAN.ModoRed.HOST: RedLAN.difundir_lobby_desde_host()
	refrescar()


func _crear_boton(tam: Vector2, fuente: int, accion: Callable) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = tam
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", fuente)
	btn.pressed.connect(accion)
	return btn


func _estilizar(btn: Button, activo: bool) -> void:
	btn.add_theme_stylebox_override("normal", TemaMitologico.crear_boton_casilla_aom("hover" if activo else "disabled"))
	btn.add_theme_color_override("font_color", TemaMitologico.COLOR_MARFIL if activo else Color(0.55, 0.52, 0.48))
