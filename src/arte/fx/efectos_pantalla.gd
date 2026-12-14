class_name EfectosPantalla
extends CanvasLayer
## Desenfoque radial leve de velocidad y tinte de sobrecarga por shader de pantalla (GDD §2.3, §13.2).
## Solo activo en preset medio/alto cuando Ajustes.motion_blur() está habilitado; no-op seguro en headless.

const RUTA_SHADER: String = "res://src/arte/shaders/pantalla_velocidad.gdshader"

## v1.2 · Foco (cámara lenta al fijar): fuerza 0..1 del tinte frío de los bordes (la escribe Foco).
static var foco_nivel: float = 0.0

var _tinte: TextureRect = null
var _rect: ColorRect = null
var _mat: ShaderMaterial = null
var _intensidad_actual: float = 0.0
var _permitido: bool = true


func _ready() -> void:
	layer = 1
	# Sigue en pausa: así el tinte del foco se apaga con el resto (Foco lo suelta al pausar).
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		visible = false
		return
	_crear_tinte()
	var shader: Shader = load(RUTA_SHADER) as Shader
	if shader == null:
		visible = false
		return
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	_rect = ColorRect.new()
	_rect.name = "VelocidadShader"
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _mat
	_rect.visible = false
	add_child(_rect)
	_refrescar_permiso()
	if not Ajustes.cambiado.is_connected(_al_cambiar_ajuste):
		Ajustes.cambiado.connect(_al_cambiar_ajuste)


## Viñeteado frío del foco: textura radial (centro transparente, bordes tintados), sin shader. Solo cambia su opacidad.
func _crear_tinte() -> void:
	var gradiente: Gradient = Gradient.new()
	var color: Color = DatosFoco.TINTE_COLOR
	gradiente.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gradiente.colors = PackedColorArray([Color(color, 0.0), Color(color, 0.0), Color(color, DatosFoco.TINTE_ALFA)])
	var textura: GradientTexture2D = GradientTexture2D.new()
	textura.gradient = gradiente
	textura.fill = GradientTexture2D.FILL_RADIAL
	textura.fill_from = Vector2(0.5, 0.5)
	textura.fill_to = Vector2(1.0, 0.5)
	textura.width = 128
	textura.height = 128
	_tinte = TextureRect.new()
	_tinte.name = "TinteFoco"
	_tinte.texture = textura
	_tinte.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tinte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tinte.stretch_mode = TextureRect.STRETCH_SCALE
	_tinte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tinte.visible = false
	add_child(_tinte)


func _process(_delta: float) -> void:
	if _tinte == null:
		return
	var alfa: float = clampf(foco_nivel, 0.0, 1.0)
	_tinte.visible = alfa > 0.004
	if _tinte.visible:
		_tinte.modulate.a = alfa


func _exit_tree() -> void:
	foco_nivel = 0.0
	if Ajustes.cambiado.is_connected(_al_cambiar_ajuste):
		Ajustes.cambiado.disconnect(_al_cambiar_ajuste)


func _al_cambiar_ajuste(clave: String) -> void:
	if clave == "preset" or clave == "motion_blur":
		_refrescar_permiso()


func _refrescar_permiso() -> void:
	_permitido = DisplayServer.get_name() != "headless" and Ajustes.preset() != &"bajo" and Ajustes.motion_blur()
	if not _permitido and _rect != null:
		_intensidad_actual = 0.0
		_rect.visible = false


func actualizar(rapidez: float, en_turbo: bool, sobrecarga: bool) -> void:
	if _rect == null or _mat == null or not _permitido:
		return
	var objetivo: float = 0.0
	if rapidez > 70.0:
		objetivo = clampf((rapidez - 70.0) / 35.0, 0.0, 1.0)
		if en_turbo:
			objetivo = clampf(objetivo * 1.15, 0.0, 0.85)
		else:
			objetivo = minf(objetivo, 0.65)
	_intensidad_actual = lerpf(_intensidad_actual, objetivo, 0.18)
	if _intensidad_actual <= 0.01 and objetivo <= 0.01:
		_intensidad_actual = 0.0
		_rect.visible = false
		return
	_rect.visible = true
	_mat.set_shader_parameter(&"intensidad", _intensidad_actual)
	_mat.set_shader_parameter(&"aberracion", 0.0045 if en_turbo else 0.0025)
	var col_tinte: Color = Paleta.AMARILLO_BALIZA if sobrecarga else Paleta.CIAN_PULSO
	_mat.set_shader_parameter(&"tinte", Vector3(col_tinte.r, col_tinte.g, col_tinte.b))
