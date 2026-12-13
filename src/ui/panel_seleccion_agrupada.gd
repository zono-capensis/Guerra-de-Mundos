class_name PanelSeleccionAgrupada
extends HBoxContainer

## Muestra la selección múltiple agrupada por tipo con icono 3D KayKit y contador; pulsar filtra el grupo.


func _ready() -> void:
	visible = false
	add_theme_constant_override("separation", 6)
	if EventBus != null:
		EventBus.seleccion_actualizada.connect(_al_actualizar_seleccion)
		EventBus.seleccion_limpiada.connect(ocultar)


func _exit_tree() -> void:
	if EventBus == null: return
	if EventBus.seleccion_actualizada.is_connected(_al_actualizar_seleccion):
		EventBus.seleccion_actualizada.disconnect(_al_actualizar_seleccion)
	if EventBus.seleccion_limpiada.is_connected(ocultar):
		EventBus.seleccion_limpiada.disconnect(ocultar)


func ocultar() -> void:
	visible = false
	for h: Node in get_children():
		h.queue_free()


func _al_actualizar_seleccion(entidades: Array[Node3D]) -> void:
	for h: Node in get_children():
		h.queue_free()
	var conteo: Dictionary = {}
	var orden: Array[String] = []
	var ejemplo: Dictionary = {}
	for item: Variant in entidades:
		if not is_instance_valid(item): continue
		var ent: Node3D = item as Node3D
		if ent == null or ent.is_queued_for_deletion(): continue
		var clave: String = CatalogoUIAoM.obtener_clave_tipo_agrupacion(ent)
		if not conteo.has(clave):
			conteo[clave] = 0
			orden.append(clave)
			ejemplo[clave] = ent
		conteo[clave] = int(conteo[clave]) + 1
	if entidades.size() <= 1 or orden.is_empty():
		visible = false
		return
	visible = true
	for clave: String in orden:
		var cant: int = int(conteo[clave])
		var ent_ej: Node3D = ejemplo[clave] as Node3D
		var btn: Button = Button.new()
		btn.name = "Grupo_" + clave
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = ""
		var tex: Texture2D = CatalogoUIAoM.obtener_icono_ui(clave, get_tree())
		TemaMitologico.aplicar_estilo_casilla(btn, tex, Vector2(56.0, 56.0))
		btn.pressed.connect(func() -> void: _filtrar_grupo(clave))
		var nom: String = CatalogoUIAoM.obtener_nombre_entidad(ent_ej)
		CatalogoUIAoM.conectar_tooltip(btn, func() -> void:
			if EventBus != null:
				EventBus.notificar_tooltip_accion({
					"titulo": "%s (%d)" % [nom, cant],
					"descripcion": "Pulsa para conservar seleccionados únicamente estos %d %s." % [cant, nom],
					"costos": {},
					"aviso": "Filtro rápido de selección",
				})
		)
		var badge: Label = Label.new()
		badge.name = "ContadorGrupo"
		badge.text = str(cant)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		badge.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		badge.anchors_preset = Control.PRESET_FULL_RECT
		badge.offset_right = -4.0
		badge.offset_bottom = -2.0
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_font_size_override("font_size", 14)
		badge.add_theme_color_override("font_color", TemaMitologico.COLOR_ORO_BRILLANTE)
		badge.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.02, 1.0))
		badge.add_theme_constant_override("outline_size", 4)
		btn.add_child(badge)
		add_child(btn)


func _filtrar_grupo(clave: String) -> void:
	var sis: SistemaSeleccion = get_tree().get_first_node_in_group(SistemaSeleccion.GRUPO_SELECCION) as SistemaSeleccion
	if sis != null:
		sis.filtrar_por_tipo(clave)
