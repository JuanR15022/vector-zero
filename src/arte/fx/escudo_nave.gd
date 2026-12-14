class_name EscudoNave
extends MeshInstance3D
## Domo de escudo alrededor del caza con Fresnel, rejilla hexagonal y onda centrada en el punto de impacto (GDD §2.4).
## En headless no crea malla ni shader.

const SHADER_ESCUDO: String = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded;

uniform vec3 color_escudo = vec3(0.12, 0.55, 1.0);
uniform vec3 punto_impacto = vec3(0.0, 0.0, -1.0);
uniform float impacto = 0.0;
uniform float recarga = 0.0;
uniform float tiempo = 0.0;

varying vec3 v_local;

void vertex() {
	v_local = normalize(VERTEX);
}

void fragment() {
	float ndv = abs(dot(NORMAL, VIEW));
	float fresnel = pow(1.0 - ndv, 2.6);
	float d_imp = dot(normalize(v_local), normalize(punto_impacto));
	float foco = smoothstep(0.15, 0.96, d_imp);
	float onda = sin(d_imp * 18.0 - tiempo * 16.0) * 0.5 + 0.5;
	float hex_a = abs(sin(v_local.x * 22.0 + v_local.y * 12.0));
	float hex_b = abs(cos(v_local.z * 22.0 - v_local.y * 14.0));
	float hex = smoothstep(0.55, 0.95, hex_a * hex_b);
	float pulso_rec = recarga * (0.45 + 0.55 * sin(tiempo * 8.0 + v_local.z * 4.0));
	float brillo = fresnel * (0.28 * pulso_rec + 0.65 * impacto) + foco * impacto * (0.65 + 0.35 * hex) + foco * onda * impacto * 0.3;
	float alfa = clamp(brillo, 0.0, 1.0);
	ALBEDO = color_escudo * (1.2 + 1.4 * impacto + 0.6 * hex * impacto);
	ALPHA = alfa;
}
"""

var _mat: ShaderMaterial = null
var _impacto: float = 0.0
var _pulso_recarga: float = 0.0
var _recargando: bool = false
var _tiempo: float = 0.0
var _punto: Vector3 = Vector3.FORWARD


func _ready() -> void:
	visible = false
	if DisplayServer.get_name() == "headless":
		return
	var esfera: SphereMesh = SphereMesh.new()
	esfera.radius = 1.0
	esfera.height = 2.0
	esfera.radial_segments = 20
	esfera.rings = 10
	mesh = esfera
	scale = Vector3(3.6, 2.0, 4.2)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader: Shader = Shader.new()
	shader.code = SHADER_ESCUDO
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	_mat.set_shader_parameter(&"color_escudo", Vector3(Paleta.AZUL_ESCUDO.r, Paleta.AZUL_ESCUDO.g, Paleta.AZUL_ESCUDO.b))
	material_override = _mat


func golpear(dir_local: Vector3, fuerza: float = 1.0) -> void:
	if _mat == null:
		return
	if dir_local.length_squared() > 0.0001:
		_punto = dir_local.normalized()
	else:
		_punto = Vector3.FORWARD
	_impacto = clampf(maxf(_impacto, fuerza), 0.0, 1.0)
	_mat.set_shader_parameter(&"punto_impacto", _punto)
	_mat.set_shader_parameter(&"impacto", _impacto)
	visible = true


func marcar_recarga(activa_recarga: bool) -> void:
	_recargando = activa_recarga
	if _recargando and _mat != null:
		visible = true


func _process(delta: float) -> void:
	if _mat == null or not visible:
		return
	_tiempo += delta
	_impacto = maxf(0.0, _impacto - delta * 2.8)
	var obj_rec: float = 1.0 if _recargando else 0.0
	_pulso_recarga = move_toward(_pulso_recarga, obj_rec, delta * 3.5)
	if _impacto <= 0.005 and _pulso_recarga <= 0.005:
		_impacto = 0.0
		_pulso_recarga = 0.0
		visible = false
		return
	_mat.set_shader_parameter(&"impacto", _impacto)
	_mat.set_shader_parameter(&"recarga", _pulso_recarga)
	_mat.set_shader_parameter(&"tiempo", _tiempo)
