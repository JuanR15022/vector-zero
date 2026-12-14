class_name Particulas
extends RefCounted
## Fábrica de partículas GPU (chispas, humo, estela). Materiales y mallas compartidos. Las llaman solo los nodos que ya
## comprueban que no es headless; aquí además `disponible()` por si acaso.

## Estela del motor del jugador: vida de cada punto (s) y distancias a la cámara (m) entre las que pasa de invisible
## a visible (la cámara va a ~10-13 m detrás de la nave).
const ESTELA_VIDA: float = 0.2
const ESTELA_FADE_CERCA: float = 4.5
const ESTELA_FADE_LEJOS: float = 9.5

static var _punto: GradientTexture2D = null
static var _cache: Dictionary = {}


static func disponible() -> bool:
	return DisplayServer.get_name() != "headless"


## Multiplicador de cantidad según el preset gráfico (bajo / medio / alto).
static func factor_preset() -> float:
	match Ajustes.preset():
		&"bajo":
			return 0.5
		&"alto":
			return 1.6
	return 1.0


static func _textura_punto() -> GradientTexture2D:
	if _punto == null:
		var degradado: Gradient = Gradient.new()
		degradado.set_color(0, Color(1, 1, 1, 1))
		degradado.set_color(1, Color(1, 1, 1, 0))
		_punto = GradientTexture2D.new()
		_punto.gradient = degradado
		_punto.fill = GradientTexture2D.FILL_RADIAL
		_punto.fill_from = Vector2(0.5, 0.5)
		_punto.fill_to = Vector2(1.0, 0.5)
		_punto.width = 64
		_punto.height = 64
	return _punto


static func _pase(clave: StringName, tamano: float, aditivo: bool, brillo: float) -> QuadMesh:
	if _cache.has(clave):
		return _cache[clave]
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = _textura_punto()
	material.albedo_color = Color(brillo, brillo, brillo, 1.0)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if aditivo else BaseMaterial3D.BLEND_MODE_MIX
	material.disable_receive_shadows = true
	var malla: QuadMesh = QuadMesh.new()
	malla.size = Vector2(tamano, tamano)
	malla.material = material
	_cache[clave] = malla
	return malla


static func _rampa(colores: Array[Color], posiciones: PackedFloat32Array) -> GradientTexture1D:
	var degradado: Gradient = Gradient.new()
	degradado.offsets = posiciones
	degradado.colors = PackedColorArray(colores)
	var textura: GradientTexture1D = GradientTexture1D.new()
	textura.gradient = degradado
	return textura


static func _curva_escala(inicio: float, fin: float) -> CurveTexture:
	var curva: Curve = Curve.new()
	curva.add_point(Vector2(0.0, inicio))
	curva.add_point(Vector2(1.0, fin))
	var textura: CurveTexture = CurveTexture.new()
	textura.curve = curva
	return textura


static func _base(cantidad: int, vida: float, material: ParticleProcessMaterial, malla: Mesh) -> GPUParticles3D:
	var p: GPUParticles3D = GPUParticles3D.new()
	p.amount = maxi(1, int(float(cantidad) * factor_preset()))
	p.lifetime = vida
	p.process_material = material
	p.draw_pass_1 = malla
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
	return p


## Chispas brillantes que salen en todas direcciones (una sola ráfaga; llamar restart()).
static func chispas() -> GPUParticles3D:
	var m: ParticleProcessMaterial = ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.4
	m.direction = Vector3.UP
	m.spread = 180.0
	m.initial_velocity_min = 8.0
	m.initial_velocity_max = 22.0
	m.gravity = Vector3.ZERO
	m.damping_min = 4.0
	m.damping_max = 7.0
	m.scale_min = 0.5
	m.scale_max = 1.2
	m.scale_curve = _curva_escala(1.0, 0.1)
	m.color_ramp = _rampa([Color(1.0, 0.95, 0.6, 1.0), Color(1.0, 0.45, 0.1, 1.0), Color(0.6, 0.1, 0.05, 0.0)], PackedFloat32Array([0.0, 0.4, 1.0]))
	var p: GPUParticles3D = _base(26, 0.7, m, _pase(&"chispa", 0.45, true, 3.0))
	p.one_shot = true
	p.explosiveness = 1.0
	p.emitting = false
	return p


## Humo oscuro que se expande y se desvanece (una sola ráfaga).
static func humo() -> GPUParticles3D:
	var m: ParticleProcessMaterial = ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.8
	m.direction = Vector3.UP
	m.spread = 180.0
	m.initial_velocity_min = 1.5
	m.initial_velocity_max = 5.0
	m.gravity = Vector3.ZERO
	m.damping_min = 1.0
	m.damping_max = 2.0
	m.scale_min = 0.9
	m.scale_max = 1.5
	m.scale_curve = _curva_escala(0.5, 2.2)
	m.color_ramp = _rampa([Color(0.45, 0.3, 0.2, 0.0), Color(0.22, 0.2, 0.2, 0.7), Color(0.1, 0.1, 0.12, 0.0)], PackedFloat32Array([0.0, 0.2, 1.0]))
	var p: GPUParticles3D = _base(12, 1.5, m, _pase(&"humo", 3.0, false, 1.0))
	p.one_shot = true
	p.explosiveness = 0.9
	p.emitting = false
	return p


## Estela del motor: partículas continuas que se quedan en el mundo (local_coords = false).
static func estela(color: Color) -> GPUParticles3D:
	var m: ParticleProcessMaterial = ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.18
	m.direction = Vector3(0, 0, 1)
	m.spread = 5.0
	m.initial_velocity_min = 2.0
	m.initial_velocity_max = 6.0
	m.gravity = Vector3.ZERO
	m.scale_min = 0.8
	m.scale_max = 1.2
	m.scale_curve = _curva_escala(1.0, 0.1)
	m.color_ramp = _rampa([Color(0.9, 1, 1, 0.8), color, Color(color.r, color.g, color.b, 0.0)], PackedFloat32Array([0.0, 0.3, 1.0]))
	# Estela corta (0,2 s: ~10 m a crucero) y que se desvanece cerca de la cámara: con 0,35 s y sin desvanecer, a
	# turbo dejaba 30 m de puntos que pasaban por delante de la cámara como una nube cian sobre la nave y la retícula.
	var pase: QuadMesh = _pase(&"estela", 0.4, true, 1.1)
	var mat_pase: StandardMaterial3D = pase.material as StandardMaterial3D
	mat_pase.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat_pase.distance_fade_min_distance = ESTELA_FADE_CERCA
	mat_pase.distance_fade_max_distance = ESTELA_FADE_LEJOS
	var p: GPUParticles3D = _base(36, ESTELA_VIDA, m, pase)
	p.local_coords = false
	p.fixed_fps = 0
	return p


## Chispas GPU con paleta personalizada en una sola ráfaga.
static func chispas_color(color_a: Color, color_b: Color, cantidad: int = 16, vida: float = 0.45) -> GPUParticles3D:
	var m: ParticleProcessMaterial = ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.35
	m.direction = Vector3.UP
	m.spread = 180.0
	m.initial_velocity_min = 6.0
	m.initial_velocity_max = 18.0
	m.gravity = Vector3.ZERO
	m.damping_min = 4.0
	m.damping_max = 6.5
	m.scale_min = 0.45
	m.scale_max = 1.1
	m.scale_curve = _curva_escala(1.0, 0.1)
	m.color_ramp = _rampa([color_a, color_b, Color(color_b.r, color_b.g, color_b.b, 0.0)], PackedFloat32Array([0.0, 0.45, 1.0]))
	var p: GPUParticles3D = _base(cantidad, vida, m, _pase(&"chispa", 0.42, true, 2.8))
	p.one_shot = true
	p.explosiveness = 1.0
	p.emitting = false
	return p
