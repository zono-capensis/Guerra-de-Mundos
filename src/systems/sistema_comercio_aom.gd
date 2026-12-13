class_name SistemaComercioAoM
extends RefCounted

## Trueque dinámico del Mercado (Comida/Madera <-> Oro), cálculo de oro por Caravana y texto flotante.

const LOTE_INTERCAMBIO: int = 100
const TASA_VENTA_BASE: int = 70
const TASA_VENTA_MIN: int = 25
const PASO_VENTA: int = 3
const TASA_COMPRA_BASE: int = 130
const TASA_COMPRA_MAX: int = 260
const PASO_COMPRA: int = 4
const INTERVALO_RECUPERACION_MS: int = 12000

static var _tasas: Dictionary = {
	"venta_comida": TASA_VENTA_BASE,
	"venta_madera": TASA_VENTA_BASE,
	"compra_comida": TASA_COMPRA_BASE,
	"compra_madera": TASA_COMPRA_BASE,
}
static var _ultimo_tick_ms: int = 0


static func reiniciar_tasas() -> void:
	_tasas["venta_comida"] = TASA_VENTA_BASE
	_tasas["venta_madera"] = TASA_VENTA_BASE
	_tasas["compra_comida"] = TASA_COMPRA_BASE
	_tasas["compra_madera"] = TASA_COMPRA_BASE
	_ultimo_tick_ms = Time.get_ticks_msec()


static func obtener_tasa_venta(tipo_recurso: int) -> int:
	_recuperar_tasas()
	return int(_tasas["venta_comida" if tipo_recurso == ResourceManager.TipoRecurso.COMIDA else "venta_madera"])


static func obtener_tasa_compra(tipo_recurso: int) -> int:
	_recuperar_tasas()
	return int(_tasas["compra_comida" if tipo_recurso == ResourceManager.TipoRecurso.COMIDA else "compra_madera"])


static func vender_recurso(tipo_recurso: int, equipo_id: int = 0) -> int:
	if ResourceManager == null:
		return 0
	if tipo_recurso != ResourceManager.TipoRecurso.COMIDA and tipo_recurso != ResourceManager.TipoRecurso.MADERA:
		return 0
	var tasa: int = obtener_tasa_venta(tipo_recurso)
	if not ResourceManager.gastar_recursos({tipo_recurso: LOTE_INTERCAMBIO}, equipo_id):
		return 0
	ResourceManager.agregar_recurso(ResourceManager.TipoRecurso.ORO, tasa, equipo_id)
	var clave: String = "venta_comida" if tipo_recurso == ResourceManager.TipoRecurso.COMIDA else "venta_madera"
	_tasas[clave] = maxi(int(_tasas[clave]) - PASO_VENTA, TASA_VENTA_MIN)
	_ultimo_tick_ms = Time.get_ticks_msec()
	if equipo_id == 0:
		var ml: SceneTree = Engine.get_main_loop() as SceneTree
		var ga: Node = ml.root.get_node_or_null("GestorAudio") if (ml != null and ml.root != null) else null
		if ga != null and ga.has_method("reproducir_ui"): ga.call("reproducir_ui", "comercio_oro", 0.08)
	return tasa


static func comprar_recurso(tipo_recurso: int, equipo_id: int = 0) -> int:
	if ResourceManager == null:
		return 0
	if tipo_recurso != ResourceManager.TipoRecurso.COMIDA and tipo_recurso != ResourceManager.TipoRecurso.MADERA:
		return 0
	var costo_oro: int = obtener_tasa_compra(tipo_recurso)
	if not ResourceManager.gastar_recursos({ResourceManager.TipoRecurso.ORO: costo_oro}, equipo_id):
		return 0
	ResourceManager.agregar_recurso(tipo_recurso, LOTE_INTERCAMBIO, equipo_id)
	var clave: String = "compra_comida" if tipo_recurso == ResourceManager.TipoRecurso.COMIDA else "compra_madera"
	_tasas[clave] = mini(int(_tasas[clave]) + PASO_COMPRA, TASA_COMPRA_MAX)
	_ultimo_tick_ms = Time.get_ticks_msec()
	if equipo_id == 0:
		var ml: SceneTree = Engine.get_main_loop() as SceneTree
		var ga: Node = ml.root.get_node_or_null("GestorAudio") if (ml != null and ml.root != null) else null
		if ga != null and ga.has_method("reproducir_ui"): ga.call("reproducir_ui", "comercio_oro", 0.08)
	return costo_oro


static func calcular_oro_caravana(distancia: float) -> int:
	return clampi(int(distancia * 0.65), 15, 160)


static func mostrar_texto_flotante_oro(arbol: SceneTree, pos: Vector3, cantidad: int) -> void:
	if arbol == null or arbol.current_scene == null or cantidad <= 0:
		return
	var ga: Node = arbol.root.get_node_or_null("GestorAudio") if arbol.root != null else null
	if ga != null and ga.has_method("reproducir_3d"):
		ga.call("reproducir_3d", "comercio_oro", pos, 0.12)
	var lbl: Label3D = Label3D.new()
	lbl.name = "TextoFlotanteOro"
	lbl.text = "+%d Oro" % cantidad
	lbl.font_size = 44
	lbl.outline_size = 8
	lbl.modulate = Color(1.0, 0.88, 0.24, 1.0)
	lbl.outline_modulate = Color(0.14, 0.08, 0.02, 1.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	arbol.current_scene.add_child(lbl)
	lbl.global_position = pos + Vector3(0.0, 2.6, 0.0)
	var tw: Tween = lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y + 1.8, 1.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 1.35).set_delay(0.35)
	tw.chain().tween_callback(lbl.queue_free)


static func _recuperar_tasas() -> void:
	var ahora: int = Time.get_ticks_msec()
	if _ultimo_tick_ms == 0:
		_ultimo_tick_ms = ahora
		return
	var pasos: int = int((ahora - _ultimo_tick_ms) / INTERVALO_RECUPERACION_MS)
	if pasos <= 0:
		return
	_ultimo_tick_ms += pasos * INTERVALO_RECUPERACION_MS
	for k: String in ["venta_comida", "venta_madera"]:
		_tasas[k] = mini(int(_tasas[k]) + pasos, TASA_VENTA_BASE)
	for k: String in ["compra_comida", "compra_madera"]:
		_tasas[k] = maxi(int(_tasas[k]) - pasos, TASA_COMPRA_BASE)
