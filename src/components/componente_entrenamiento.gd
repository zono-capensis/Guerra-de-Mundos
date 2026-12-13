class_name ComponenteEntrenamiento
extends Node

## Gestiona la cola de entrenamiento (máx. 5), recursos, población por equipo y aparición de unidades.

const MAX_COLA: int = 5

signal cola_actualizada(cola: Array[DatosUnidad], progreso_normalizado: float)

@export var unidades_entrenables: Array[DatosUnidad] = []
@export var distancia_aparicion: float = 3.8

var cola: Array[DatosUnidad] = []
var progreso_actual: float = 0.0

var _edificio: Node3D = null
var _contador_apariciones: int = 0


func _ready() -> void:
	_edificio = get_parent() as Node3D
	if CommandBus != null:
		CommandBus.orden_entrenar_emitida.connect(_al_recibir_orden_entrenar)


func _exit_tree() -> void:
	if CommandBus != null and CommandBus.orden_entrenar_emitida.is_connected(_al_recibir_orden_entrenar):
		CommandBus.orden_entrenar_emitida.disconnect(_al_recibir_orden_entrenar)
	var equipo: int = _obtener_equipo()
	if ResourceManager != null and equipo >= 0:
		for datos: DatosUnidad in cola:
			if datos != null:
				ResourceManager.liberar_poblacion(datos.costo_poblacion, equipo)
	cola.clear()


func _physics_process(delta: float) -> void:
	if cola.is_empty():
		progreso_actual = 0.0
		return
	var actual: DatosUnidad = cola[0]
	var factor_qa: float = 15.0 if (_obtener_equipo() == 0 and GameState != null and GameState.modo_prueba) else 1.0
	progreso_actual += delta * factor_qa
	if progreso_actual >= maxf(actual.tiempo_entrenamiento, 0.1):
		progreso_actual = 0.0
		cola.pop_front()
		_generar_unidad(actual)
	cola_actualizada.emit(cola.duplicate(), obtener_progreso_normalizado())


func encolar_unidad(datos: DatosUnidad) -> bool:
	if datos == null or datos.escena_unidad == null or cola.size() >= MAX_COLA:
		return false
	if not unidades_entrenables.has(datos) or ResourceManager == null:
		return false
	var equipo: int = _obtener_equipo()
	var costos: Dictionary = datos.obtener_diccionario_costos()
	if not ResourceManager.hay_espacio_poblacion(datos.costo_poblacion, equipo):
		return false
	if not ResourceManager.gastar_recursos(costos, equipo):
		return false
	ResourceManager.agregar_poblacion(datos.costo_poblacion, equipo)
	cola.append(datos)
	cola_actualizada.emit(cola.duplicate(), obtener_progreso_normalizado())
	return true


func cancelar_ultimo() -> bool:
	if cola.is_empty() or ResourceManager == null:
		return false
	var datos: DatosUnidad = cola.pop_back() as DatosUnidad
	var equipo: int = _obtener_equipo()
	ResourceManager.liberar_poblacion(datos.costo_poblacion, equipo)
	var costos: Dictionary = datos.obtener_diccionario_costos()
	for tipo_var: Variant in costos.keys():
		ResourceManager.agregar_recurso(int(tipo_var), int(costos[tipo_var]), equipo)
	cola_actualizada.emit(cola.duplicate(), obtener_progreso_normalizado())
	return true


func obtener_progreso_normalizado() -> float:
	if cola.is_empty():
		return 0.0
	return clampf(progreso_actual / maxf(cola[0].tiempo_entrenamiento, 0.1), 0.0, 1.0)


func _al_recibir_orden_entrenar(orden: OrdenEntrenar) -> void:
	if orden != null and orden.edificio == _edificio:
		encolar_unidad(orden.datos_unidad)


func _generar_unidad(datos: DatosUnidad) -> void:
	if _edificio == null or datos.escena_unidad == null:
		return
	var unidad: Node3D = datos.escena_unidad.instantiate() as Node3D
	if unidad == null:
		return
	var equipo: int = _obtener_equipo()
	unidad.set("equipo_id", equipo)
	if unidad.has_method("configurar_datos"):
		unidad.call("configurar_datos", datos)
	if unidad.has_method("marcar_poblacion_ya_registrada"):
		unidad.call("marcar_poblacion_ya_registrada", datos.costo_poblacion)
	if unidad.has_method("establecer_mercado_origen"):
		unidad.call("establecer_mercado_origen", _edificio)
	var contenedor: Node = _obtener_contenedor_unidades(equipo)
	if contenedor != null:
		contenedor.add_child(unidad)
		unidad.global_position = _calcular_punto_aparicion()


func _obtener_equipo() -> int:
	return maxi(BuscadorEntornoRTS.obtener_equipo(_edificio), 0)


func _obtener_contenedor_unidades(equipo: int) -> Node:
	var grupo: StringName = &"contenedor_unidades" if equipo == 0 else &"contenedor_enemigos"
	var contenedor_grupo: Node = get_tree().get_first_node_in_group(grupo)
	if contenedor_grupo != null:
		return contenedor_grupo
	if get_tree().current_scene != null:
		return get_tree().current_scene
	return _edificio.get_parent() if _edificio != null else null


func _calcular_punto_aparicion() -> Vector3:
	_contador_apariciones += 1
	var origen_frente: Vector3 = _edificio.global_position + Vector3(0.0, 0.0, distancia_aparicion)
	var mapa: RID = _edificio.get_world_3d().navigation_map if _edificio.get_world_3d() != null else RID()
	return BuscadorEntornoRTS.calcular_punto_perimetro(
		origen_frente, _edificio.global_position, distancia_aparicion, _contador_apariciones, mapa
	)
