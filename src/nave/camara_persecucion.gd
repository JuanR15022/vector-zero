class_name CamaraPersecucion
extends Camera3D
## Cámara de persecución (GDD §2.3): resorte críticamente amortiguado, mira por delante según velocidad,
## FOV 68 -> 82 en turbo -> 60 en freno, desfase lateral al girar, temblor por trauma (ruido multi-frecuencia,
## máx. 0,45 m y 3,5°), líneas de velocidad y shader leve de motion blur en turbo.

const FOV_BASE: float = 68.0
const FOV_TURBO: float = 82.0
const FOV_FRENO: float = 60.0
const FOV_RESPUESTA: float = 6.0
## Corredor: 9,5 m atrás y 2,4 m arriba, siguiendo el 35 % de la posición lateral de la nave. Arena: 11 m y 2,8 m.
const RAIL_DISTANCIA: float = 9.5
const RAIL_ALTURA: float = 2.4
const RAIL_SEGUIR: float = 0.35
const DISTANCIA: float = 11.0
const ALTURA: float = 2.8
## Con turbo la cámara se queda un poco atrás: la nave "se escapa" y se siente el empujón.
const DISTANCIA_TURBO: float = 2.5
const OMEGA: float = 10.5
const AMORTIGUACION: float = 0.85
const MIRA_ADELANTE: float = 30.0
const DESFASE_GIRO: float = 1.4
const TEMBLOR_POS: float = 0.45
const TEMBLOR_ROT: float = 0.0610865
const POLVO_CAJA: float = 70.0

var nave: Nave = null
var _desfase: Vector3 = Vector3(0, ALTURA, DISTANCIA)
var _vel_desfase: Vector3 = Vector3.ZERO
var _arriba: Vector3 = Vector3.UP
var _tiempo: float = 0.0
var _polvo: MultiMeshInstance3D = null
var _polvo_cantidad: int = 260
var _motas: PackedVector3Array = PackedVector3Array()
var _pantalla: EfectosPantalla = null
var _mezcla_trasera: float = 0.0


func _ready() -> void:
	fov = FOV_BASE
	# La cámara se mueve en _process sobre la posición interpolada de la nave (física a 60 Hz, pantalla a 144 Hz).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	near = 0.3
	far = 6000.0
	current = true
	if DisplayServer.get_name() != "headless":
		_polvo_cantidad = int(Efectos.limites_preset().get("polvo_max", 260))
		_crear_polvo()
		_pantalla = EfectosPantalla.new()
		_pantalla.name = "EfectosPantalla"
		add_child(_pantalla)


func ajustar_a_nave() -> void:
	if nave == null:
		return
	var base: Basis = nave.basis_vuelo()
	_desfase = base * Vector3(0, ALTURA, DISTANCIA)
	_vel_desfase = Vector3.ZERO
	_arriba = base.y
	global_position = nave.global_position + _desfase


func _process(delta: float) -> void:
	if nave == null or not is_instance_valid(nave) or delta <= 0.0:
		return
	_tiempo += delta
	var vuelo: Vuelo = nave.vuelo
	var fraccion: float = vuelo.fraccion_velocidad()
	# B-007: con physics_interpolation la cámara lee transforms interpolados (nave y carril), no los del tick.
	var centro_nave: Vector3 = nave.get_global_transform_interpolated().origin
	var base: Basis = nave.get_global_transform_interpolated().basis.orthonormalized()
	var en_rail: bool = vuelo.modo == Vuelo.RAIL and nave.carril != null
	var local: Vector3
	var mirar: Vector3
	if en_rail:
		# En raíl la cámara sigue solo el 35 % del desplazamiento lateral: la nave se mueve por la pantalla.
		var carril_suave: Transform3D = nave.carril.get_global_transform_interpolated()
		var marco: Basis = carril_suave.basis.orthonormalized()
		var lateral: Vector3 = marco * Vector3(-vuelo.pos_rail.x * (1.0 - RAIL_SEGUIR), -vuelo.pos_rail.y * (1.0 - RAIL_SEGUIR), 0.0)
		local = marco * Vector3(0, RAIL_ALTURA, RAIL_DISTANCIA + maxf(fraccion, 0.0) * DISTANCIA_TURBO - vuelo.z_rail * 0.6) + lateral
		mirar = carril_suave.origin + marco * Vector3(vuelo.pos_rail.x * 0.7, vuelo.pos_rail.y * 0.7, -MIRA_ADELANTE * 1.5)
		_arriba = _arriba.lerp(marco.y, 1.0 - exp(-6.0 * delta)).normalized()
	else:
		var distancia: float = DISTANCIA + maxf(fraccion, 0.0) * DISTANCIA_TURBO
		local = base * Vector3(-vuelo.vel_angular.x * DESFASE_GIRO, ALTURA - vuelo.vel_angular.y * 0.6, distancia)
		mirar = centro_nave - base.z * (MIRA_ADELANTE + vuelo.velocidad * 0.12)
		_arriba = _arriba.lerp(base.y, 1.0 - exp(-5.0 * delta)).normalized()
	# Resorte críticamente amortiguado sobre el desfase (integración semi-implícita estable).
	var aceleracion: Vector3 = -2.0 * AMORTIGUACION * OMEGA * _vel_desfase - OMEGA * OMEGA * (_desfase - local)
	_vel_desfase += aceleracion * delta
	_desfase += _vel_desfase * delta
	var pide_atras: bool = nave.control != null and nave.control.vista_trasera
	_mezcla_trasera = move_toward(_mezcla_trasera, 1.0 if pide_atras else 0.0, delta * 5.5)
	var t_atras: float = _mezcla_trasera * _mezcla_trasera * (3.0 - 2.0 * _mezcla_trasera)
	var desfase_cam: Vector3 = _desfase
	if t_atras > 0.001:
		var ang_atras: float = t_atras * PI
		desfase_cam = desfase_cam.rotated(_arriba, ang_atras) + _arriba * (sin(ang_atras) * 2.4)
		mirar = centro_nave + (mirar - centro_nave).rotated(_arriba, ang_atras)
	var posicion: Vector3 = centro_nave + desfase_cam
	# v1.3: además de los golpes, el estrés (turbo, casco bajo, motor tocado, aturdimiento) mantiene un temblor leve que
	# respeta el ajuste de sacudida de Accesibilidad.
	var base_trauma: float = maxf(Efectos.trauma, nave.estres() * Ajustes.sacudida_camara())
	var trauma: float = base_trauma * base_trauma
	if trauma > 0.0:
		var sacudida: Vector3 = Vector3(
			_ruido_trauma(_tiempo, 0.7),
			_ruido_trauma(_tiempo, 2.3),
			_ruido_trauma(_tiempo, 4.1)
		)
		posicion += sacudida * TEMBLOR_POS * trauma
	global_position = posicion
	global_basis = Util3D.mirando(mirar - posicion, _arriba)
	if trauma > 0.0:
		rotate_object_local(Vector3.FORWARD, _ruido_trauma(_tiempo, 5.9) * TEMBLOR_ROT * trauma)
	var fov_objetivo: float = FOV_BASE + maxf(fraccion, 0.0) * (FOV_TURBO - FOV_BASE) + minf(fraccion, 0.0) * (FOV_BASE - FOV_FRENO)
	fov = lerpf(fov, fov_objetivo, 1.0 - exp(-FOV_RESPUESTA * delta))
	if _polvo != null:
		_mover_polvo(nave.velocidad_mundo, vuelo.velocidad, vuelo.turbo_activo)
	if _pantalla != null:
		var sobre: bool = nave.mision != null and nave.mision.marcador.combo >= 22
		_pantalla.actualizar(vuelo.velocidad, vuelo.turbo_activo, sobre)


static func _ruido_trauma(t: float, fase: float) -> float:
	var a: float = sin(t * 31.7 + fase) * 0.55
	var b: float = sin(t * 53.3 + fase * 2.1) * 0.30
	var c: float = cos(t * 83.9 + fase * 3.7) * 0.15
	return clampf(a + b + c, -1.0, 1.0)


func _crear_polvo() -> void:
	var multimalla: MultiMesh = MultiMesh.new()
	multimalla.transform_format = MultiMesh.TRANSFORM_3D
	multimalla.mesh = Mallas.obtener(&"polvo")
	multimalla.instance_count = _polvo_cantidad
	_polvo = MultiMeshInstance3D.new()
	_polvo.multimesh = multimalla
	_polvo.material_override = Materiales.obtener(&"polvo")
	_polvo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_polvo.top_level = true
	_polvo.custom_aabb = AABB(Vector3(-20000, -20000, -20000), Vector3(40000, 40000, 40000))
	add_child(_polvo)
	_motas.resize(_polvo_cantidad)
	# Posiciones fijas repartidas en la caja (patrón determinista, no es azar de juego).
	for i: int in range(_polvo_cantidad):
		var f: float = float(i)
		_motas[i] = Vector3(fposmod(f * 37.13, 1.0), fposmod(f * 0.6180339 + 0.3, 1.0), fposmod(f * 0.4142135 + 0.7, 1.0)) * POLVO_CAJA


## Motas fijas en el mundo que se repiten en una caja alrededor de la cámara; se estiran en la dirección
## del movimiento en proporción a la velocidad (líneas de velocidad más largas en turbo).
func _mover_polvo(vel_mundo: Vector3, rapidez: float, en_turbo: bool) -> void:
	var multimalla: MultiMesh = _polvo.multimesh
	var largo: float = clampf(rapidez * (0.065 if en_turbo else 0.038), 0.25, 9.5)
	var grosor: float = 0.038 if en_turbo else 0.05
	var orientacion: Basis = Util3D.mirando(vel_mundo if vel_mundo.length_squared() > 1.0 else -global_basis.z)
	var escala: Basis = orientacion * Basis.from_scale(Vector3(grosor, grosor, largo))
	var centro: Vector3 = global_position
	var mitad: Vector3 = Vector3.ONE * POLVO_CAJA * 0.5
	for i: int in range(_polvo_cantidad):
		var relativa: Vector3 = _motas[i] - centro + mitad
		relativa = Vector3(fposmod(relativa.x, POLVO_CAJA), fposmod(relativa.y, POLVO_CAJA), fposmod(relativa.z, POLVO_CAJA)) - mitad
		multimalla.set_instance_transform(i, Transform3D(escala, centro + relativa))
