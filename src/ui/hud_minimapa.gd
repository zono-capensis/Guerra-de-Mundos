class_name HudMinimapa
extends Control

## Minimapa interactivo (PC/táctil) con Niebla de Guerra, aliados, enemigos visibles, recursos y visor de cámara.

@export var intervalo_actualizacion: float = 0.15
@export var tamano_mapa_por_defecto: Vector2 = Vector2(120.0, 120.0)

const COLOR_ALIADO: Color = Color(0.22, 0.8, 1.0, 1.0)
const COLOR_ENEMIGO: Color = Color(0.96, 0.22, 0.22, 1.0)
const COLOR_ORO: Color = Color(0.96, 0.84, 0.22, 1.0)
const COLOR_COMIDA: Color = Color(0.94, 0.56, 0.24, 1.0)
const COLOR_MADERA: Color = Color(0.22, 0.72, 0.28, 1.0)
const COLOR_VISOR: Color = Color(1.0, 1.0, 1.0, 0.92)

var _acumulador: float = 0.0
var _arrastrando: bool = false
var _imagen_fondo: Image = null
var _textura_fondo: ImageTexture = null
var _bytes_rgba: PackedByteArray = PackedByteArray()
var _lado_textura: int = 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	call_deferred("_refrescar_minimapa")

func _process(delta: float) -> void:
	_acumulador += delta
	if _acumulador < maxf(intervalo_actualizacion, 0.05):
		return
	_acumulador = 0.0
	_refrescar_minimapa()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var boton: InputEventMouseButton = event as InputEventMouseButton
		if boton.button_index == MOUSE_BUTTON_LEFT:
			_arrastrando = boton.pressed
			if boton.pressed: _enfocar_desde_local(boton.position)
			accept_event()
		elif boton.button_index == MOUSE_BUTTON_RIGHT and boton.pressed:
			_despachar_mover_desde_local(boton.position)
			accept_event()
	elif event is InputEventMouseMotion and _arrastrando:
		_enfocar_desde_local((event as InputEventMouseMotion).position)
		accept_event()
	elif event is InputEventScreenTouch:
		var toque: InputEventScreenTouch = event as InputEventScreenTouch
		if toque.index == 0:
			_arrastrando = toque.pressed
			if toque.pressed: _enfocar_desde_local(toque.position)
			accept_event()
	elif event is InputEventScreenDrag:
		var arrastre: InputEventScreenDrag = event as InputEventScreenDrag
		if arrastre.index == 0:
			_enfocar_desde_local(arrastre.position)
			accept_event()

func _draw() -> void:
	var rect_total: Rect2 = Rect2(Vector2.ZERO, size)
	if _textura_fondo != null: draw_texture_rect(_textura_fondo, rect_total, false)
	else: draw_rect(rect_total, Color(0.06, 0.08, 0.09, 1.0))
	var niebla: SistemaNieblaGuerra = _obtener_niebla()
	var tam_mundo: Vector2 = _obtener_tamano_mapa(niebla)
	_dibujar_recursos(niebla, tam_mundo)
	_dibujar_entidades(tam_mundo)
	_dibujar_visor_camara(tam_mundo)
	draw_rect(rect_total, Color(0.76, 0.65, 0.36, 0.65), false, 1.5)

func mundo_a_minimapa(pos_mundo: Vector3, tam_mundo: Vector2) -> Vector2:
	var ux: float = clampf((pos_mundo.x + tam_mundo.x * 0.5) / maxf(tam_mundo.x, 1.0), 0.0, 1.0)
	var uz: float = clampf((pos_mundo.z + tam_mundo.y * 0.5) / maxf(tam_mundo.y, 1.0), 0.0, 1.0)
	return Vector2(ux * size.x, uz * size.y)

func minimapa_a_mundo(pos_local: Vector2) -> Vector3:
	var tam: Vector2 = _obtener_tamano_mapa(_obtener_niebla())
	var ux: float = clampf(pos_local.x / maxf(size.x, 1.0), 0.0, 1.0)
	var uz: float = clampf(pos_local.y / maxf(size.y, 1.0), 0.0, 1.0)
	return Vector3((ux - 0.5) * tam.x, 0.0, (uz - 0.5) * tam.y)

func _refrescar_minimapa() -> void:
	_actualizar_textura_niebla(_obtener_niebla())
	queue_redraw()

func _actualizar_textura_niebla(niebla: SistemaNieblaGuerra) -> void:
	if niebla == null: return
	var celdas: PackedByteArray = niebla.obtener_celdas_niebla()
	var res: int = niebla.resolucion_rejilla
	if celdas.size() != res * res or res <= 0: return
	var paso: int = 2 if res >= 96 else 1
	var lado: int = maxi(res / paso, 1)
	if lado != _lado_textura or _imagen_fondo == null:
		_lado_textura = lado
		_bytes_rgba.resize(lado * lado * 4)
		_imagen_fondo = Image.create(lado, lado, false, Image.FORMAT_RGBA8)
		_textura_fondo = ImageTexture.create_from_image(_imagen_fondo)
	var idx: int = 0
	for y: int in range(lado):
		var fila: int = (y * paso) * res
		for x: int in range(lado):
			var estado: int = celdas[fila + x * paso]
			if estado == SistemaNieblaGuerra.ESTADO_ACTIVA:
				_bytes_rgba[idx] = 94; _bytes_rgba[idx + 1] = 134; _bytes_rgba[idx + 2] = 78
			elif estado > SistemaNieblaGuerra.ESTADO_NO_EXPLORADO:
				_bytes_rgba[idx] = 46; _bytes_rgba[idx + 1] = 58; _bytes_rgba[idx + 2] = 48
			else:
				_bytes_rgba[idx] = 10; _bytes_rgba[idx + 1] = 13; _bytes_rgba[idx + 2] = 16
			_bytes_rgba[idx + 3] = 255
			idx += 4
	_imagen_fondo.set_data(lado, lado, false, Image.FORMAT_RGBA8, _bytes_rgba)
	_textura_fondo.update(_imagen_fondo)

func _dibujar_recursos(niebla: SistemaNieblaGuerra, tam_mundo: Vector2) -> void:
	for nodo: Node in get_tree().get_nodes_in_group(ComponenteRecurso.GRUPO_RECURSO_RECOLECTABLE):
		var rec: Node3D = nodo as Node3D
		if rec == null or not is_instance_valid(rec) or rec.is_queued_for_deletion(): continue
		if niebla != null and not niebla.es_posicion_explorada(rec.global_position): continue
		var comp: ComponenteRecurso = BuscadorEntornoRTS.buscar_componente_recurso(rec)
		var color: Color = COLOR_MADERA
		if comp != null and comp.tipo_recurso == ResourceManager.TipoRecurso.ORO: color = COLOR_ORO
		elif comp != null and comp.tipo_recurso == ResourceManager.TipoRecurso.COMIDA: color = COLOR_COMIDA
		var p: Vector2 = mundo_a_minimapa(rec.global_position, tam_mundo)
		draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), color)

func _dibujar_entidades(tam_mundo: Vector2) -> void:
	var vistos: Dictionary = {}
	for grupo: StringName in [ComponenteSalud.GRUPO_CON_SALUD, EdificioEnConstruccion.GRUPO_EN_CONSTRUCCION]:
		for nodo: Node in get_tree().get_nodes_in_group(grupo):
			var ent: Node3D = nodo as Node3D
			if ent == null or not is_instance_valid(ent) or ent.is_queued_for_deletion() or vistos.has(ent.get_instance_id()):
				continue
			vistos[ent.get_instance_id()] = true
			var eq: int = BuscadorEntornoRTS.obtener_equipo(ent)
			if eq < 0 or (eq > 0 and not ent.visible): continue
			var lado: float = 6.0 if ent is StaticBody3D else 4.0
			var p: Vector2 = mundo_a_minimapa(ent.global_position, tam_mundo)
			draw_rect(Rect2(p - Vector2(lado * 0.5, lado * 0.5), Vector2(lado, lado)), COLOR_ALIADO if eq == 0 else COLOR_ENEMIGO)

func _dibujar_visor_camara(tam_mundo: Vector2) -> void:
	var cam: CamaraRTS = _obtener_camara()
	if cam == null: return
	var esquinas: PackedVector3Array = cam.obtener_esquinas_visor_terreno()
	var pts: PackedVector2Array = PackedVector2Array()
	if esquinas.size() == 4:
		for e: Vector3 in esquinas: pts.append(mundo_a_minimapa(e, tam_mundo))
		pts.append(pts[0])
	else:
		var c: Vector2 = mundo_a_minimapa(cam.obtener_centro_terreno(), tam_mundo)
		pts = PackedVector2Array([c + Vector2(0, -10), c + Vector2(12, 0), c + Vector2(0, 10), c + Vector2(-12, 0), c + Vector2(0, -10)])
	draw_polyline(pts, COLOR_VISOR, 1.6, true)

func _enfocar_desde_local(pos_local: Vector2) -> void:
	var cam: CamaraRTS = _obtener_camara()
	if cam != null:
		cam.enfocar_posicion(minimapa_a_mundo(pos_local))
		queue_redraw()

func _despachar_mover_desde_local(pos_local: Vector2) -> void:
	var sel: SistemaSeleccion = _obtener_seleccion()
	if sel == null or CommandBus == null: return
	var moviles: Array[Node3D] = []
	for u: Node3D in sel.obtener_unidades_seleccionadas():
		if u is CharacterBody3D and BuscadorEntornoRTS.obtener_equipo(u) == 0:
			moviles.append(u)
	if not moviles.is_empty():
		CommandBus.emitir_orden_mover(moviles, minimapa_a_mundo(pos_local))

func _obtener_tamano_mapa(niebla: SistemaNieblaGuerra) -> Vector2:
	return niebla.obtener_tamano_mapa() if niebla != null else tamano_mapa_por_defecto

func _obtener_niebla() -> SistemaNieblaGuerra:
	return get_tree().get_first_node_in_group(SistemaNieblaGuerra.GRUPO_NIEBLA) as SistemaNieblaGuerra

func _obtener_camara() -> CamaraRTS:
	return get_tree().get_first_node_in_group(CamaraRTS.GRUPO_CAMARA_RTS) as CamaraRTS

func _obtener_seleccion() -> SistemaSeleccion:
	return get_tree().get_first_node_in_group(SistemaSeleccion.GRUPO_SELECCION) as SistemaSeleccion
