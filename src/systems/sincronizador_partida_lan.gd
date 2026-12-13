class_name SincronizadorPartidaLAN
extends Node

## Puente autorizado de órdenes (@rpc) y reconciliación periódica de estado (4 Hz) en partidas LAN.

const GRUPO_SINCRONIZADOR: StringName = &"sincronizador_partida_lan"
const INTERVALO_RECONCILIACION: float = 0.25

static var aplicando_orden_red: bool = false

var _acumulador_sync: float = 0.0
var _secuencia_obra: int = 0
var _ordenes_procesadas: int = 0
var _instantaneas_recibidas: int = 0


func _ready() -> void:
	add_to_group(GRUPO_SINCRONIZADOR)


func _physics_process(delta: float) -> void:
	if RedLAN == null or not RedLAN.esta_en_red() or not RedLAN.es_servidor():
		return
	if multiplayer.multiplayer_peer == null or multiplayer.get_peers().is_empty():
		return
	_acumulador_sync += delta
	if _acumulador_sync < INTERVALO_RECONCILIACION:
		return
	_acumulador_sync = 0.0
	var snap: Dictionary = CatalogoRedLAN.construir_instantanea(get_parent())
	_rpc_aplicar_instantanea.rpc(snap)


static func obtener_activo(arbol: SceneTree) -> SincronizadorPartidaLAN:
	if arbol == null: return null
	return arbol.get_first_node_in_group(GRUPO_SINCRONIZADOR) as SincronizadorPartidaLAN


func enviar_orden(tipo: String, datos: Dictionary) -> void:
	if RedLAN == null or not RedLAN.esta_en_red() or multiplayer.multiplayer_peer == null:
		_ejecutar_orden_local(tipo, datos)
		return
	if multiplayer.is_server():
		_validar_y_replicar(tipo, datos, 1)
	else:
		_rpc_solicitar_orden.rpc_id(1, tipo, datos)


func enviar_colocacion_obra(ruta_datos: String, pos: Vector3, rot_y: float, constructores: Array[Node3D], equipo: int, id_asentamiento: String = "") -> void:
	var datos: Dictionary = {
		"emisor": equipo,
		"ruta_datos": ruta_datos,
		"pos": pos,
		"rot_y": rot_y,
		"unidades": CatalogoRedLAN.extraer_ids_unidades(get_parent(), constructores),
		"asent": id_asentamiento,
	}
	enviar_orden("colocar_obra", datos)


func enviar_comercio(es_venta: bool, tipo_recurso: int, equipo: int) -> void:
	enviar_orden("comercio_mercado", {"emisor": equipo, "es_venta": es_venta, "tipo_rec": tipo_recurso})


func enviar_ruta_caravana(caravana: Node3D, centro: Node3D, equipo: int) -> void:
	enviar_orden("ruta_caravana", {
		"emisor": equipo,
		"caravana": CatalogoRedLAN.obtener_id_entidad(get_parent(), caravana),
		"centro": CatalogoRedLAN.obtener_id_entidad(get_parent(), centro),
	})


@rpc("any_peer", "reliable")
func _rpc_solicitar_orden(tipo: String, datos: Dictionary) -> void:
	if not multiplayer.is_server(): return
	_validar_y_replicar(tipo, datos, multiplayer.get_remote_sender_id())


@rpc("authority", "call_local", "reliable")
func _rpc_ejecutar_orden(tipo: String, datos: Dictionary) -> void:
	_ordenes_procesadas += 1
	_ejecutar_orden_local(tipo, datos)


@rpc("authority", "call_remote", "unreliable_ordered")
func _rpc_aplicar_instantanea(snap: Dictionary) -> void:
	_instantaneas_recibidas += 1
	CatalogoRedLAN.aplicar_instantanea(get_parent(), snap)


func _validar_y_replicar(tipo: String, datos: Dictionary, sender_id: int) -> void:
	var emisor: int = int(datos.get("emisor", 0))
	if sender_id != 1:
		if RedLAN == null or not RedLAN.peers_a_ranura.has(sender_id): return
		if int(RedLAN.peers_a_ranura[sender_id]) != emisor: return
	var copia: Dictionary = datos.duplicate(true)
	if tipo == "colocar_obra":
		_secuencia_obra += 1
		copia["nombre_obra"] = "ObraLAN_%d_%d" % [emisor, _secuencia_obra]
	_rpc_ejecutar_orden.rpc(tipo, copia)


func _ejecutar_orden_local(tipo: String, datos: Dictionary) -> void:
	var raiz: Node = get_parent()
	var emisor: int = int(datos.get("emisor", 0))
	aplicando_orden_red = true
	match tipo:
		"mover":
			var us: Array[Node3D] = CatalogoRedLAN.resolver_unidades(raiz, datos.get("unidades", PackedStringArray()) as PackedStringArray, emisor)
			if not us.is_empty(): CommandBus.emitir_orden_mover(us, datos.get("destino", Vector3.ZERO) as Vector3, emisor)
		"atacar", "recolectar", "construir", "reparar", "asignar_templo":
			var us2: Array[Node3D] = CatalogoRedLAN.resolver_unidades(raiz, datos.get("unidades", PackedStringArray()) as PackedStringArray, emisor)
			var obj: Node3D = CatalogoRedLAN.buscar_entidad(raiz, String(datos.get("objetivo", "")))
			if not us2.is_empty() and obj != null:
				if tipo == "atacar": CommandBus.emitir_orden_atacar(us2, obj, emisor)
				elif tipo == "recolectar": CommandBus.emitir_orden_recolectar(us2, obj, emisor)
				elif tipo == "construir": CommandBus.emitir_orden_construir(us2, obj, emisor)
				elif tipo == "reparar": CommandBus.emitir_orden_reparar(us2, obj, emisor)
				elif tipo == "asignar_templo": CommandBus.emitir_orden_asignar_templo(us2, obj, emisor)
		"entrenar":
			var ed: Node3D = CatalogoRedLAN.buscar_entidad(raiz, String(datos.get("edificio", "")))
			var du: DatosUnidad = load(String(datos.get("ruta_unidad", ""))) as DatosUnidad
			if ed != null and du != null and BuscadorEntornoRTS.obtener_equipo(ed) == emisor:
				CommandBus.emitir_orden_entrenar(ed, du, emisor)
		"colocar_obra":
			_aplicar_colocacion_obra(raiz, datos, emisor)
		"comercio_mercado":
			var tr: int = int(datos.get("tipo_rec", 0))
			if bool(datos.get("es_venta", true)): SistemaComercioAoM.vender_recurso(tr, emisor)
			else: SistemaComercioAoM.comprar_recurso(tr, emisor)
		"ruta_caravana":
			var car: Node3D = CatalogoRedLAN.buscar_entidad(raiz, String(datos.get("caravana", "")))
			var cen: Node3D = CatalogoRedLAN.buscar_entidad(raiz, String(datos.get("centro", "")))
			if car != null and cen != null and BuscadorEntornoRTS.obtener_equipo(car) == emisor:
				car.call("establecer_centro_destino", cen)
		"decreto":
			var pat: DatosPatrocinador = load(String(datos.get("ruta_pat", ""))) as DatosPatrocinador
			if pat != null: CommandBus.emitir_orden_decreto_tactico(pat, datos.get("pos", Vector3.ZERO) as Vector3, emisor)
	aplicando_orden_red = false


func _aplicar_colocacion_obra(raiz: Node, datos: Dictionary, emisor: int) -> void:
	var d_ed: DatosEdificio = load(String(datos.get("ruta_datos", ""))) as DatosEdificio
	if d_ed == null or ResourceManager == null: return
	var costos: Dictionary = CivilizacionManager.obtener_costo_edificio_ajustado(d_ed, emisor) if CivilizacionManager != null else d_ed.obtener_diccionario_costos()
	if not ResourceManager.gastar_recursos(costos, emisor): return
	var asent_id: String = String(datos.get("asent", ""))
	if not asent_id.is_empty():
		var asent: AsentamientoNeutral = CatalogoRedLAN.buscar_entidad(raiz, asent_id) as AsentamientoNeutral
		if asent != null and asent.esta_libre(): asent.liberar_asentamiento()
	var padre: Node = raiz.find_child("Edificios", true, false)
	var ps_obra: PackedScene = load("res://src/entities/edificio_en_construccion.tscn") as PackedScene
	if padre == null or ps_obra == null: return
	var obra: EdificioEnConstruccion = ps_obra.instantiate() as EdificioEnConstruccion
	obra.name = String(datos.get("nombre_obra", "ObraLAN"))
	obra.equipo_id = emisor
	padre.add_child(obra)
	obra.global_position = datos.get("pos", Vector3.ZERO) as Vector3
	obra.rotation.y = float(datos.get("rot_y", 0.0))
	obra.configurar(d_ed, emisor)
	if not d_ed.es_granja_cultivable: InicializadorNavegacion.solicitar_rehorneado_activo(get_tree())
	var cons: Array[Node3D] = CatalogoRedLAN.resolver_unidades(raiz, datos.get("unidades", PackedStringArray()) as PackedStringArray, emisor)
	if not cons.is_empty(): CommandBus.emitir_orden_construir(cons, obra, emisor)
