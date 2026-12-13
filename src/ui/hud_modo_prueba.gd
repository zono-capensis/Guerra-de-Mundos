class_name HudModoPrueba
extends CanvasLayer

## Barra flotante de Sandbox QA (PC/táctil) en borde superior derecho para probar todo el contenido.

const RUTAS_ENEMIGOS_PRUEBA: Array[String] = [
	"res://src/entities/hoplita.tscn",
	"res://src/entities/caballeria.tscn",
	"res://src/entities/catapulta.tscn",
]

@onready var _boton_qa: Button = $RaizQA/ColumnaQA/BotonQA as Button
@onready var _panel_tools: PanelContainer = $RaizQA/ColumnaQA/PanelHerramientas as PanelContainer
@onready var _boton_recursos: Button = $RaizQA/ColumnaQA/PanelHerramientas/Margen/Lista/BotonRecursosMax as Button
@onready var _boton_edad: Button = $RaizQA/ColumnaQA/PanelHerramientas/Margen/Lista/BotonSubirEdad as Button
@onready var _boton_niebla: Button = $RaizQA/ColumnaQA/PanelHerramientas/Margen/Lista/BotonVerMapa as Button
@onready var _boton_enemigo: Button = $RaizQA/ColumnaQA/PanelHerramientas/Margen/Lista/BotonInvocarEnemigo as Button

var _desplegado: bool = false


func _ready() -> void:
	_desplegado = GameState != null and GameState.modo_prueba
	if _boton_qa != null: _boton_qa.pressed.connect(_al_pulsar_qa)
	if _boton_recursos != null: _boton_recursos.pressed.connect(_al_pulsar_recursos_max)
	if _boton_edad != null: _boton_edad.pressed.connect(_al_pulsar_subir_edad)
	if _boton_niebla != null: _boton_niebla.pressed.connect(_al_pulsar_ver_mapa)
	if _boton_enemigo != null: _boton_enemigo.pressed.connect(_al_pulsar_invocar_enemigo)
	if EventBus != null:
		EventBus.modo_prueba_cambiado.connect(_al_cambiar_modo_prueba)
		EventBus.edad_avanzada.connect(_al_avanzar_edad)
	_refrescar_ui()


func _exit_tree() -> void:
	if EventBus == null: return
	if EventBus.modo_prueba_cambiado.is_connected(_al_cambiar_modo_prueba):
		EventBus.modo_prueba_cambiado.disconnect(_al_cambiar_modo_prueba)
	if EventBus.edad_avanzada.is_connected(_al_avanzar_edad):
		EventBus.edad_avanzada.disconnect(_al_avanzar_edad)


func _al_pulsar_qa() -> void:
	_desplegado = not _desplegado
	if _desplegado and GameState != null and not GameState.modo_prueba:
		GameState.establecer_modo_prueba(true)
	_refrescar_ui()


func _al_pulsar_recursos_max() -> void:
	if GameState != null:
		GameState.establecer_modo_prueba(true)
	elif ResourceManager != null:
		ResourceManager.aplicar_modo_prueba(0)
	_refrescar_ui()


func _al_pulsar_subir_edad() -> void:
	if EdadManager != null and EdadManager.puede_avanzar_edad():
		EdadManager.solicitar_eleccion_patrocinador()
	_refrescar_ui()


func _al_pulsar_ver_mapa() -> void:
	var niebla: SistemaNieblaGuerra = get_tree().get_first_node_in_group(SistemaNieblaGuerra.GRUPO_NIEBLA) as SistemaNieblaGuerra
	if niebla != null:
		niebla.establecer_revelar_todo(not niebla.revelar_todo)
	_refrescar_ui()


func _al_pulsar_invocar_enemigo() -> void:
	var centro: CentroUrbano = AsistenteEspacialIA.buscar_centro_urbano_equipo(get_tree(), 0)
	var base_pos: Vector3 = centro.global_position if centro != null else Vector3.ZERO
	var hacia_centro: Vector3 = Vector3(-base_pos.x, 0.0, -base_pos.z)
	var dir: Vector3 = hacia_centro.normalized() if hacia_centro.length_squared() > 1.0 else Vector3(1.0, 0.0, -1.0).normalized()
	var ancla: Vector3 = base_pos + dir * 18.0
	ancla.x = clampf(ancla.x, -46.0, 46.0)
	ancla.z = clampf(ancla.z, -46.0, 46.0)
	ancla.y = 0.0
	var cont: Node = get_tree().get_first_node_in_group(&"contenedor_enemigos")
	if cont == null: cont = get_tree().current_scene
	if cont == null: return
	var mapa_nav: RID = centro.get_world_3d().navigation_map if (centro != null and centro.get_world_3d() != null) else RID()
	var offsets: Array[Vector3] = [Vector3(-1.8, 0.0, 0.0), Vector3(0.0, 0.0, 0.0), Vector3(1.8, 0.0, 0.0)]
	for i: int in range(RUTAS_ENEMIGOS_PRUEBA.size()):
		var esc: PackedScene = load(RUTAS_ENEMIGOS_PRUEBA[i]) as PackedScene
		var u: Node3D = esc.instantiate() as Node3D if esc != null else null
		if u == null: continue
		u.set("equipo_id", 1)
		cont.add_child(u)
		var cand: Vector3 = ancla + offsets[i]
		var punto: Vector3 = NavigationServer3D.map_get_closest_point(mapa_nav, cand) if mapa_nav.is_valid() else cand
		u.global_position = Vector3(punto.x, 0.0, punto.z)


func _al_cambiar_modo_prueba(activo: bool) -> void:
	if activo: _desplegado = true
	_refrescar_ui()


func _al_avanzar_edad(_edad: int, _nombre: String) -> void:
	_refrescar_ui()


func _refrescar_ui() -> void:
	if _panel_tools != null:
		_panel_tools.visible = _desplegado
	if _boton_qa != null:
		var qa_on: bool = GameState != null and GameState.modo_prueba
		_boton_qa.text = "QA ON" if qa_on else "QA"
	if _boton_edad != null and EdadManager != null:
		_boton_edad.disabled = not EdadManager.puede_avanzar_edad()
		_boton_edad.text = "Subir Edad" if EdadManager.puede_avanzar_edad() else "Edad Máxima"
	if _boton_niebla != null:
		var niebla: SistemaNieblaGuerra = get_tree().get_first_node_in_group(SistemaNieblaGuerra.GRUPO_NIEBLA) as SistemaNieblaGuerra
		var rev: bool = niebla != null and niebla.revelar_todo
		_boton_niebla.text = "Niebla: Visible" if rev else "Ver Mapa (Niebla)"
