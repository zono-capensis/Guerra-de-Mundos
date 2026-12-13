class_name ComponenteSalud
extends Node3D

## Gestiona salud, bonificación pasiva de EdadManager, barra visual 3D y muerte limpia.

const GRUPO_CON_SALUD: StringName = &"entidades_con_salud"

signal salud_cambiada(actual: float, maxima: float)
signal entidad_muerta(entidad: Node3D)

@export var salud_maxima: float = 100.0
@export var armadura_estructural: float = -1.0
@export var mostrar_barra_3d: bool = true
@export var altura_barra_3d: float = 2.35

var salud_actual: float = 100.0
var _salud_base: float = 100.0
var _muerto: bool = false
var _barra_fondo: MeshInstance3D = null
var _barra_vida: MeshInstance3D = null
var _material_vida: StandardMaterial3D = null


func _ready() -> void:
	var padre: Node = get_parent()
	if armadura_estructural < 0.0:
		armadura_estructural = 0.60 if padre is StaticBody3D else 0.0
	_salud_base = salud_maxima
	salud_maxima = _salud_base * _obtener_factor_salud()
	salud_actual = salud_maxima
	if padre != null and not padre.is_in_group(GRUPO_CON_SALUD):
		padre.add_to_group(GRUPO_CON_SALUD)
	if EventBus != null:
		EventBus.patrocinador_seleccionado.connect(_al_aplicar_patrocinador)
		EventBus.tecnologia_completada.connect(_al_completar_tecnologia)
	if mostrar_barra_3d:
		_crear_barra_3d()


func _exit_tree() -> void:
	if EventBus == null:
		return
	if EventBus.patrocinador_seleccionado.is_connected(_al_aplicar_patrocinador):
		EventBus.patrocinador_seleccionado.disconnect(_al_aplicar_patrocinador)
	if EventBus.tecnologia_completada.is_connected(_al_completar_tecnologia):
		EventBus.tecnologia_completada.disconnect(_al_completar_tecnologia)


func configurar_salud_maxima(nueva_maxima: float) -> void:
	_salud_base = maxf(nueva_maxima, 1.0)
	salud_maxima = _salud_base * _obtener_factor_salud()
	salud_actual = salud_maxima
	_actualizar_barra_3d()


func recibir_dano(cantidad: float, categoria_atacante: int = -1) -> void:
	if _muerto or cantidad <= 0.0:
		return
	var dano_final: float = cantidad
	var ignora_armadura: bool = categoria_atacante == DatosUnidad.CategoriaUnidad.ASEDIO or categoria_atacante == DatosUnidad.CategoriaUnidad.MITICA
	if armadura_estructural > 0.0 and not ignora_armadura:
		dano_final = maxf(cantidad * (1.0 - clampf(armadura_estructural, 0.0, 0.95)), 1.0)
	salud_actual = maxf(salud_actual - dano_final, 0.0)
	_actualizar_barra_3d()
	salud_cambiada.emit(salud_actual, salud_maxima)
	if salud_actual <= 0.0:
		_morir()


func curar(cantidad: float) -> float:
	if _muerto or cantidad <= 0.0 or salud_actual >= salud_maxima:
		return 0.0
	var antes: float = salud_actual
	salud_actual = minf(salud_actual + cantidad, salud_maxima)
	var curado: float = salud_actual - antes
	if curado > 0.0:
		_actualizar_barra_3d()
		salud_cambiada.emit(salud_actual, salud_maxima)
	return curado


func esta_vivo() -> bool:
	return not _muerto and salud_actual > 0.0


func obtener_porcentaje() -> float:
	return clampf(salud_actual / maxf(salud_maxima, 1.0), 0.0, 1.0)


func _al_aplicar_patrocinador(patrocinador: DatosPatrocinador) -> void:
	if _muerto or patrocinador == null or patrocinador.tipo_bono_pasivo != DatosPatrocinador.TipoBono.SALUD_TROPAS:
		return
	_recalcular_salud_por_mejora()


func _al_completar_tecnologia(datos: DatosTecnologia, equipo_id: int) -> void:
	if _muerto or datos == null or datos.tipo_mejora != DatosTecnologia.TipoMejora.SALUD_TROPAS:
		return
	var padre: Node3D = get_parent() as Node3D
	if padre is CharacterBody3D and BuscadorEntornoRTS.obtener_equipo(padre) == equipo_id:
		_recalcular_salud_por_mejora()


func _recalcular_salud_por_mejora() -> void:
	var nueva_maxima: float = _salud_base * _obtener_factor_salud()
	var incremento: float = maxf(nueva_maxima - salud_maxima, 0.0)
	salud_maxima = nueva_maxima
	salud_actual = minf(salud_actual + incremento, salud_maxima)
	_actualizar_barra_3d()
	salud_cambiada.emit(salud_actual, salud_maxima)


func _obtener_factor_salud() -> float:
	var padre: Node3D = get_parent() as Node3D
	if not (padre is CharacterBody3D):
		return 1.0
	var eq: int = BuscadorEntornoRTS.obtener_equipo(padre)
	if eq < 0:
		return 1.0
	var f_edad: float = EdadManager.multiplicador_salud_tropas if (EdadManager != null and eq == 0) else 1.0
	var f_tec: float = TecnologiaManager.obtener_multiplicador_salud(eq) if TecnologiaManager != null else 1.0
	return f_edad * f_tec


func _morir() -> void:
	_muerto = true
	var padre: Node3D = get_parent() as Node3D
	if padre != null:
		EfectosVisualesRTS.reproducir_caida_muerte(padre)
		entidad_muerta.emit(padre)
		if EventBus != null:
			EventBus.notificar_entidad_muerta(padre)
		if not padre.is_queued_for_deletion():
			padre.queue_free()


func _crear_barra_3d() -> void:
	var fondo_mesh: BoxMesh = BoxMesh.new()
	fondo_mesh.size = Vector3(1.1, 0.1, 0.06)
	var mat_fondo: StandardMaterial3D = StandardMaterial3D.new()
	mat_fondo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_fondo.albedo_color = Color(0.12, 0.12, 0.12, 0.9)
	_barra_fondo = MeshInstance3D.new()
	_barra_fondo.mesh = fondo_mesh
	_barra_fondo.material_override = mat_fondo
	_barra_fondo.position = Vector3(0.0, altura_barra_3d, 0.0)
	_barra_fondo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_barra_fondo.visible = false
	add_child(_barra_fondo)

	var vida_mesh: BoxMesh = BoxMesh.new()
	vida_mesh.size = Vector3(1.06, 0.08, 0.08)
	_material_vida = StandardMaterial3D.new()
	_material_vida.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material_vida.albedo_color = Color(0.2, 0.9, 0.25, 1.0)
	_barra_vida = MeshInstance3D.new()
	_barra_vida.mesh = vida_mesh
	_barra_vida.material_override = _material_vida
	_barra_vida.position = Vector3(0.0, altura_barra_3d, 0.0)
	_barra_vida.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_barra_vida.visible = false
	add_child(_barra_vida)


func _actualizar_barra_3d() -> void:
	if _barra_fondo == null or _barra_vida == null:
		return
	var pct: float = obtener_porcentaje()
	var mostrar: bool = pct < 0.999 and pct > 0.0
	_barra_fondo.visible = mostrar
	_barra_vida.visible = mostrar
	if mostrar:
		_barra_vida.scale.x = maxf(pct, 0.02)
		_barra_vida.position.x = -(1.0 - pct) * 0.53
		if _material_vida != null:
			_material_vida.albedo_color = Color(0.2, 0.9, 0.25, 1.0) if pct > 0.4 else Color(0.92, 0.22, 0.2, 1.0)
