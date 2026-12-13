class_name ComponenteAnimacionVisual
extends Node

## Anima tropas y animales proceduralmente (caminar, atacar, trabajar) o dirige un AnimationPlayer de .glb.

const NOMBRE_NODO: String = "ComponenteAnimacionVisual"

var _cuerpo: CharacterBody3D = null
var _visual: Node3D = null
var _anim_player: AnimationPlayer = null
var _comp_mov: ComponenteMovimiento3D = null
var _comp_combate: ComponenteCombate = null
var _comp_recolector: ComponenteRecolector = null
var _comp_constructor: ComponenteConstructor = null
var _fase: float = 0.0
var _estado: String = "Idle"
var _es_catapulta: bool = false
var _es_caballeria: bool = false


func _ready() -> void:
	name = NOMBRE_NODO
	_cuerpo = get_parent() as CharacterBody3D
	_fase = randf_range(0.0, TAU)
	if _cuerpo == null:
		set_process(false)
		return
	_comp_mov = _cuerpo.get_node_or_null("ComponenteMovimiento3D") as ComponenteMovimiento3D
	_comp_combate = _cuerpo.get_node_or_null("ComponenteCombate") as ComponenteCombate
	_comp_recolector = _cuerpo.get_node_or_null("ComponenteRecolector") as ComponenteRecolector
	_comp_constructor = _cuerpo.get_node_or_null("ComponenteConstructor") as ComponenteConstructor
	var clave: String = ConstructorVisualUnidades.detectar_tipo_unidad(_cuerpo)
	_es_catapulta = clave == "catapulta"
	_es_caballeria = clave == "caballeria"
	actualizar_visual(_cuerpo.get_node_or_null("VisualUnidad") as Node3D)


func actualizar_visual(nuevo_visual: Node3D) -> void:
	_visual = nuevo_visual
	_anim_player = null
	if _visual != null:
		if _visual.has_meta("animation_player_glb"):
			var ap: Variant = _visual.get_meta("animation_player_glb")
			if ap is AnimationPlayer:
				_anim_player = ap as AnimationPlayer
		else:
			_anim_player = _visual.find_child("AnimationPlayer", true, false) as AnimationPlayer


func obtener_estado_animacion() -> String:
	return _estado


func _process(delta: float) -> void:
	if not is_instance_valid(_cuerpo) or not is_instance_valid(_visual):
		return
	if _cuerpo is AnimalCazable and (_cuerpo as AnimalCazable).abatido:
		_estado = "Dead"
		return
	_fase += delta
	_estado = _determinar_estado()
	if _anim_player != null and is_instance_valid(_anim_player):
		_reproducir_clip_glb(_estado)
		return
	_aplicar_animacion_procedural(delta)


func _determinar_estado() -> String:
	if _comp_combate != null and _comp_combate.obtener_estado() == ComponenteCombate.Estado.ATACANDO:
		return "Attack"
	if _comp_recolector != null and _comp_recolector.obtener_estado() == ComponenteRecolector.Estado.RECOLECTANDO:
		return "Work"
	if _comp_constructor != null:
		var ec: ComponenteConstructor.Estado = _comp_constructor.obtener_estado()
		if ec == ComponenteConstructor.Estado.CONSTRUYENDO or ec == ComponenteConstructor.Estado.REPARANDO:
			return "Work"
	if _comp_mov != null and _comp_mov.esta_en_movimiento():
		return "Walk"
	var vel_h: float = Vector2(_cuerpo.velocity.x, _cuerpo.velocity.z).length()
	if vel_h > 0.25:
		return "Walk"
	return "Idle"


func _reproducir_clip_glb(estado: String) -> void:
	var candidatos: PackedStringArray = PackedStringArray()
	match estado:
		"Walk":
			candidatos = PackedStringArray(["Walk", "Running_A", "Walking_A", "Walking_B"]) if not _es_aldeano() else PackedStringArray(["Walk", "Walking_A", "Running_A"])
		"Attack":
			candidatos = PackedStringArray(["Attack", "1H_Melee_Attack_Chop", "2H_Ranged_Shoot", "Throw", "Use_Item"])
		"Work":
			candidatos = PackedStringArray(["Work", "Interact", "Use_Item", "PickUp"])
		"Dead":
			candidatos = PackedStringArray(["Death_A", "Death_B"])
		_:
			candidatos = PackedStringArray(["Idle", "Idle_A", "Idle_B"])
	var elegido: String = ""
	for c: String in candidatos:
		if _anim_player.has_animation(c):
			elegido = c
			break
	if not elegido.is_empty() and _anim_player.current_animation != elegido:
		_anim_player.play(elegido, 0.14)


func _es_aldeano() -> bool:
	return _cuerpo is Aldeano


func _aplicar_animacion_procedural(delta: float) -> void:
	var peso: float = clampf(12.0 * delta, 0.0, 1.0)
	var target_pos_y: float = 0.0
	var target_rot: Vector3 = Vector3.ZERO
	var target_scale: Vector3 = Vector3.ONE
	match _estado:
		"Walk":
			var freq: float = 12.5 if _es_caballeria else (6.0 if _es_catapulta else 10.0)
			var amp_y: float = 0.14 if _es_caballeria else (0.03 if _es_catapulta else 0.08)
			var amp_z: float = 0.05 if _es_caballeria else (0.025 if _es_catapulta else 0.075)
			var s: float = sin(_fase * freq)
			target_pos_y = absf(s) * amp_y
			target_rot = Vector3(0.06 if not _es_catapulta else s * 0.02, 0.0, s * amp_z)
		"Attack":
			var pulso: float = pow(maxf(sin(_fase * 6.2), 0.0), 2.0)
			target_pos_y = pulso * 0.06
			target_rot = Vector3(pulso * (0.20 if _es_catapulta else 0.34), sin(_fase * 6.2) * 0.10, 0.0)
			target_scale = Vector3(1.0, 1.0 + pulso * 0.04, 1.0)
		"Work":
			var golpe: float = maxf(sin(_fase * 6.8), -0.35)
			target_pos_y = maxf(-golpe, 0.0) * 0.04
			target_rot = Vector3(0.12 + golpe * 0.28, 0.0, sin(_fase * 3.4) * 0.04)
		_:
			var resp: float = sin(_fase * 2.2) * 0.015
			target_scale = Vector3(1.0, 1.0 + resp, 1.0)
	_visual.position.y = lerpf(_visual.position.y, target_pos_y, peso)
	_visual.rotation = _visual.rotation.lerp(target_rot, peso)
	_visual.scale = _visual.scale.lerp(target_scale, peso)
