class_name VinetaDano
extends ColorRect
## Viñeta radial de daño por shader (pantalla_vineta): roja y suave, solo en esquinas/bordes. Sube con el daño reciente
## (Efectos.vineta_dano, que se apaga en ~0,6 s) y late suave con el casco bajo. También pinta el destello de pantalla
## (Efectos.destello_*), concentrado en los bordes para que no lave la imagen. No-op en headless.

const RUTA_SHADER: String = "res://src/arte/shaders/pantalla_vineta.gdshader"
## Por debajo de esta fracción de casco la viñeta late aunque no haya daño reciente.
const CASCO_BAJO: float = 0.25

## Nave cuyo casco se vigila (la pone el HUD).
var nave: Nave = null
var _mat: ShaderMaterial = null
var _tiempo: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color(0.0, 0.0, 0.0, 0.0)
	visible = false
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	var shader: Shader = load(RUTA_SHADER) as Shader
	if shader == null:
		set_process(false)
		return
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	material = _mat


## Intensidad de la viñeta (0..1) para un daño reciente y una fracción de casco dadas; `tiempo` hace latir el casco bajo.
static func intensidad(dano_reciente: float, fraccion_casco: float, tiempo: float) -> float:
	var valor: float = clampf(dano_reciente, 0.0, 1.0)
	if fraccion_casco < CASCO_BAJO:
		var gravedad: float = 1.0 - clampf(fraccion_casco / CASCO_BAJO, 0.0, 1.0)
		valor = maxf(valor, 0.16 + 0.14 * gravedad + 0.08 * absf(sin(tiempo * 4.0)))
	return valor


func _process(delta: float) -> void:
	_tiempo += delta
	var fraccion: float = 1.0
	if is_instance_valid(nave) and nave.activa and nave.salud != null and nave.salud.vida_max > 0.0:
		fraccion = nave.salud.vida / nave.salud.vida_max
	var valor: float = intensidad(Efectos.vineta_dano, fraccion, _tiempo)
	var destello: float = Efectos.destello_alfa
	visible = valor > 0.01 or destello > 0.005
	if not visible or _mat == null:
		return
	_mat.set_shader_parameter(&"intensidad", valor)
	var cd: Color = Efectos.destello_color
	cd.a = destello
	_mat.set_shader_parameter(&"destello", cd)
	if size.y > 1.0:
		_mat.set_shader_parameter(&"aspecto", size.x / size.y)
