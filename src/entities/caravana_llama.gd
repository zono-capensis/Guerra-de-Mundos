class_name CaravanaLlama
extends CharacterBody3D

## Caravana comercial de llamas: viaja entre su Mercado y un Centro Urbano aliado generando Oro por distancia.

enum EstadoRuta { INACTIVO, YENDO_A_CENTRO, VOLVIENDO_A_MERCADO }

@export var equipo_id: int = 0
@export var radio_vision: float = 9.0
@export var datos_unidad: DatosUnidad = null

var mercado_origen: Node3D = null
var centro_destino: Node3D = null

var _estado: EstadoRuta = EstadoRuta.INACTIVO
var _lleva_carga: bool = false
var _distancia_tramo: float = 0.0
var _costo_poblacion: int = 1
var _poblacion_registrada: bool = false
var _mov: ComponenteMovimiento3D = null


func _ready() -> void:
	if datos_unidad == null:
		datos_unidad = load("res://data/units/caravana_llama.tres") as DatosUnidad
	_mov = get_node_or_null("ComponenteMovimiento3D") as ComponenteMovimiento3D
	var salud: ComponenteSalud = get_node_or_null("ComponenteSalud") as ComponenteSalud
	if datos_unidad != null:
		_costo_poblacion = datos_unidad.costo_poblacion
		if salud != null: salud.configurar_salud_maxima(datos_unidad.salud_maxima)
		if _mov != null: _mov.velocidad_movimiento = datos_unidad.velocidad_movimiento
	if not _poblacion_registrada and ResourceManager != null:
		ResourceManager.agregar_poblacion(_costo_poblacion, equipo_id)
		_poblacion_registrada = true
	if salud != null: salud.entidad_muerta.connect(_al_morir)
	_construir_modelo_llama()
	call_deferred("_iniciar_ruta_automatica")


func configurar_datos(datos: DatosUnidad) -> void:
	datos_unidad = datos


func marcar_poblacion_ya_registrada(costo: int) -> void:
	_costo_poblacion = costo; _poblacion_registrada = true


func establecer_mercado_origen(mercado: Node3D) -> void:
	mercado_origen = mercado


func establecer_centro_destino(centro: Node3D) -> void:
	if centro == null or not is_instance_valid(centro) or not (centro is CentroUrbano):
		return
	var eq_c: int = BuscadorEntornoRTS.obtener_equipo(centro)
	if GameState != null and not GameState.son_aliados(equipo_id, eq_c):
		return
	centro_destino = centro
	if not is_instance_valid(mercado_origen):
		mercado_origen = _buscar_mercado_aliado()
	_estado = EstadoRuta.YENDO_A_CENTRO
	_lleva_carga = false
	_navegar_a(centro_destino.global_position)


func _iniciar_ruta_automatica() -> void:
	if not is_instance_valid(mercado_origen):
		mercado_origen = _buscar_mercado_aliado()
	if not is_instance_valid(centro_destino):
		centro_destino = _buscar_centro_aliado_mas_lejano()
	if is_instance_valid(mercado_origen) and is_instance_valid(centro_destino):
		establecer_centro_destino(centro_destino)


func _physics_process(_delta: float) -> void:
	if _mov == null or _estado == EstadoRuta.INACTIVO:
		return
	if _estado == EstadoRuta.YENDO_A_CENTRO:
		if not is_instance_valid(centro_destino) or centro_destino.is_queued_for_deletion():
			centro_destino = _buscar_centro_aliado_mas_lejano()
			if centro_destino == null: _estado = EstadoRuta.INACTIVO; return
			_navegar_a(centro_destino.global_position); return
		if BuscadorEntornoRTS.distancia_horizontal(global_position, centro_destino.global_position) <= 5.2:
			_lleva_carga = true
			if not is_instance_valid(mercado_origen) or mercado_origen.is_queued_for_deletion():
				mercado_origen = _buscar_mercado_aliado()
			if mercado_origen == null: _estado = EstadoRuta.INACTIVO; return
			_distancia_tramo = BuscadorEntornoRTS.distancia_horizontal(mercado_origen.global_position, centro_destino.global_position)
			_estado = EstadoRuta.VOLVIENDO_A_MERCADO
			_navegar_a(mercado_origen.global_position)
	elif _estado == EstadoRuta.VOLVIENDO_A_MERCADO:
		if not is_instance_valid(mercado_origen) or mercado_origen.is_queued_for_deletion():
			mercado_origen = _buscar_mercado_aliado()
			if mercado_origen == null: _estado = EstadoRuta.INACTIVO; return
			_navegar_a(mercado_origen.global_position); return
		if BuscadorEntornoRTS.distancia_horizontal(global_position, mercado_origen.global_position) <= 5.0:
			if _lleva_carga:
				var oro: int = SistemaComercioAoM.calcular_oro_caravana(_distancia_tramo)
				if ResourceManager != null:
					ResourceManager.agregar_recurso(ResourceManager.TipoRecurso.ORO, oro, equipo_id)
				SistemaComercioAoM.mostrar_texto_flotante_oro(get_tree(), mercado_origen.global_position, oro)
				EfectosVisualesRTS.emitir_chispas_oro(get_tree(), global_position + Vector3(0.0, 1.0, 0.0))
				_lleva_carga = false
			if is_instance_valid(centro_destino) and not centro_destino.is_queued_for_deletion():
				_estado = EstadoRuta.YENDO_A_CENTRO
				_navegar_a(centro_destino.global_position)


func _navegar_a(objetivo: Vector3) -> void:
	if _mov != null:
		var mapa: RID = _mov.agente_navegacion.get_navigation_map() if _mov.agente_navegacion != null else RID()
		_mov.establecer_destino(BuscadorEntornoRTS.calcular_punto_perimetro(global_position, objetivo, 4.2, 0, mapa))


func _buscar_mercado_aliado() -> Node3D:
	var mejor: Node3D = null
	var d_min: float = INF
	for nodo: Node in get_tree().get_nodes_in_group(ComponenteSalud.GRUPO_CON_SALUD):
		if nodo is Mercado and not nodo.is_queued_for_deletion() and (nodo as Mercado).equipo_id == equipo_id:
			var d: float = global_position.distance_squared_to((nodo as Node3D).global_position)
			if d < d_min: d_min = d; mejor = nodo as Node3D
	return mejor


func _buscar_centro_aliado_mas_lejano() -> Node3D:
	var ref: Vector3 = mercado_origen.global_position if is_instance_valid(mercado_origen) else global_position
	var mejor: Node3D = null
	var d_max: float = -1.0
	for nodo: Node in get_tree().get_nodes_in_group(CentroUrbano.GRUPO_PUNTO_ENTREGA):
		var c: CentroUrbano = nodo as CentroUrbano
		if c == null or c.is_queued_for_deletion(): continue
		var aliado: bool = GameState.son_aliados(equipo_id, c.equipo_id) if GameState != null else (c.equipo_id == equipo_id)
		if not aliado: continue
		var d: float = ref.distance_squared_to(c.global_position)
		if d > d_max: d_max = d; mejor = c
	return mejor


func _construir_modelo_llama() -> void:
	var r: Node3D = Node3D.new()
	r.name = "VisualUnidad"
	add_child(r)
	var lana: Material = PaletasCulturales.mat(Color(0.92, 0.86, 0.74, 1.0), 0.94)
	var alforja: Material = PaletasCulturales.mat(Color(0.56, 0.36, 0.20, 1.0), 0.92)
	var bando: Material = FabricaTexturasPBR.obtener_material_arquitectura("tela_bando", equipo_id)
	var oro: Material = FabricaTexturasPBR.obtener_material_arquitectura("metal_bronce")
	PaletasCulturales.caja(r, Vector3(0.56, 0.54, 1.24), Vector3(0.0, 0.86, 0.0), lana)
	for lx: float in [-0.18, 0.18]:
		for lz: float in [-0.42, 0.42]:
			PaletasCulturales.cilindro(r, 0.07, 0.055, 0.68, Vector3(lx, 0.34, lz), lana, 6)
	PaletasCulturales.caja(r, Vector3(0.24, 0.82, 0.26), Vector3(0.0, 1.44, 0.48), lana, Vector3(14.0, 0.0, 0.0))
	PaletasCulturales.caja(r, Vector3(0.24, 0.22, 0.42), Vector3(0.0, 1.84, 0.68), lana)
	for sx: float in [-0.08, 0.08]:
		PaletasCulturales.prisma(r, Vector3(0.07, 0.22, 0.07), Vector3(sx, 2.02, 0.54), lana)
	PaletasCulturales.caja(r, Vector3(0.64, 0.34, 0.72), Vector3(0.0, 0.96, -0.02), bando)
	for sx: float in [-0.38, 0.38]:
		PaletasCulturales.caja(r, Vector3(0.24, 0.38, 0.52), Vector3(sx, 0.86, -0.04), alforja)
		PaletasCulturales.caja(r, Vector3(0.26, 0.08, 0.18), Vector3(sx, 1.06, -0.04), oro)
	DecoradorModelosGLB.aplicar_indicador_unidad(r, r, equipo_id, AABB(Vector3(-0.4, 0.0, -0.7), Vector3(0.8, 1.9, 1.4)))
	add_child(ComponenteAnimacionVisual.new())


func _al_morir(_ent: Node3D) -> void:
	if _poblacion_registrada and ResourceManager != null:
		ResourceManager.liberar_poblacion(_costo_poblacion, equipo_id)
		_poblacion_registrada = false
