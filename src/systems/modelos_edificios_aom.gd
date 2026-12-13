class_name ModelosEdificiosAoM
extends RefCounted

## Construye las siluetas arquitectónicas diferenciadas para cada uno de los 12 edificios.


static func construir(tipo: String, raiz: Node3D, p: Dictionary) -> void:
	var civ: int = int(p["civ"])
	match tipo:
		"centro_urbano": _centro_urbano(raiz, p, civ)
		"casa": _casa(raiz, p, civ)
		"granero": _granero(raiz, p, civ)
		"almacen": _almacen(raiz, p, civ)
		"granja": _granja(raiz, p)
		"templo": _templo(raiz, p, civ)
		"cuartel": _cuartel(raiz, p, civ)
		"establo": _establo(raiz, p, civ)
		"taller_asedio": _taller_asedio(raiz, p, civ)
		"muralla": _muralla(raiz, p, civ)
		"puerta": _puerta(raiz, p, civ)
		"torre": _torre(raiz, p, civ)
		_: _casa(raiz, p, civ)


static func _centro_urbano(r: Node3D, p: Dictionary, civ: int) -> void:
	PaletasCulturales.caja(r, Vector3(6.2, 0.45, 5.6), Vector3(0.0, 0.22, 0.0), p["piedra"])
	PaletasCulturales.caja(r, Vector3(4.8, 2.3, 3.6), Vector3(0.0, 1.55, -0.45), p["muro"])
	PaletasCulturales.caja(r, Vector3(1.1, 1.5, 0.16), Vector3(0.0, 1.15, 1.38), p["madera"])
	_techo_cultural(r, Vector3(5.3, 1.45, 4.1), Vector3(0.0, 3.35, -0.45), p, civ)
	for x: float in [-2.0, -0.7, 0.7, 2.0]:
		if civ == PaletasCulturales.CIV_EGIPCIOS:
			PaletasCulturales.cilindro(r, 0.22, 0.30, 2.3, Vector3(x, 1.55, 1.8), p["piedra"], 6)
		else:
			PaletasCulturales.cilindro(r, 0.18, 0.22, 2.3, Vector3(x, 1.55, 1.8), p["muro"], 8)
	PaletasCulturales.caja(r, Vector3(4.8, 0.32, 1.1), Vector3(0.0, 2.78, 1.65), p["piedra"])
	PaletasCulturales.cilindro(r, 0.36, 0.24, 0.65, Vector3(0.0, 0.75, 2.25), p["piedra"], 8)
	PaletasCulturales.esfera(r, 0.26, 0.42, Vector3(0.0, 1.18, 2.25), p["brillo"], 6)
	_estandarte(r, Vector3(2.45, 0.45, 2.1), 4.2, p)
	_decoracion_cultural(r, Vector3(2.5, 0.0, -1.6), p, civ)


static func _casa(r: Node3D, p: Dictionary, civ: int) -> void:
	PaletasCulturales.caja(r, Vector3(3.1, 0.28, 3.1), Vector3(0.0, 0.14, 0.0), p["piedra"])
	PaletasCulturales.caja(r, Vector3(2.7, 1.65, 2.6), Vector3(0.0, 1.1, 0.0), p["muro"])
	_techo_cultural(r, Vector3(3.1, 1.15, 3.0), Vector3(0.0, 2.42, 0.0), p, civ)
	PaletasCulturales.caja(r, Vector3(0.68, 1.1, 0.14), Vector3(0.0, 0.82, 1.32), p["madera"])
	PaletasCulturales.caja(r, Vector3(0.48, 0.44, 0.12), Vector3(0.82, 1.25, 1.32), p["brillo"])
	PaletasCulturales.caja(r, Vector3(0.48, 0.44, 0.12), Vector3(-0.82, 1.25, 1.32), p["brillo"])
	if civ == PaletasCulturales.CIV_NORDICOS:
		PaletasCulturales.cilindro(r, 0.34, 0.34, 0.1, Vector3(-1.38, 1.1, 0.0), p["bando"], 8, Vector3(0.0, 0.0, 90.0))


static func _granero(r: Node3D, p: Dictionary, civ: int) -> void:
	PaletasCulturales.caja(r, Vector3(3.8, 0.28, 3.4), Vector3(0.0, 0.14, 0.0), p["piedra"])
	PaletasCulturales.cilindro(r, 1.05, 1.15, 2.4, Vector3(-0.65, 1.45, -0.1), p["muro"], 10)
	PaletasCulturales.esfera(r, 1.1, 1.1, Vector3(-0.65, 2.68, -0.1), p["techo"], 10)
	PaletasCulturales.caja(r, Vector3(1.5, 1.4, 2.1), Vector3(1.0, 0.95, 0.0), p["madera"])
	_techo_cultural(r, Vector3(1.8, 0.65, 2.3), Vector3(1.0, 1.92, 0.0), p, civ)
	for pos_s: Vector3 in [Vector3(0.6, 0.48, 1.3), Vector3(1.15, 0.48, 1.2), Vector3(0.85, 0.82, 1.25)]:
		PaletasCulturales.esfera(r, 0.30, 0.44, pos_s, p["cultivo"], 6)


static func _almacen(r: Node3D, p: Dictionary, civ: int) -> void:
	PaletasCulturales.caja(r, Vector3(3.8, 0.25, 3.4), Vector3(0.0, 0.12, 0.0), p["piedra"])
	for x: float in [-1.5, 1.5]:
		for z: float in [-1.2, 1.2]:
			PaletasCulturales.caja(r, Vector3(0.24, 1.9, 0.24), Vector3(x, 1.15, z), p["madera"])
	_techo_cultural(r, Vector3(3.9, 0.85, 3.3), Vector3(0.0, 2.42, 0.0), p, civ)
	for i: int in range(3):
		PaletasCulturales.cilindro(r, 0.18, 0.18, 1.4, Vector3(-0.75, 0.42 + float(i) * 0.26, 0.2), p["madera"], 7, Vector3(0.0, 0.0, 90.0))
	for gx: float in [0.55, 1.0]:
		PaletasCulturales.caja(r, Vector3(0.36, 0.24, 0.56), Vector3(gx, 0.36, 0.3), p["oro"])
	PaletasCulturales.caja(r, Vector3(0.36, 0.24, 0.56), Vector3(0.78, 0.60, 0.3), p["oro"])


static func _granja(r: Node3D, p: Dictionary) -> void:
	PaletasCulturales.caja(r, Vector3(4.4, 0.06, 4.4), Vector3(0.0, 0.03, 0.0), p["tierra"])
	for i: int in range(-2, 3):
		var z_off: float = float(i) * 0.78
		PaletasCulturales.caja(r, Vector3(3.7, 0.12, 0.32), Vector3(0.0, 0.09, z_off), p["tierra"])
		PaletasCulturales.caja(r, Vector3(3.5, 0.28, 0.20), Vector3(0.0, 0.24, z_off), p["cultivo"])
	for lado: float in [-2.15, 2.15]:
		PaletasCulturales.caja(r, Vector3(4.4, 0.22, 0.10), Vector3(0.0, 0.24, lado), p["madera"])
		PaletasCulturales.caja(r, Vector3(0.10, 0.22, 4.4), Vector3(lado, 0.24, 0.0), p["madera"])


static func _templo(r: Node3D, p: Dictionary, civ: int) -> void:
	PaletasCulturales.caja(r, Vector3(4.8, 0.35, 4.6), Vector3(0.0, 0.17, 0.0), p["piedra"])
	PaletasCulturales.caja(r, Vector3(4.2, 0.32, 4.0), Vector3(0.0, 0.50, 0.0), p["muro"])
	PaletasCulturales.caja(r, Vector3(2.8, 2.1, 2.5), Vector3(0.0, 1.70, -0.2), p["muro"])
	for x: float in [-1.75, -0.6, 0.6, 1.75]:
		PaletasCulturales.cilindro(r, 0.18, 0.22, 2.2, Vector3(x, 1.75, 1.45), p["muro"], 8)
	_techo_cultural(r, Vector3(4.5, 1.3, 4.1), Vector3(0.0, 3.35, 0.0), p, civ)
	PaletasCulturales.caja(r, Vector3(0.75, 0.75, 0.75), Vector3(0.0, 1.0, 2.0), p["oro"])
	PaletasCulturales.esfera(r, 0.32, 0.48, Vector3(0.0, 1.62, 2.0), p["brillo"], 8)
	_decoracion_cultural(r, Vector3(-2.1, 0.35, 1.8), p, civ)
	_decoracion_cultural(r, Vector3(2.1, 0.35, 1.8), p, civ)


static func _cuartel(r: Node3D, p: Dictionary, civ: int) -> void:
	PaletasCulturales.caja(r, Vector3(4.8, 0.32, 4.4), Vector3(0.0, 0.16, 0.0), p["piedra"])
	PaletasCulturales.caja(r, Vector3(4.2, 2.1, 3.5), Vector3(0.0, 1.35, -0.15), p["muro"])
	_techo_cultural(r, Vector3(4.6, 1.1, 3.9), Vector3(0.0, 2.85, -0.15), p, civ)
	PaletasCulturales.caja(r, Vector3(1.1, 1.45, 0.18), Vector3(0.0, 1.0, 1.62), p["madera"])
	for x: float in [-1.35, 1.35]:
		PaletasCulturales.cilindro(r, 0.42, 0.42, 0.12, Vector3(x, 1.55, 1.68), p["bando"], 10, Vector3(90.0, 0.0, 0.0))
		PaletasCulturales.cilindro(r, 0.16, 0.16, 0.16, Vector3(x, 1.55, 1.72), p["oro"], 8, Vector3(90.0, 0.0, 0.0))
	_estandarte(r, Vector3(-2.0, 0.3, 1.75), 3.6, p)


static func _establo(r: Node3D, p: Dictionary, civ: int) -> void:
	PaletasCulturales.caja(r, Vector3(4.4, 0.22, 4.0), Vector3(0.0, 0.11, 0.0), p["piedra"])
	PaletasCulturales.caja(r, Vector3(3.8, 1.7, 2.2), Vector3(0.0, 1.05, -0.85), p["madera"])
	_techo_cultural(r, Vector3(4.2, 1.05, 2.6), Vector3(0.0, 2.38, -0.85), p, civ)
	PaletasCulturales.caja(r, Vector3(4.1, 0.16, 0.14), Vector3(0.0, 0.65, 1.85), p["madera"])
	for x: float in [-2.0, 2.0]:
		PaletasCulturales.caja(r, Vector3(0.14, 0.16, 1.7), Vector3(x, 0.65, 1.0), p["madera"])
	PaletasCulturales.caja(r, Vector3(1.3, 0.42, 0.55), Vector3(0.8, 0.38, 1.25), p["piedra"])
	_estandarte(r, Vector3(-1.85, 0.22, 1.65), 3.0, p)


static func _taller_asedio(r: Node3D, p: Dictionary, civ: int) -> void:
	PaletasCulturales.caja(r, Vector3(4.6, 0.28, 4.2), Vector3(0.0, 0.14, 0.0), p["piedra"])
	PaletasCulturales.caja(r, Vector3(3.6, 2.0, 3.0), Vector3(-0.35, 1.25, -0.3), p["piedra"])
	_techo_cultural(r, Vector3(4.0, 0.85, 3.4), Vector3(-0.35, 2.62, -0.3), p, civ)
	PaletasCulturales.caja(r, Vector3(0.24, 3.2, 0.24), Vector3(1.75, 1.75, 0.9), p["madera"])
	PaletasCulturales.caja(r, Vector3(0.20, 2.4, 0.20), Vector3(1.15, 3.0, 0.9), p["madera"], Vector3(0.0, 0.0, 52.0))
	for z_r: float in [0.95, 1.35]:
		PaletasCulturales.cilindro(r, 0.52, 0.52, 0.16, Vector3(-1.45, 0.68, z_r), p["madera"], 10, Vector3(90.0, 0.0, 0.0))


static func _muralla(r: Node3D, p: Dictionary, _civ: int) -> void:
	PaletasCulturales.caja(r, Vector3(3.5, 2.15, 0.96), Vector3(0.0, 1.07, 0.0), p["piedra"])
	PaletasCulturales.caja(r, Vector3(3.55, 0.24, 1.10), Vector3(0.0, 2.15, 0.0), p["muro"])
	for x: float in [-1.3, -0.44, 0.44, 1.3]:
		PaletasCulturales.caja(r, Vector3(0.54, 0.45, 1.06), Vector3(x, 2.46, 0.0), p["muro"])


static func _puerta(r: Node3D, p: Dictionary, _civ: int) -> void:
	for x: float in [-1.92, 1.92]:
		PaletasCulturales.caja(r, Vector3(0.82, 2.8, 1.15), Vector3(x, 1.4, 0.0), p["piedra"])
		PaletasCulturales.caja(r, Vector3(0.92, 0.35, 1.24), Vector3(x, 2.95, 0.0), p["muro"])
	PaletasCulturales.caja(r, Vector3(4.65, 0.56, 1.18), Vector3(0.0, 2.85, 0.0), p["muro"])
	PaletasCulturales.caja(r, Vector3(1.2, 0.35, 0.16), Vector3(0.0, 2.85, 0.62), p["bando"])


static func _torre(r: Node3D, p: Dictionary, civ: int) -> void:
	PaletasCulturales.caja(r, Vector3(2.3, 0.7, 2.3), Vector3(0.0, 0.35, 0.0), p["piedra"])
	PaletasCulturales.cilindro(r, 0.92, 1.12, 3.2, Vector3(0.0, 2.25, 0.0), p["muro"], 8)
	PaletasCulturales.caja(r, Vector3(2.35, 0.45, 2.35), Vector3(0.0, 4.05, 0.0), p["piedra"])
	for sx: float in [-0.95, 0.95]:
		for sz: float in [-0.95, 0.95]:
			PaletasCulturales.caja(r, Vector3(0.46, 0.46, 0.46), Vector3(sx, 4.48, sz), p["muro"])
	if civ != PaletasCulturales.CIV_EGIPCIOS:
		_techo_cultural(r, Vector3(1.9, 1.0, 1.9), Vector3(0.0, 4.85, 0.0), p, civ)
	_estandarte(r, Vector3(0.85, 4.25, 0.85), 1.7, p)


static func _techo_cultural(r: Node3D, tam: Vector3, pos: Vector3, p: Dictionary, civ: int) -> void:
	if civ == PaletasCulturales.CIV_EGIPCIOS:
		PaletasCulturales.caja(r, Vector3(tam.x, 0.28, tam.z), Vector3(pos.x, pos.y - tam.y * 0.32, pos.z), p["techo"])
		PaletasCulturales.caja(r, Vector3(tam.x * 0.82, 0.12, tam.z * 0.82), Vector3(pos.x, pos.y - tam.y * 0.10, pos.z), p["bando"])
	elif civ == PaletasCulturales.CIV_NORDICOS:
		PaletasCulturales.prisma(r, Vector3(tam.x, tam.y * 1.32, tam.z), Vector3(pos.x, pos.y + tam.y * 0.12, pos.z), p["techo"])
	else:
		PaletasCulturales.prisma(r, tam, pos, p["techo"])


static func _estandarte(r: Node3D, base: Vector3, altura: float, p: Dictionary) -> void:
	PaletasCulturales.cilindro(r, 0.06, 0.07, altura, base + Vector3(0.0, altura * 0.5, 0.0), p["madera"], 6)
	PaletasCulturales.caja(r, Vector3(0.78, 0.56, 0.06), base + Vector3(0.42, altura - 0.38, 0.0), p["bando"])


static func _decoracion_cultural(r: Node3D, base: Vector3, p: Dictionary, civ: int) -> void:
	if civ == PaletasCulturales.CIV_EGIPCIOS:
		PaletasCulturales.cilindro(r, 0.14, 0.28, 2.8, base + Vector3(0.0, 1.4, 0.0), p["piedra"], 4)
		PaletasCulturales.prisma(r, Vector3(0.28, 0.35, 0.28), base + Vector3(0.0, 2.95, 0.0), p["oro"])
	elif civ == PaletasCulturales.CIV_NORDICOS:
		PaletasCulturales.cilindro(r, 0.36, 0.36, 0.1, base + Vector3(0.0, 1.1, 0.0), p["bando"], 8, Vector3(90.0, 0.0, 0.0))
