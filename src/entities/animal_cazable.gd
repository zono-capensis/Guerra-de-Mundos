class_name AnimalCazable
extends CharacterBody3D

## Fauna cazable Low Poly (Ciervo/Jabalí): deambula vivo, huye al golpe, y abatido es nodo de Comida.

const GRUPO_FAUNA: StringName = &"fauna_cazable"

@export_enum("Ciervo", "Jabali") var especie: int = 0
@export var salud_maxima: float = 35.0
@export var radio_deambulacion: float = 6.0
@export var velocidad_deambulacion: float = 1.6
@export var velocidad_huida: float = 2.8

var salud_actual: float = 35.0
var abatido: bool = false

var _punto_origen: Vector3 = Vector3.ZERO
var _destino_actual: Vector3 = Vector3.ZERO
var _espera_deambular: float = 1.5
var _tiempo_huida: float = 0.0
var _dir_huida: Vector3 = Vector3.ZERO
var _visual: Node3D = null


func _ready() -> void:
	add_to_group(GRUPO_FAUNA)
	salud_actual = salud_maxima
	_punto_origen = global_position
	_destino_actual = _punto_origen
	_espera_deambular = randf_range(0.8, 3.0)
	_construir_modelo_low_poly()
	var anim: ComponenteAnimacionVisual = ComponenteAnimacionVisual.new()
	add_child(anim)


func obtener_nombre_especie() -> String:
	return "Jabalí" if especie == 1 else "Ciervo"


func esta_vivo() -> bool:
	return not abatido and salud_actual > 0.0


func recibir_dano_caza(cantidad: float, origen_atacante: Vector3) -> bool:
	if abatido or cantidad <= 0.0:
		return abatido
	salud_actual = maxf(salud_actual - cantidad, 0.0)
	FabricaEfectos.destellar_dano(self)
	FabricaEfectos.emitir_impacto_combate(get_tree(), global_position + Vector3(0.0, 0.7, 0.0), false)
	if salud_actual <= 0.0:
		_abatir()
		return true
	var away: Vector3 = global_position - origen_atacante
	away.y = 0.0
	_dir_huida = away.normalized() if away.length_squared() > 0.01 else Vector3.RIGHT
	_tiempo_huida = 0.75
	return false


func _physics_process(delta: float) -> void:
	if abatido:
		return
	velocity.y = 0.0 if is_on_floor() else (velocity.y - 18.0 * delta)
	if _tiempo_huida > 0.0:
		_tiempo_huida = maxf(_tiempo_huida - delta, 0.0)
		var candidato: Vector3 = global_position + _dir_huida * velocidad_huida * delta
		if Vector2(candidato.x - _punto_origen.x, candidato.z - _punto_origen.z).length() > 11.5:
			_dir_huida = Vector3(_punto_origen.x - global_position.x, 0.0, _punto_origen.z - global_position.z).normalized()
		velocity.x = _dir_huida.x * velocidad_huida
		velocity.z = _dir_huida.z * velocidad_huida
		_rotar_suave(_dir_huida, delta)
		move_and_slide()
		return
	var hacia: Vector3 = Vector3(_destino_actual.x - global_position.x, 0.0, _destino_actual.z - global_position.z)
	if hacia.length() <= 0.45:
		velocity.x = 0.0; velocity.z = 0.0
		_espera_deambular -= delta
		if _espera_deambular <= 0.0:
			_elegir_nuevo_destino()
			_espera_deambular = randf_range(2.2, 4.6)
	else:
		var dir: Vector3 = hacia.normalized()
		velocity.x = dir.x * velocidad_deambulacion
		velocity.z = dir.z * velocidad_deambulacion
		_rotar_suave(dir, delta)
	move_and_slide()


func _elegir_nuevo_destino() -> void:
	var ang: float = randf_range(0.0, TAU)
	var r: float = sqrt(randf()) * radio_deambulacion
	_destino_actual = Vector3(
		clampf(_punto_origen.x + cos(ang) * r, -83.0, 83.0),
		0.0,
		clampf(_punto_origen.z + sin(ang) * r, -83.0, 83.0)
	)


func _rotar_suave(dir: Vector3, delta: float) -> void:
	if dir.length_squared() > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), clampf(8.0 * delta, 0.0, 1.0))


func _abatir() -> void:
	abatido = true
	velocity = Vector3.ZERO
	set_physics_process(false)
	if _visual != null:
		_visual.rotation_degrees.z = 82.0
		_visual.position.y = 0.18
	var comp: ComponenteRecurso = get_node_or_null("ComponenteRecurso") as ComponenteRecurso
	if comp != null:
		comp.establecer_seleccionado(false)


func _construir_modelo_low_poly() -> void:
	_visual = Node3D.new()
	_visual.name = "VisualUnidad"
	add_child(_visual)
	var marfil: Material = PaletasCulturales.mat(Color(0.92, 0.88, 0.76), 0.72)
	if especie == 1:
		var pelo: Material = PaletasCulturales.mat(Color(0.32, 0.22, 0.16), 0.92)
		var hocico: Material = PaletasCulturales.mat(Color(0.56, 0.40, 0.34), 0.88)
		PaletasCulturales.caja(_visual, Vector3(0.58, 0.52, 0.96), Vector3(0.0, 0.52, 0.0), pelo)
		PaletasCulturales.caja(_visual, Vector3(0.42, 0.38, 0.44), Vector3(0.0, 0.56, 0.58), pelo)
		PaletasCulturales.caja(_visual, Vector3(0.26, 0.20, 0.22), Vector3(0.0, 0.48, 0.84), hocico)
		for sx: float in [-0.18, 0.18]:
			for sz: float in [-0.32, 0.32]:
				PaletasCulturales.cilindro(_visual, 0.07, 0.06, 0.36, Vector3(sx, 0.18, sz), pelo, 6)
			PaletasCulturales.cilindro(_visual, 0.02, 0.05, 0.26, Vector3(sx * 0.9, 0.52, 0.86), marfil, 5, Vector3(36.0, 0.0, -sx * 45.0))
	else:
		var ciervo: Material = PaletasCulturales.mat(Color(0.64, 0.44, 0.24), 0.88)
		PaletasCulturales.caja(_visual, Vector3(0.48, 0.48, 1.04), Vector3(0.0, 0.78, 0.0), ciervo)
		for sx: float in [-0.16, 0.16]:
			for sz: float in [-0.36, 0.36]:
				PaletasCulturales.cilindro(_visual, 0.06, 0.05, 0.62, Vector3(sx, 0.31, sz), ciervo, 6)
		PaletasCulturales.caja(_visual, Vector3(0.24, 0.48, 0.28), Vector3(0.0, 1.12, 0.48), ciervo, Vector3(20.0, 0.0, 0.0))
		PaletasCulturales.caja(_visual, Vector3(0.22, 0.22, 0.38), Vector3(0.0, 1.36, 0.66), ciervo)
		PaletasCulturales.caja(_visual, Vector3(0.14, 0.14, 0.18), Vector3(0.0, 0.88, -0.58), marfil)
		for sx: float in [-1.0, 1.0]:
			PaletasCulturales.cilindro(_visual, 0.02, 0.04, 0.46, Vector3(sx * 0.16, 1.62, 0.60), marfil, 5, Vector3(-12.0, 0.0, -sx * 28.0))
			PaletasCulturales.cilindro(_visual, 0.015, 0.03, 0.24, Vector3(sx * 0.28, 1.72, 0.64), marfil, 5, Vector3(16.0, 0.0, -sx * 54.0))
