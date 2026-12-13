class_name GeneradorIconosAoM
extends RefCounted

## Genera dinámicamente iconos ImageTexture nítidos (48x48 px) con siluetas claras estilo clásico.

const TAMANO: int = 48
static var _cache: Dictionary = {}

static func obtener_icono(clave: String) -> ImageTexture:
	var id: String = clave.to_lower()
	if _cache.has(id):
		return _cache[id] as ImageTexture
	var img: Image = Image.create(TAMANO, TAMANO, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	_dibujar_por_clave(img, id)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[id] = tex
	return tex

static func _dibujar_por_clave(img: Image, id: String) -> void:
	var oro: Color = Color(0.95, 0.78, 0.24, 1.0)
	var bronce: Color = Color(0.76, 0.56, 0.26, 1.0)
	var piedra: Color = Color(0.74, 0.72, 0.67, 1.0)
	var madera: Color = Color(0.58, 0.36, 0.18, 1.0)
	var rojo: Color = Color(0.84, 0.32, 0.22, 1.0)
	var azul: Color = Color(0.28, 0.64, 0.94, 1.0)
	var verde: Color = Color(0.32, 0.74, 0.32, 1.0)
	var cian: Color = Color(0.36, 0.88, 0.96, 1.0)
	match id:
		"comida":
			_linea(img, 14, 38, 34, 10, oro, 3)
			for k: int in range(4):
				_circ(img, 18 + k * 4, 30 - k * 5, 4, oro)
				_circ(img, 25 + k * 3, 32 - k * 5, 3, Color(0.98, 0.88, 0.42))
		"madera":
			_rect(img, 8, 18, 28, 14, madera)
			_circ(img, 36, 25, 7, Color(0.76, 0.56, 0.32))
			_circ(img, 36, 25, 3, madera)
		"oro":
			_tri(img, 10, 36, 24, 14, 38, 36, oro)
			_rect(img, 14, 24, 20, 12, Color(1.0, 0.88, 0.38))
		"prestigio":
			_circ(img, 24, 24, 15, cian)
			_circ(img, 24, 24, 10, Color(0.14, 0.12, 0.10, 1.0))
			_tri(img, 24, 6, 17, 25, 25, 25, oro)
			_tri(img, 24, 42, 31, 23, 23, 23, oro)
		"poblacion":
			_circ(img, 24, 22, 12, bronce)
			_rect(img, 14, 24, 20, 14, bronce)
			_rect(img, 20, 26, 8, 10, Color(0.12, 0.10, 0.08))
			_rect(img, 21, 7, 6, 10, rojo)
		"casa":
			_rect(img, 12, 23, 24, 17, piedra)
			_tri(img, 8, 24, 24, 10, 40, 24, rojo)
			_rect(img, 21, 30, 6, 10, madera)
		"granero":
			_rect(img, 14, 20, 18, 20, Color(0.84, 0.74, 0.54))
			_tri(img, 11, 20, 23, 8, 35, 20, oro)
			_rect(img, 29, 27, 9, 13, madera)
		"almacen":
			_rect(img, 10, 22, 28, 18, madera)
			_tri(img, 8, 22, 24, 11, 40, 22, bronce)
			_rect(img, 15, 31, 8, 7, oro)
			_rect(img, 26, 32, 8, 6, Color(0.7, 0.45, 0.22))
		"granja":
			_rect(img, 8, 12, 32, 26, Color(0.45, 0.30, 0.15))
			for y: int in [16, 23, 30]:
				_rect(img, 11, y, 26, 4, verde if y == 23 else oro)
		"templo":
			_rect(img, 8, 36, 32, 5, piedra)
			for x: int in [12, 21, 30]: _rect(img, x, 20, 5, 16, Color(0.92, 0.90, 0.84))
			_tri(img, 7, 20, 24, 8, 41, 20, oro)
		"cuartel":
			_rect(img, 10, 18, 28, 22, piedra)
			_rect(img, 9, 12, 8, 8, piedra); _rect(img, 31, 12, 8, 8, piedra)
			_rect(img, 20, 26, 8, 14, azul)
		"establo":
			_rect(img, 10, 21, 28, 19, madera)
			_tri(img, 7, 22, 24, 10, 41, 22, rojo)
			_circ(img, 24, 31, 6, Color(0.32, 0.20, 0.10))
		"taller_asedio":
			_rect(img, 10, 20, 26, 18, Color(0.50, 0.48, 0.45))
			_linea(img, 24, 24, 39, 9, madera, 4)
			_circ(img, 16, 36, 6, bronce); _circ(img, 32, 36, 6, bronce)
		"muralla":
			_rect(img, 6, 18, 36, 22, piedra)
			for x: int in [7, 19, 31]: _rect(img, x, 11, 9, 8, Color(0.58, 0.56, 0.52))
		"puerta", "puerta_muralla":
			_rect(img, 6, 12, 10, 28, piedra); _rect(img, 32, 12, 10, 28, piedra)
			_rect(img, 6, 10, 36, 6, piedra); _rect(img, 16, 18, 16, 22, madera)
		"torre", "torre_vigilancia":
			_rect(img, 15, 15, 18, 26, piedra)
			_rect(img, 12, 10, 24, 7, Color(0.56, 0.54, 0.50))
			_tri(img, 12, 10, 24, 3, 36, 10, rojo)
		"centro_urbano":
			_rect(img, 6, 37, 36, 5, piedra)
			for x: int in [10, 17, 26, 33]: _rect(img, x, 21, 5, 16, Color(0.94, 0.91, 0.84))
			_rect(img, 8, 19, 32, 3, bronce)
			_tri(img, 6, 19, 24, 6, 42, 19, oro)
			_rect(img, 21, 27, 6, 10, rojo)
		"aldeano":
			_circ(img, 24, 14, 6, Color(0.92, 0.78, 0.62))
			_rect(img, 17, 21, 14, 18, azul)
			_linea(img, 32, 12, 36, 36, madera, 3)
		"hoplita":
			_circ(img, 22, 26, 10, oro); _circ(img, 22, 26, 6, azul)
			_linea(img, 34, 8, 34, 40, piedra, 3)
			_tri(img, 31, 10, 34, 4, 37, 10, piedra)
		"arquero":
			_circ(img, 20, 24, 13, madera); _circ(img, 16, 24, 11, Color(0.0, 0.0, 0.0, 0.0))
			_linea(img, 12, 24, 38, 24, oro, 3)
			_tri(img, 34, 19, 42, 24, 34, 29, piedra)
		"caballeria":
			_rect(img, 12, 23, 22, 12, madera); _rect(img, 28, 14, 8, 12, madera)
			_circ(img, 20, 16, 6, azul); _linea(img, 22, 18, 41, 10, oro, 3)
		"catapulta":
			_rect(img, 10, 28, 26, 8, madera)
			_circ(img, 16, 36, 6, bronce); _circ(img, 30, 36, 6, bronce)
			_linea(img, 28, 28, 14, 12, madera, 4); _circ(img, 14, 12, 5, piedra)
		"mercado":
			_rect(img, 8, 14, 32, 8, rojo); _rect(img, 14, 14, 6, 8, oro); _rect(img, 28, 14, 6, 8, oro)
			_rect(img, 10, 22, 4, 16, madera); _rect(img, 34, 22, 4, 16, madera); _rect(img, 12, 28, 24, 10, bronce)
		"caravana_llama":
			_rect(img, 13, 24, 20, 10, piedra); _rect(img, 28, 12, 6, 14, piedra); _rect(img, 17, 22, 11, 10, oro)
		"unidad_mitica", "minotauro", "anubita", "valquiria":
			_circ(img, 24, 26, 12, oro)
			_tri(img, 10, 10, 18, 22, 22, 16, cian)
			_tri(img, 38, 10, 30, 22, 26, 16, cian)
		"tecnologia":
			_circ(img, 24, 24, 13, bronce); _circ(img, 24, 24, 6, Color(0.14, 0.12, 0.10))
			for p: Vector2i in [Vector2i(24, 8), Vector2i(24, 40), Vector2i(8, 24), Vector2i(40, 24)]:
				_rect(img, p.x - 3, p.y - 3, 6, 6, oro)
		"edad":
			_tri(img, 10, 36, 24, 10, 38, 36, oro)
			_circ(img, 24, 12, 5, cian)
		"decreto":
			_circ(img, 24, 24, 16, Color(0.92, 0.74, 0.24, 0.45))
			_tri(img, 26, 6, 14, 26, 25, 26, oro)
			_tri(img, 22, 42, 34, 22, 23, 22, cian)
		"rotar":
			_circ(img, 24, 24, 13, oro); _circ(img, 24, 24, 8, Color(0.0, 0.0, 0.0, 0.0))
			_tri(img, 32, 10, 41, 18, 29, 20, oro)
		"cancelar":
			_linea(img, 12, 12, 36, 36, rojo, 5); _linea(img, 36, 12, 12, 36, rojo, 5)
		"bloquear":
			_rect(img, 13, 22, 22, 18, bronce)
			_circ(img, 24, 18, 8, oro); _circ(img, 24, 18, 4, Color(0.14, 0.12, 0.10))
		_:
			_circ(img, 24, 24, 12, oro)

static func _rect(img: Image, x0: int, y0: int, w: int, h: int, c: Color) -> void:
	for y: int in range(maxi(y0, 0), mini(y0 + h, TAMANO)):
		for x: int in range(maxi(x0, 0), mini(x0 + w, TAMANO)): img.set_pixel(x, y, c)

static func _circ(img: Image, cx: int, cy: int, r: int, c: Color) -> void:
	var r2: int = r * r
	for y: int in range(maxi(cy - r, 0), mini(cy + r + 1, TAMANO)):
		for x: int in range(maxi(cx - r, 0), mini(cx + r + 1, TAMANO)):
			if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r2: img.set_pixel(x, y, c)

static func _tri(img: Image, x1: int, y1: int, x2: int, y2: int, x3: int, y3: int, c: Color) -> void:
	var minx: int = maxi(mini(x1, mini(x2, x3)), 0); var maxx: int = mini(maxi(x1, maxi(x2, x3)), TAMANO - 1)
	var miny: int = maxi(mini(y1, mini(y2, y3)), 0); var maxy: int = mini(maxi(y1, maxi(y2, y3)), TAMANO - 1)
	for y: int in range(miny, maxy + 1):
		for x: int in range(minx, maxx + 1):
			var d1: int = (x - x2) * (y1 - y2) - (x1 - x2) * (y - y2)
			var d2: int = (x - x3) * (y2 - y3) - (x2 - x3) * (y - y3)
			var d3: int = (x - x1) * (y3 - y1) - (x3 - x1) * (y - y1)
			if not ((d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0)): img.set_pixel(x, y, c)

static func _linea(img: Image, x1: int, y1: int, x2: int, y2: int, c: Color, grosor: int) -> void:
	var pasos: int = maxi(absi(x2 - x1), absi(y2 - y1))
	if pasos <= 0: return
	var r: int = maxi(grosor / 2, 1)
	for i: int in range(pasos + 1):
		var t: float = float(i) / float(pasos)
		_circ(img, int(round(lerpf(float(x1), float(x2), t))), int(round(lerpf(float(y1), float(y2), t))), r, c)
