class_name BrilloLaser
extends RefCounted
## Núcleo claro + halo emisivo para haces enemigos (balas láser del pool y rayos): se pone como `material_overlay` de la
## caja que ya dibuja el haz, así no se toca su material ni su lógica. Sin efecto en headless.

const SHADER: Shader = preload("res://src/arte/shaders/fx_laser.gdshader")

static var _cache: Dictionary = {}


## Material del brillo para balas (`&"bala"`) o rayos (`&"rayo"`), cacheado.
static func material(tipo: StringName) -> ShaderMaterial:
	if _cache.has(tipo):
		return _cache[tipo]
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"color_nucleo", Color(1.0, 0.86, 0.62))
	mat.set_shader_parameter(&"color_halo", Color(1.0, 0.3, 0.08))
	if tipo == &"rayo":
		mat.set_shader_parameter(&"ancho_halo", 2.6)
		mat.set_shader_parameter(&"fuerza", 1.4)
	else:
		mat.set_shader_parameter(&"ancho_halo", 3.8)
		mat.set_shader_parameter(&"fuerza", 1.0)
	_cache[tipo] = mat
	return mat


## Pone el brillo a la primera geometría hija de `nodo` (el dibujo del pool o del rayo). Devuelve true si lo puso.
static func aplicar(nodo: Node, tipo: StringName) -> bool:
	if nodo == null or DisplayServer.get_name() == "headless":
		return false
	for hijo: Node in nodo.get_children():
		if hijo is GeometryInstance3D:
			var geo: GeometryInstance3D = hijo as GeometryInstance3D
			if geo.material_overlay == null:
				geo.material_overlay = material(tipo)
			return true
	return false
