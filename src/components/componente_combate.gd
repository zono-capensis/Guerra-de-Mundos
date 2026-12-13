class_name ComponenteCombate
extends Node

## Gestiona persecución, combate cuerpo a cuerpo/distancia y defensa automática de torres.

enum Estado { INACTIVO, PERSIGUIENDO, ATACANDO }

@export var dano_ataque: float = 10.0
@export var rango_ataque: float = 2.0
@export var cadencia_ataque: float = 1.2
@export var es_distancia: bool = false
@export var es_estructura_defensiva: bool = false
@export var rango_agro_automatico: float = 8.0
@export var componente_movimiento: ComponenteMovimiento3D

var _cuerpo: Node3D = null
var _datos_unidad: DatosUnidad = null
var _estado: Estado = Estado.INACTIVO
var _objetivo: Node3D = null
var _salud_objetivo: ComponenteSalud = null
var _enfriamiento: float = 0.0
var _temporizador_recalculo: float = 0.0
var _temporizador_agro: float = 0.0

func _ready() -> void:
	_cuerpo = get_parent() as Node3D
	if componente_movimiento == null and _cuerpo != null and not es_estructura_defensiva:
		componente_movimiento = _cuerpo.get_node_or_null("ComponenteMovimiento3D") as ComponenteMovimiento3D
	if CommandBus != null:
		CommandBus.orden_atacar_emitida.connect(_al_recibir_orden_atacar)
		if not es_estructura_defensiva:
			for s: Signal in [CommandBus.orden_mover_emitida, CommandBus.orden_recolectar_emitida, CommandBus.orden_construir_emitida, CommandBus.orden_reparar_emitida, CommandBus.orden_asignar_templo_emitida]:
				s.connect(_al_cancelar_por_otra_orden)

func _exit_tree() -> void:
	if CommandBus == null: return
	if CommandBus.orden_atacar_emitida.is_connected(_al_recibir_orden_atacar):
		CommandBus.orden_atacar_emitida.disconnect(_al_recibir_orden_atacar)
	for s: Signal in [CommandBus.orden_mover_emitida, CommandBus.orden_recolectar_emitida, CommandBus.orden_construir_emitida, CommandBus.orden_reparar_emitida, CommandBus.orden_asignar_templo_emitida]:
		if s.is_connected(_al_cancelar_por_otra_orden): s.disconnect(_al_cancelar_por_otra_orden)

func configurar_desde_datos(datos: DatosUnidad) -> void:
	if datos == null: return
	_datos_unidad = datos
	dano_ataque = datos.dano_ataque
	rango_ataque = datos.rango_ataque
	cadencia_ataque = datos.cadencia_ataque
	es_distancia = datos.es_distancia

func obtener_estado() -> Estado: return _estado
func obtener_objetivo_actual() -> Node3D: return _objetivo

func _physics_process(delta: float) -> void:
	if _cuerpo == null or (not es_estructura_defensiva and componente_movimiento == null): return
	if _enfriamiento > 0.0: _enfriamiento = maxf(_enfriamiento - delta, 0.0)
	match _estado:
		Estado.INACTIVO: _buscar_enemigo_automatico(delta)
		Estado.PERSIGUIENDO: _procesar_persecucion(delta)
		Estado.ATACANDO: _procesar_ataque(delta)

func _al_recibir_orden_atacar(orden: OrdenAtacar) -> void:
	if orden == null or _cuerpo == null or not orden.unidades.has(_cuerpo): return
	_asignar_objetivo(orden.objetivo)

func _al_cancelar_por_otra_orden(orden: Resource) -> void:
	var unidades: Array = orden.get("unidades") as Array if orden != null else []
	if _cuerpo != null and unidades.has(_cuerpo): _limpiar_combate()

func _asignar_objetivo(objetivo: Node3D) -> void:
	if not is_instance_valid(objetivo) or objetivo == _cuerpo: return
	var eq_obj: int = BuscadorEntornoRTS.obtener_equipo(objetivo)
	var eq_mio: int = BuscadorEntornoRTS.obtener_equipo(_cuerpo)
	if (GameState != null and GameState.son_aliados(eq_obj, eq_mio)) or (GameState == null and eq_obj == eq_mio): return
	var salud: ComponenteSalud = BuscadorEntornoRTS.buscar_componente_salud(objetivo)
	if salud == null or not salud.esta_vivo(): return
	if es_estructura_defensiva:
		if BuscadorEntornoRTS.distancia_horizontal(_cuerpo.global_position, objetivo.global_position) > _rango_efectivo(objetivo):
			return
		_objetivo = objetivo; _salud_objetivo = salud; _estado = Estado.ATACANDO
		return
	_objetivo = objetivo; _salud_objetivo = salud
	_estado = Estado.PERSIGUIENDO; _temporizador_recalculo = 0.0

func _buscar_enemigo_automatico(delta: float) -> void:
	if not es_estructura_defensiva:
		var comp_con: ComponenteConstructor = BuscadorEntornoRTS.buscar_componente_constructor(_cuerpo)
		if rango_agro_automatico <= 0.0 or componente_movimiento.esta_en_movimiento() or (comp_con != null and comp_con.obtener_estado() != ComponenteConstructor.Estado.INACTIVO):
			return
	_temporizador_agro += delta
	if _temporizador_agro < 0.35: return
	_temporizador_agro = 0.0
	var mi_equipo: int = BuscadorEntornoRTS.obtener_equipo(_cuerpo)
	var radio: float = rango_ataque if es_estructura_defensiva else maxf(rango_agro_automatico, rango_ataque)
	var enemigo: Node3D = BuscadorEntornoRTS.buscar_enemigo_cercano(get_tree(), _cuerpo.global_position, mi_equipo, radio)
	if enemigo != null: _asignar_objetivo(enemigo)

func _procesar_persecucion(delta: float) -> void:
	if es_estructura_defensiva: _limpiar_combate(); return
	if not _es_objetivo_valido():
		_limpiar_combate(); componente_movimiento.detener(); return
	if BuscadorEntornoRTS.distancia_horizontal(_cuerpo.global_position, _objetivo.global_position) <= _rango_efectivo(_objetivo):
		componente_movimiento.detener(); _estado = Estado.ATACANDO; return
	_temporizador_recalculo -= delta
	if _temporizador_recalculo <= 0.0:
		_temporizador_recalculo = 0.25
		componente_movimiento.establecer_destino(_objetivo.global_position)

func _procesar_ataque(delta: float) -> void:
	if not _es_objetivo_valido(): _limpiar_combate(); return
	var dist: float = BuscadorEntornoRTS.distancia_horizontal(_cuerpo.global_position, _objetivo.global_position)
	if dist > _rango_efectivo(_objetivo) + 0.6:
		if es_estructura_defensiva: _limpiar_combate()
		else: _estado = Estado.PERSIGUIENDO; _temporizador_recalculo = 0.0
		return
	if not es_estructura_defensiva:
		BuscadorEntornoRTS.rotar_hacia_objetivo(_cuerpo, _objetivo.global_position, delta)
	if _enfriamiento <= 0.0:
		_enfriamiento = cadencia_ataque
		_ejecutar_golpe()

func _ejecutar_golpe() -> void:
	var dano_efectivo: float = obtener_dano_efectivo(_objetivo)
	var eq: int = maxi(BuscadorEntornoRTS.obtener_equipo(_cuerpo), 0)
	var eq_obj: int = maxi(BuscadorEntornoRTS.obtener_equipo(_objetivo), 0)
	var cat: int = _datos_unidad.categoria if _datos_unidad != null else -1
	if GestorAudio != null:
		var involucra_aliado: bool = (GameState != null and (GameState.son_aliados(eq, 0) or GameState.son_aliados(eq_obj, 0))) or eq == 0 or eq_obj == 0
		if involucra_aliado: GestorAudio.notificar_combate_activo(_cuerpo.global_position)
		var es_mit: bool = _datos_unidad != null and (bool(_datos_unidad.get("es_mitica")) or _datos_unidad.categoria == DatosUnidad.CategoriaUnidad.MITICA or _datos_unidad.id_unidad in ["minotauro", "anubita", "valquiria"])
		if es_mit: GestorAudio.reproducir_3d("rugido_mitico", _cuerpo.global_position, 0.15)
	if es_distancia or es_estructura_defensiva:
		var flecha: ProyectilFlecha = ProyectilFlecha.new()
		var contenedor: Node = get_tree().current_scene if get_tree().current_scene != null else _cuerpo.get_parent()
		if contenedor != null:
			contenedor.add_child(flecha)
			var altura: float = 4.3 if es_estructura_defensiva else 1.5
			var es_piedra: bool = _datos_unidad != null and _datos_unidad.proyectil_piedra
			flecha.configurar(_cuerpo.global_position + Vector3(0.0, altura, 0.0), _objetivo, dano_efectivo, eq, 22.0, es_piedra, cat)
	elif _salud_objetivo != null and _salud_objetivo.esta_vivo():
		_salud_objetivo.recibir_dano(dano_efectivo, cat)
		FabricaEfectos.emitir_impacto_combate(get_tree(), _objetivo.global_position + Vector3(0.0, 1.1, 0.0), false)
		if _objetivo is StaticBody3D and GestorAudio != null:
			GestorAudio.reproducir_3d("impacto_edificio", _objetivo.global_position, 0.14)
		FabricaEfectos.destellar_dano(_objetivo)
		if CivilizacionManager != null: CivilizacionManager.otorgar_prestigio_combate(eq, not _salud_objetivo.esta_vivo())

func obtener_dano_efectivo(objetivo: Node3D = null) -> float:
	var eq: int = maxi(BuscadorEntornoRTS.obtener_equipo(_cuerpo), 0)
	if es_estructura_defensiva:
		var f_def: float = TecnologiaManager.obtener_multiplicador_dano_defensas(eq) if TecnologiaManager != null else 1.0
		return dano_ataque * f_def
	var f_edad: float = EdadManager.multiplicador_dano_tropas if (EdadManager != null and eq == 0) else 1.0
	var f_tec: float = TecnologiaManager.obtener_multiplicador_dano(eq) if TecnologiaManager != null else 1.0
	var f_tactico: float = _datos_unidad.obtener_multiplicador_contra(objetivo) if (_datos_unidad != null and objetivo != null) else 1.0
	return dano_ataque * f_edad * f_tec * f_tactico

func _rango_efectivo(obj: Node3D) -> float:
	return rango_ataque + (2.0 if obj is StaticBody3D else 0.0)

func _es_objetivo_valido() -> bool:
	return is_instance_valid(_objetivo) and not _objetivo.is_queued_for_deletion() and is_instance_valid(_salud_objetivo) and _salud_objetivo.esta_vivo()

func _limpiar_combate() -> void:
	_estado = Estado.INACTIVO; _objetivo = null; _salud_objetivo = null
