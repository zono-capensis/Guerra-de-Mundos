class_name TacticaIA
extends RefCounted

## Perfiles de dificultad (Fácil/Normal/Difícil), análisis de contra-unidades y unidad mítica rival.


static func obtener_perfil(dificultad: int) -> Dictionary:
	if dificultad == GameState.DificultadIA.FACIL:
		return {
			"intervalo": 4.5,
			"max_aldeanos": 6,
			"oleada": 4,
			"max_torres": 0,
			"usa_asedio": false,
			"usa_miticas": false,
			"usa_contra": false,
			"economia_avanzada": false,
			"t_clasica": 260.0,
			"t_heroica": 9999.0,
		}
	if dificultad == GameState.DificultadIA.DIFICIL:
		return {
			"intervalo": 1.2,
			"max_aldeanos": 20,
			"oleada": 8,
			"max_torres": 2,
			"usa_asedio": true,
			"usa_miticas": true,
			"usa_contra": true,
			"economia_avanzada": true,
			"t_clasica": 80.0,
			"t_heroica": 170.0,
		}
	return {
		"intervalo": 2.5,
		"max_aldeanos": 14,
		"oleada": 6,
		"max_torres": 1,
		"usa_asedio": true,
		"usa_miticas": false,
		"usa_contra": false,
		"economia_avanzada": true,
		"t_clasica": 140.0,
		"t_heroica": 280.0,
	}


static func elegir_contra_unidad(
	arbol: SceneTree,
	datos_hoplita: DatosUnidad,
	datos_arquero: DatosUnidad,
	datos_caballeria: DatosUnidad
) -> DatosUnidad:
	if arbol == null:
		return datos_hoplita
	var inf: int = 0
	var arq: int = 0
	var cab: int = 0
	for nodo: Node in arbol.get_nodes_in_group(ComponenteSalud.GRUPO_CON_SALUD):
		var u: UnidadMilitar = nodo as UnidadMilitar
		if u == null or u.is_queued_for_deletion() or u.equipo_id != 0 or u.datos_unidad == null:
			continue
		match u.datos_unidad.categoria:
			DatosUnidad.CategoriaUnidad.CABALLERIA: cab += 1
			DatosUnidad.CategoriaUnidad.ARQUERO: arq += 1
			DatosUnidad.CategoriaUnidad.INFANTERIA: inf += 1
	if cab >= arq and cab >= inf and cab > 0:
		return datos_hoplita
	if arq >= inf and arq > 0 and datos_caballeria != null:
		return datos_caballeria
	if inf > 0 and datos_arquero != null:
		return datos_arquero
	return datos_hoplita


static func obtener_unidad_mitica_equipo(equipo_id: int) -> DatosUnidad:
	var civ_idx: int = PaletasCulturales.obtener_indice_civilizacion(equipo_id)
	var ruta: String = "res://data/units/minotauro.tres"
	if civ_idx == PaletasCulturales.CIV_EGIPCIOS:
		ruta = "res://data/units/anubita.tres"
	elif civ_idx == PaletasCulturales.CIV_NORDICOS:
		ruta = "res://data/units/valquiria.tres"
	return load(ruta) as DatosUnidad


static func buscar_templo_equipo(arbol: SceneTree, equipo_id: int) -> TemploGriego:
	if arbol == null: return null
	for nodo: Node in arbol.get_nodes_in_group(ComponenteSalud.GRUPO_CON_SALUD):
		var t: TemploGriego = nodo as TemploGriego
		if t != null and not t.is_queued_for_deletion() and t.equipo_id == equipo_id:
			return t
	return null


static func tiene_almacen_equipo(arbol: SceneTree, equipo_id: int) -> bool:
	if arbol == null: return false
	for nodo: Node in arbol.get_nodes_in_group(ComponentePuntoEntrega.GRUPO_PUNTO_ENTREGA):
		var n3: Node3D = nodo as Node3D
		if n3 != null and BuscadorEntornoRTS.obtener_equipo(n3) == equipo_id and n3.name.to_lower().contains("almacen"):
			return true
	return false
