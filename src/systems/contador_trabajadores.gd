class_name ContadorTrabajadores
extends RefCounted

## Cuenta aldeanos asignados a Comida/Madera/Oro e inactivos, y enfoca la cámara al siguiente ocioso.


static func contar_trabajadores(arbol: SceneTree, equipo_id: int = 0) -> Dictionary:
	var comida: int = 0
	var madera: int = 0
	var oro: int = 0
	var ociosos: Array[Node3D] = []
	if arbol == null:
		return {"comida": 0, "madera": 0, "oro": 0, "ociosos": ociosos}
	for nodo: Node in arbol.get_nodes_in_group(ComponenteSalud.GRUPO_CON_SALUD):
		var aldeano: Aldeano = nodo as Aldeano
		if aldeano == null or not is_instance_valid(aldeano) or aldeano.is_queued_for_deletion():
			continue
		if aldeano.equipo_id != equipo_id:
			continue
		var rec: ComponenteRecolector = aldeano.obtener_componente_recolector()
		if rec != null and rec.obtener_estado() != ComponenteRecolector.Estado.INACTIVO:
			match rec.obtener_tipo_recurso_objetivo():
				ResourceManager.TipoRecurso.COMIDA: comida += 1
				ResourceManager.TipoRecurso.MADERA: madera += 1
				ResourceManager.TipoRecurso.ORO: oro += 1
			continue
		var con: ComponenteConstructor = aldeano.obtener_componente_constructor()
		var ven: ComponenteVenerador = aldeano.obtener_componente_venerador()
		var mov: ComponenteMovimiento3D = aldeano.obtener_componente_movimiento()
		var ocupado: bool = (
			(con != null and con.obtener_estado() != ComponenteConstructor.Estado.INACTIVO)
			or (ven != null and ven.obtener_estado() != ComponenteVenerador.Estado.INACTIVO)
			or (mov != null and mov.esta_en_movimiento())
		)
		if not ocupado:
			ociosos.append(aldeano)
	return {"comida": comida, "madera": madera, "oro": oro, "ociosos": ociosos}


static func enfocar_siguiente_ocioso(arbol: SceneTree, indice_actual: int) -> int:
	if arbol == null:
		return 0
	var conteo: Dictionary = contar_trabajadores(arbol, 0)
	var ociosos: Array[Node3D] = conteo["ociosos"] as Array[Node3D]
	if ociosos.is_empty():
		return 0
	var idx: int = posmod(indice_actual, ociosos.size())
	var elegido: Node3D = ociosos[idx]
	var sel: SistemaSeleccion = arbol.get_first_node_in_group(SistemaSeleccion.GRUPO_SELECCION) as SistemaSeleccion
	if sel != null:
		sel.seleccionar_entidad_unica(elegido)
	elif EventBus != null:
		EventBus.notificar_seleccion_limpiada()
		var comp: ComponenteSeleccionable = BuscadorEntornoRTS.buscar_componente_seleccionable(elegido)
		if comp != null:
			comp.seleccionar()
	var cam: CamaraRTS = arbol.get_first_node_in_group(CamaraRTS.GRUPO_CAMARA_RTS) as CamaraRTS
	if cam != null:
		cam.enfocar_posicion(elegido.global_position)
	return (idx + 1) % ociosos.size()
