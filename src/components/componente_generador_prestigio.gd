class_name ComponenteGeneradorPrestigio
extends Node

## Genera Prestigio en Templos/Monumentos según el método de la civilización (aldeanos o pasivo).

@export var prestigio_por_ciclo_por_aldeano: int = 1
@export var tiempo_por_ciclo: float = 2.0
@export var tiempo_por_ciclo_pasivo: float = 4.0
@export var capacidad_maxima_veneradores: int = 4
@export var radio_veneracion: float = 3.8

var _veneradores_activos: Array[Node3D] = []
var _acumulador_tiempo: float = 0.0


func _physics_process(delta: float) -> void:
	var equipo: int = _obtener_equipo()
	var civ: DatosCivilizacion = CivilizacionManager.obtener_civilizacion(equipo) if CivilizacionManager != null else null
	if civ != null and civ.metodo_prestigio == DatosCivilizacion.MetodoPrestigio.MONUMENTO_PASIVO:
		_procesar_pasivo(delta, civ.prestigio_pasivo_ciclo, equipo)
		return
	if civ != null and civ.metodo_prestigio == DatosCivilizacion.MetodoPrestigio.COMBATE_DANO:
		return
	_depurar_veneradores()
	if _veneradores_activos.is_empty():
		_acumulador_tiempo = 0.0
		return
	_acumulador_tiempo += delta
	if _acumulador_tiempo < tiempo_por_ciclo:
		return
	_acumulador_tiempo -= tiempo_por_ciclo
	var generado: int = _veneradores_activos.size() * prestigio_por_ciclo_por_aldeano
	if generado > 0 and ResourceManager != null:
		ResourceManager.agregar_recurso(ResourceManager.TipoRecurso.PRESTIGIO, generado, equipo)


func _procesar_pasivo(delta: float, cantidad_ciclo: int, equipo: int) -> void:
	_acumulador_tiempo += delta
	if _acumulador_tiempo < tiempo_por_ciclo_pasivo:
		return
	_acumulador_tiempo -= tiempo_por_ciclo_pasivo
	if cantidad_ciclo > 0 and ResourceManager != null:
		ResourceManager.agregar_recurso(ResourceManager.TipoRecurso.PRESTIGIO, cantidad_ciclo, equipo)


func tiene_espacio(aldeano: Node3D = null) -> bool:
	_depurar_veneradores()
	if aldeano != null and _veneradores_activos.has(aldeano):
		return true
	return _veneradores_activos.size() < capacidad_maxima_veneradores


func registrar_venerador(aldeano: Node3D) -> bool:
	if aldeano == null or not is_instance_valid(aldeano):
		return false
	_depurar_veneradores()
	if _veneradores_activos.has(aldeano):
		return true
	if _veneradores_activos.size() >= capacidad_maxima_veneradores:
		return false
	_veneradores_activos.append(aldeano)
	return true


func desregistrar_venerador(aldeano: Node3D) -> void:
	if aldeano != null:
		_veneradores_activos.erase(aldeano)


func obtener_cantidad_veneradores() -> int:
	_depurar_veneradores()
	return _veneradores_activos.size()


func obtener_radio_veneracion() -> float:
	return radio_veneracion


func _obtener_equipo() -> int:
	return maxi(BuscadorEntornoRTS.obtener_equipo(get_parent() as Node3D), 0)


func _depurar_veneradores() -> void:
	var validos: Array[Node3D] = []
	for unidad: Node3D in _veneradores_activos:
		if is_instance_valid(unidad):
			validos.append(unidad)
	_veneradores_activos = validos
