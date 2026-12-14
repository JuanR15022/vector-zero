class_name Relampagos
extends Node3D
## Relámpagos de la tormenta (M4; GDD §7, §12.2): cada pocos segundos un rayo violeta en zigzag cae a lo lejos de la
## cámara y la escena entera parpadea (luz principal, luz ambiente y un destello puntual). Solo luz: sin daño ni efecto
## en el juego. RNG propio (no toca Juego.rng). Sin pantalla no molesta: cambia números y ya.

const ESPERA: Vector2 = Vector2(2.5, 7.0)
const DURACION: float = 0.4
const SEGMENTOS: int = 6

var luz_principal: DirectionalLight3D = null
var entorno: Environment = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _espera: float = 3.0
var _t: float = -1.0
var _energia_base: float = 1.0
var _ambiente_base: float = 1.0
var _destello: OmniLight3D
var _segmentos: Array[MeshInstance3D] = []


func configurar(luz: DirectionalLight3D, ambiente: Environment, semilla: int) -> void:
	luz_principal = luz
	entorno = ambiente
	_rng.seed = semilla
	_energia_base = luz.light_energy
	_ambiente_base = ambiente.ambient_light_energy


func _ready() -> void:
	_destello = OmniLight3D.new()
	_destello.light_color = Paleta.RAYO_VIOLETA
	_destello.omni_range = 600.0
	_destello.shadow_enabled = false
	_destello.visible = false
	add_child(_destello)
	for i: int in range(SEGMENTOS):
		var segmento: MeshInstance3D = MeshInstance3D.new()
		segmento.mesh = Mallas.obtener(&"caja")
		segmento.material_override = Materiales.obtener(&"rayo_violeta")
		segmento.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		segmento.visible = false
		add_child(segmento)
		_segmentos.append(segmento)


func _process(delta: float) -> void:
	if luz_principal == null or entorno == null:
		return
	if _t >= 0.0:
		_t += delta
		var k: float = exp(-_t * 7.0) * (0.75 + 0.25 * sin(_t * 70.0))
		luz_principal.light_energy = _energia_base + 2.6 * k
		entorno.ambient_light_energy = _ambiente_base + 1.4 * k
		_destello.light_energy = 9.0 * k
		if _t > DURACION:
			_apagar()
		return
	_espera -= delta
	if _espera <= 0.0:
		_disparar()


func _disparar() -> void:
	var camara: Camera3D = get_viewport().get_camera_3d()
	var origen: Vector3 = camara.global_position if camara != null else Vector3.ZERO
	var angulo: float = _rng.randf() * TAU
	var base: Vector3 = origen + Vector3(cos(angulo), 0.0, sin(angulo)) * _rng.randf_range(260.0, 520.0)
	var p: Vector3 = base + Vector3(0.0, 300.0, 0.0)
	for segmento: MeshInstance3D in _segmentos:
		var q: Vector3 = p + Vector3(_rng.randf_range(-35.0, 35.0), -450.0 / float(SEGMENTOS), _rng.randf_range(-35.0, 35.0))
		segmento.global_transform = Transform3D(Util3D.mirando(q - p) * Basis.from_scale(Vector3(2.2, 2.2, p.distance_to(q))), (p + q) * 0.5)
		segmento.visible = true
		p = q
	_destello.global_position = base + Vector3(0.0, 80.0, 0.0)
	_destello.visible = true
	_t = 0.0


func _apagar() -> void:
	_t = -1.0
	_espera = _rng.randf_range(ESPERA.x, ESPERA.y)
	luz_principal.light_energy = _energia_base
	entorno.ambient_light_energy = _ambiente_base
	_destello.visible = false
	for segmento: MeshInstance3D in _segmentos:
		segmento.visible = false
