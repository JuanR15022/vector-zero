class_name EstelaMotor
extends Node3D
## Propulsión del jugador. El núcleo y el halo usan la misma geometría que los motores instanciados.

const PROPULSION: Shader = preload("res://src/arte/shaders/fx_propulsion.gdshader")
const CALOR: Shader = preload("res://src/arte/shaders/fx_calor.gdshader")

static var _malla_chorro: CylinderMesh = null
var _particulas: GPUParticles3D = null
var _mat_particulas: ParticleProcessMaterial = null
var _brillo: OmniLight3D = null
var _chorros: Array[MeshInstance3D] = []
var _nucleo: ShaderMaterial = null
var _halo: ShaderMaterial = null
var _calor: MeshInstance3D = null
var _mat_calor: ShaderMaterial = null
var _sobrecarga: bool = false
var _tiempo: float = 0.0
var _reloj_chispas: float = 0.0
var _perfil: Vector3 = Vector3(2.4, 0.25, 1.0)
var _color_motor: Color = Paleta.CIAN_PULSO
var _nave: Nave = null


static func malla_chorro() -> CylinderMesh:
	if _malla_chorro == null:
		_malla_chorro = CylinderMesh.new()
		_malla_chorro.top_radius = 0.03
		_malla_chorro.bottom_radius = 1.0
		_malla_chorro.height = 1.0
		_malla_chorro.radial_segments = 8
		_malla_chorro.rings = 3
		_malla_chorro.cap_top = false
		_malla_chorro.cap_bottom = false
	return _malla_chorro


static func material_chorro(es_halo: bool) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = PROPULSION
	mat.set_shader_parameter(&"halo", es_halo)
	return mat


## Largo, radio y energía derivados del régimen real de vuelo.
static func perfil_empuje(fraccion: float, turbo: bool, freno: bool) -> Vector3:
	var empuje: float = clampf(fraccion * 0.65 + (0.35 if turbo else 0.0) - (0.35 if freno else 0.0), -1.0, 1.0)
	if empuje < 0.0:
		return Vector3(2.4, 0.25, 1.0).lerp(Vector3(0.48, 0.12, 0.35), -empuje)
	return Vector3(2.4, 0.25, 1.0).lerp(Vector3(6.0, 0.46, 2.1), empuje)


func _ready() -> void:
	if not Particulas.disponible():
		return
	_particulas = Particulas.estela(Color.WHITE)
	_mat_particulas = _particulas.process_material as ParticleProcessMaterial
	_particulas.position.z = 0.60
	add_child(_particulas)

	_brillo = OmniLight3D.new()
	_brillo.shadow_enabled = false
	_brillo.omni_attenuation = 1.5
	_brillo.position.z = 0.48
	add_child(_brillo)

	_nucleo = material_chorro(false)
	_halo = material_chorro(true)
	for lado: float in [-0.38, 0.38]:
		for mat: ShaderMaterial in [_nucleo, _halo]:
			var chorro: MeshInstance3D = MeshInstance3D.new()
			chorro.mesh = malla_chorro()
			chorro.material_override = mat
			chorro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			chorro.position = Vector3(lado, 0.0, 0.04)
			chorro.extra_cull_margin = 4.0
			add_child(chorro)
			_chorros.append(chorro)

	_crear_calor()
	intensidad(0.0, false, false, 0.0)


func _crear_calor() -> void:
	var esfera: SphereMesh = SphereMesh.new()
	esfera.radius = 1.0
	esfera.height = 2.0
	esfera.radial_segments = 10
	esfera.rings = 5
	_mat_calor = ShaderMaterial.new()
	_mat_calor.shader = CALOR
	_mat_calor.render_priority = -2
	_calor = MeshInstance3D.new()
	_calor.mesh = esfera
	_calor.material_override = _mat_calor
	_calor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_calor)


func poner_sobrecarga(activa_sobre: bool) -> void:
	_sobrecarga = activa_sobre


func intensidad(fraccion: float, turbo: bool, freno: bool, delta: float) -> void:
	if _particulas == null:
		return
	_tiempo += delta
	var respuesta: float = 1.0 - exp(-13.0 * delta)
	_perfil = _perfil.lerp(perfil_empuje(fraccion, turbo, freno), respuesta)
	var tono: Color = Paleta.CIAN_PULSO.lerp(Paleta.LUZ_FRIA, clampf((_perfil.z - 1.0) * 0.65, 0.0, 1.0))
	tono = tono.lerp(Paleta.AZUL_ESCUDO, clampf(1.0 - _perfil.z, 0.0, 1.0))
	_color_motor = _color_motor.lerp(Paleta.AMARILLO_BALIZA if _sobrecarga else tono, respuesta)
	var pulso: float = 1.0 + 0.045 * sin(_tiempo * 58.0) + 0.025 * sin(_tiempo * 89.0)
	var radio: float = _perfil.y * pulso
	for chorro: MeshInstance3D in _chorros:
		chorro.scale = Vector3(radio, radio, _perfil.x * pulso)
	for mat: ShaderMaterial in [_nucleo, _halo]:
		mat.set_shader_parameter(&"tinte", _color_motor)
		mat.set_shader_parameter(&"energia", _perfil.z * pulso)

	_particulas.speed_scale = clampf(_perfil.z, 0.65, 1.55)
	_particulas.amount_ratio = clampf(_perfil.z * 0.62, 0.16, 1.0)
	_mat_particulas.color = Color.WHITE.lerp(_color_motor, 0.72)
	_brillo.light_color = _color_motor
	_brillo.light_energy = _perfil.z * pulso * 1.2
	_brillo.omni_range = 8.0 + _perfil.x * 1.7

	_calor.visible = Ajustes.preset() != &"bajo"
	if _calor.visible:
		_calor.scale = Vector3(radio * 3.0, radio * 2.5, _perfil.x * 0.62)
		_calor.position.z = _perfil.x * 0.95
		_mat_calor.set_shader_parameter(&"fuerza", clampf(_perfil.z * 0.38, 0.12, 0.78))
	# v1.2: las aletas ámbar de aquí pasaron a los aerofrenos articulados (src/arte/fx/aerofrenos.gd).

	_reloj_chispas -= delta
	if delta > 0.0 and _reloj_chispas <= 0.0 and is_instance_valid(Efectos.mundo):
		_reloj_chispas = 0.22 / _perfil.z
		var salida: Vector3 = global_transform * Vector3(sin(_tiempo * 19.0) * 0.4, 0.0, _perfil.x * 0.35)
		# Las chispas viajan con la nave (+9 m/s hacia atrás): si no, se quedaban atrás en el mundo y a 50-95 m/s
		# pasaban rozando la cámara como bolas cian enormes delante de la nave.
		if _nave == null:
			_nave = _buscar_nave()
		var arrastre: Vector3 = _nave.velocidad_mundo if _nave != null else Vector3.ZERO
		Efectos.mundo.chispas_dir(salida, arrastre + global_basis.z.normalized() * 9.0, 1, _color_motor, 0.22, 0.35)


func _buscar_nave() -> Nave:
	var nodo: Node = get_parent()
	while nodo != null and not nodo is Nave:
		nodo = nodo.get_parent()
	return nodo as Nave
