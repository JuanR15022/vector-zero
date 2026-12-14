class_name ParticulasAmbiente
extends Node3D
## Fase 12: partículas ambientales GPU alrededor de la cámara según el mundo (polvo dorado en el cinturón, polvo ocre con
## viento en los cañones, motas frías en la estación, gas con viento en la tormenta, chispas y ceniza en la nodriza,
## brasas de plasma en el final). Una caja de emisión que sigue a la cámara; las partículas quedan en el mundo
## (local_coords = false), así al volar se atraviesan y dan sensación de profundidad y velocidad. Cantidad por preset
## (DatosDecoracion.PARTICULAS). Sin pantalla (headless) no crea nada: no-op seguro.

var mundo: StringName = &""
var _particulas: GPUParticles3D = null
var _adelanto: float = 0.0


static func crear(padre: Node, id_mundo: StringName) -> ParticulasAmbiente:
	var datos: Dictionary = DatosDecoracion.ambiente(id_mundo)
	if datos.is_empty() or not Particulas.disponible():
		return null
	var cantidad: int = int(float(datos["cantidad"]) * DatosDecoracion.factor_particulas())
	if cantidad <= 0:
		return null
	var nodo: ParticulasAmbiente = ParticulasAmbiente.new()
	nodo.name = "ParticulasAmbiente"
	nodo.mundo = id_mundo
	nodo._crear(datos, cantidad)
	padre.add_child(nodo)
	return nodo


func _crear(datos: Dictionary, cantidad: int) -> void:
	var caja: float = float(datos["caja"])
	_adelanto = caja * 0.35
	var m: ParticleProcessMaterial = ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3.ONE * caja * 0.5
	var viento: Vector3 = datos.get("viento", Vector3.ZERO)
	m.direction = viento.normalized() if viento != Vector3.ZERO else Vector3.UP
	m.spread = 180.0 if viento == Vector3.ZERO else 25.0
	var velocidad: float = float(datos["velocidad"]) + viento.length()
	m.initial_velocity_min = velocidad * 0.5
	m.initial_velocity_max = velocidad
	m.gravity = Vector3(0.0, -float(datos.get("caida", 0.0)), 0.0)
	m.scale_min = 0.5
	m.scale_max = 1.4
	m.turbulence_enabled = viento != Vector3.ZERO
	m.turbulence_noise_strength = 0.6
	m.turbulence_noise_scale = 6.0
	# Aparecen y se van con un fundido (nada "salta" a la vista).
	var color: Color = datos["color"]
	var degradado: Gradient = Gradient.new()
	degradado.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	degradado.colors = PackedColorArray([Color(color, 0.0), color, color, Color(color, 0.0)])
	var rampa: GradientTexture1D = GradientTexture1D.new()
	rampa.gradient = degradado
	m.color_ramp = rampa
	var malla: QuadMesh = QuadMesh.new()
	var tamano: float = float(datos["tamano"])
	malla.size = Vector2(tamano, tamano)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = Particulas._textura_punto()
	var brillo: float = float(datos.get("brillo", 1.0))
	material.albedo_color = Color(brillo, brillo, brillo, 1.0)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if bool(datos.get("aditivo", false)) else BaseMaterial3D.BLEND_MODE_MIX
	material.disable_receive_shadows = true
	# Cerca de la cámara se desvanecen (no tapan la nave) y lejos se funden con la niebla.
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = 1.0
	material.distance_fade_max_distance = 5.0
	malla.material = material
	_particulas = GPUParticles3D.new()
	_particulas.amount = cantidad
	_particulas.lifetime = float(datos.get("vida", 6.0))
	_particulas.preprocess = _particulas.lifetime
	_particulas.process_material = m
	_particulas.draw_pass_1 = malla
	_particulas.local_coords = false
	_particulas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_particulas.visibility_aabb = AABB(-Vector3.ONE * caja, Vector3.ONE * caja * 2.0)
	add_child(_particulas)


func _process(_delta: float) -> void:
	var camara: Camera3D = get_viewport().get_camera_3d()
	if camara != null:
		# La caja va un poco por delante de la cámara: las partículas nacen delante y se cruzan al volar.
		global_position = camara.global_position - camara.global_basis.z * _adelanto


func total() -> int:
	return _particulas.amount if _particulas != null else 0
