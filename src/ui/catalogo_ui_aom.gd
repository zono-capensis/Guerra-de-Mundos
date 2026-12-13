class_name CatalogoUIAoM
extends RefCounted

## Resuelve claves de icono, nombres visibles, conexión de tooltips y fichas tácticas.


static func conectar_tooltip(boton: Button, al_mostrar: Callable) -> void:
	if boton == null: return
	boton.mouse_entered.connect(al_mostrar)
	boton.button_down.connect(al_mostrar)
	boton.mouse_exited.connect(ocultar_tooltip)


static func ocultar_tooltip() -> void:
	if EventBus != null:
		EventBus.notificar_tooltip_ocultar()


static func obtener_icono_ui(clave: String, arbol: SceneTree = null) -> Texture2D:
	return RenderizadorIconosKayKit.obtener_icono(clave, arbol)


static func obtener_clave_tipo_agrupacion(entidad: Node3D) -> String:
	if entidad == null: return "centro_urbano"
	var datos_u: DatosUnidad = entidad.get("datos_unidad") as DatosUnidad
	if datos_u != null and not datos_u.id_unidad.is_empty():
		return datos_u.id_unidad.to_lower()
	return obtener_clave_icono_entidad(entidad)


static func obtener_clave_icono_entidad(entidad: Node3D) -> String:
	if entidad == null: return "centro_urbano"
	var datos_u: DatosUnidad = entidad.get("datos_unidad") as DatosUnidad
	if datos_u != null: return obtener_clave_icono_unidad(datos_u)
	if entidad is CentroUrbano: return "centro_urbano"
	if entidad is Aldeano: return "aldeano"
	if entidad is Muralla: return "muralla"
	if entidad is PuertaMuralla: return "puerta"
	if entidad is Cuartel: return "cuartel"
	if entidad is Mercado: return "mercado"
	if entidad is CaravanaLlama: return "caravana_llama"
	var nombre: String = entidad.name.to_lower()
	for clave: String in [
		"torre", "establo", "taller_asedio", "templo", "granero", "almacen", "mercado",
		"granja", "casa", "hoplita", "arquero", "caballeria", "catapulta", "caravana_llama",
		"minotauro", "anubita", "valquiria",
	]:
		if nombre.contains(clave):
			return "unidad_mitica" if clave in ["minotauro", "anubita", "valquiria"] else clave
	if nombre.contains("taller"): return "taller_asedio"
	if entidad is UnidadMilitar: return "hoplita"
	return "centro_urbano"


static func obtener_nombre_recurso_nodo(entidad: Node3D, comp: ComponenteRecurso) -> String:
	if entidad is AnimalCazable: return (entidad as AnimalCazable).obtener_nombre_especie()
	if comp == null: return entidad.name if entidad != null else "Recurso"
	match comp.tipo_recurso:
		ResourceManager.TipoRecurso.MADERA: return "Árbol"
		ResourceManager.TipoRecurso.ORO: return "Mina de Oro"
		ResourceManager.TipoRecurso.COMIDA: return "Arbusto de Comida"
		_: return "Recurso"


static func obtener_nombre_entidad(entidad: Node3D) -> String:
	if entidad == null: return ""
	var tabla: Dictionary = {
		"centro_urbano": "Centro Urbano", "casa": "Casa", "granero": "Granero",
		"almacen": "Almacén", "granja": "Granja", "templo": "Templo", "cuartel": "Cuartel", "mercado": "Mercado",
		"establo": "Establo", "taller_asedio": "Taller de Asedio", "muralla": "Muralla",
		"puerta": "Puerta", "torre": "Torre de Vigilancia", "aldeano": "Aldeano",
		"hoplita": "Hoplita", "arquero": "Arquero", "caballeria": "Caballería",
		"catapulta": "Catapulta", "caravana_llama": "Caravana de Llamas", "unidad_mitica": "Unidad Mítica",
	}
	return String(tabla.get(obtener_clave_icono_entidad(entidad), entidad.name))


static func obtener_clave_icono_unidad(datos: DatosUnidad) -> String:
	if datos == null: return "hoplita"
	if datos.categoria == DatosUnidad.CategoriaUnidad.MITICA: return "unidad_mitica"
	var id_u: String = datos.id_unidad.to_lower()
	if id_u in ["aldeano", "hoplita", "arquero", "caballeria", "catapulta", "caravana_llama"]: return id_u
	match datos.categoria:
		DatosUnidad.CategoriaUnidad.ALDEANO: return "aldeano"
		DatosUnidad.CategoriaUnidad.ARQUERO: return "arquero"
		DatosUnidad.CategoriaUnidad.CABALLERIA: return "caballeria"
		DatosUnidad.CategoriaUnidad.ASEDIO: return "catapulta"
		_: return "hoplita"


static func construir_tooltip_unidad(datos: DatosUnidad, cola_llena: bool) -> Dictionary:
	if datos == null: return {}
	var desc: String = "Salud: %d | Daño: %d | Alcance: %.1f m | Pob: %d" % [
		int(round(datos.salud_maxima)), int(round(datos.dano_ataque)), datos.rango_ataque, datos.costo_poblacion
	]
	if datos.mult_contra_caballeria > 1.1: desc += "\nFuerte contra Caballería (x%.1f)." % datos.mult_contra_caballeria
	elif datos.mult_contra_infanteria > 1.1: desc += "\nFuerte contra Infantería (x%.2f)." % datos.mult_contra_infanteria
	elif datos.mult_contra_arqueros > 1.1: desc += "\nFuerte contra Arqueros y Asedio (x%.1f)." % datos.mult_contra_arqueros
	elif datos.mult_contra_edificios > 1.5: desc += "\nDemoledor contra Edificios y Murallas (x%.1f)." % datos.mult_contra_edificios
	var aviso: String = ""
	if cola_llena: aviso = "Cola de entrenamiento llena."
	elif ResourceManager != null and not ResourceManager.hay_espacio_poblacion(datos.costo_poblacion, 0):
		aviso = "Sin espacio de población: construye más Casas."
	return {"titulo": datos.nombre_visible, "descripcion": desc, "costos": datos.obtener_diccionario_costos(), "aviso": aviso}


static func construir_tooltip_edad() -> Dictionary:
	if EdadManager == null or not EdadManager.puede_avanzar_edad():
		return {"titulo": "Edad Máxima", "descripcion": "Edad Heroica alcanzada.", "costos": {}, "aviso": "Completado"}
	var sig: String = EdadManager.obtener_nombre_edad(EdadManager.edad_actual + 1)
	return {
		"titulo": "Avanzar a %s" % sig,
		"descripcion": "Desbloquea Patrocinador, nuevas estructuras y Decreto Táctico.",
		"costos": EdadManager.obtener_costos_siguiente_edad(),
		"aviso": "",
	}


static func construir_tooltip_decreto() -> Dictionary:
	if EdadManager == null or EdadManager.decreto_activo_disponible == null: return {}
	var p: DatosPatrocinador = EdadManager.decreto_activo_disponible
	return {
		"titulo": "Decreto: %s" % p.nombre_decreto,
		"descripcion": p.descripcion_corta,
		"costos": {},
		"aviso": "Un solo uso • Toca el mapa para lanzar",
	}
