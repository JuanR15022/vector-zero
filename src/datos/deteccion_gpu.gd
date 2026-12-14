class_name DatosGpu
extends RefCounted
## v1.2 · Detección del preset gráfico por la tarjeta de vídeo (primer arranque y botón "Volver a detectar" de Opciones).
## Las reglas se miran en orden, la primera que coincide gana; cada una es una expresión regular sobre "proveedor nombre"
## en minúsculas. Cada perfil: preset, escala 3D base (1,0 = la propia del preset), límite de fps (0 = sin límite) y un
## motivo corto. Si ninguna regla coincide manda el tipo de adaptador (RenderingDevice.DeviceType): integrada → bajo con 3D
## reducido, CPU/virtual → bajo con el 3D a la mitad, dedicada desconocida → medio.
## "bajo" es el perfil de las integradas: sin sombras, sin niebla volumétrica, sin SSAO/SSIL, sin MSAA (Ajustes.GRAFICOS).

## Tipos de adaptador (valores de RenderingDevice.DeviceType).
const TIPO_OTRO: int = 0
const TIPO_INTEGRADA: int = 1
const TIPO_DEDICADA: int = 2
const TIPO_VIRTUAL: int = 3
const TIPO_CPU: int = 4

## Opciones del límite de fps de Opciones (0 = sin límite).
const LIMITES_FPS: Array[int] = [30, 60, 90, 120, 144, 0]
## Escala de resolución 3D de Opciones (porcentaje): por debajo de 100 se reescala con FSR 1 (en Compatibilidad, bilineal).
const ESCALA_3D_MIN: int = 50
const ESCALA_3D_MAX: int = 100
const ESCALA_3D_PASO: int = 5

const REGLAS: Array[Dictionary] = [
	# Dibujo por software o máquinas virtuales: lo mínimo.
	{"patron": "llvmpipe|swiftshader|microsoft basic render|software|warp", "preset": &"bajo", "escala": 0.5, "fps": 30, "motivo": "GPU_MOTIVO_SOFTWARE"},
	# NVIDIA dedicadas (portátiles incluidas).
	{"patron": "rtx\\s*(40|50)\\d\\d", "preset": &"ultra", "escala": 1.0, "fps": 0, "motivo": "GPU_MOTIVO_POTENTE"},
	{"patron": "rtx\\s*(20|30)\\d\\d", "preset": &"alto", "escala": 1.0, "fps": 0, "motivo": "GPU_MOTIVO_POTENTE"},
	{"patron": "gtx\\s*(16\\d\\d|1070|1080|980|970)", "preset": &"medio", "escala": 1.0, "fps": 0, "motivo": "GPU_MOTIVO_MEDIA"},
	{"patron": "gtx\\s*(10[56]\\d|96\\d|95\\d)", "preset": &"medio", "escala": 0.85, "fps": 60, "motivo": "GPU_MOTIVO_MEDIA"},
	{"patron": "(geforce\\s*)?(mx\\s*\\d{3}|gt\\s*\\d{3,4}|gtx\\s*\\d{3}\\b|gtx\\s*[67]\\d\\d)", "preset": &"bajo", "escala": 0.85, "fps": 60, "motivo": "GPU_MOTIVO_BASICA"},
	# AMD dedicadas (las integradas 660M a 890M caen más abajo: tienen 3 dígitos y "m").
	{"patron": "radeon\\s*(rx\\s*)?(7[7-9]\\d\\d|9\\d\\d\\d)", "preset": &"ultra", "escala": 1.0, "fps": 0, "motivo": "GPU_MOTIVO_POTENTE"},
	{"patron": "radeon\\s*rx\\s*(6[6-9]\\d\\d|7[0-6]\\d\\d)", "preset": &"alto", "escala": 1.0, "fps": 0, "motivo": "GPU_MOTIVO_POTENTE"},
	{"patron": "radeon\\s*(rx\\s*)?(6[0-5]\\d\\d|[45]\\d\\d)", "preset": &"medio", "escala": 1.0, "fps": 0, "motivo": "GPU_MOTIVO_MEDIA"},
	# Intel dedicadas Arc (las "Arc Graphics" sin letra y número son la integrada de los Core Ultra).
	{"patron": "arc(\\(tm\\))?\\s*[ab]\\s*[57]\\d\\d", "preset": &"alto", "escala": 1.0, "fps": 0, "motivo": "GPU_MOTIVO_MEDIA"},
	{"patron": "arc(\\(tm\\))?\\s*[ab]\\s*[34]\\d\\d", "preset": &"medio", "escala": 0.85, "fps": 60, "motivo": "GPU_MOTIVO_MEDIA"},
	# Integradas modernas (Iris Xe, Arc de Core Ultra, Radeon 660M a 890M, Apple Silicon): bajo, con el 3D algo reducido.
	{"patron": "iris.*xe|intel.*arc(\\(tm\\))?\\s*graphics|radeon.*(6[0-9]0m|7[0-9]0m|8[0-9]0m)|apple\\s*m\\d",
		"preset": &"bajo", "escala": 0.85, "fps": 60, "motivo": "GPU_MOTIVO_INTEGRADA_MODERNA"},
	# Integradas antiguas: bajo con el 3D a un 60 %.
	{"patron": "intel.*(hd|uhd|iris)|vega\\s*\\d|radeon\\(tm\\)\\s*graphics|radeon.*r[2-7]\\b|amd\\s*radeon\\s*graphics",
		"preset": &"bajo", "escala": 0.6, "fps": 60, "motivo": "GPU_MOTIVO_INTEGRADA_ANTIGUA"},
]


## Perfil recomendado: {"preset": StringName, "escala": float, "fps": int, "motivo": clave de traducción, "regla": índice (-1 =
## por tipo de adaptador o sin datos)}. Con el nombre vacío (headless, sin GPU) no se cambia nada: medio, escala del preset.
static func perfil(nombre: String, proveedor: String = "", tipo: int = TIPO_OTRO) -> Dictionary:
	var texto: String = (proveedor + " " + nombre).strip_edges().to_lower()
	if texto.is_empty():
		return {"preset": &"medio", "escala": 1.0, "fps": 0, "motivo": "GPU_MOTIVO_DESCONOCIDA", "regla": -1}
	for i: int in range(REGLAS.size()):
		var regla: Dictionary = REGLAS[i]
		var expresion: RegEx = RegEx.create_from_string(String(regla["patron"]))
		if expresion != null and expresion.search(texto) != null:
			return {"preset": regla["preset"], "escala": float(regla["escala"]), "fps": int(regla["fps"]),
				"motivo": String(regla["motivo"]), "regla": i}
	match tipo:
		TIPO_CPU, TIPO_VIRTUAL:
			return {"preset": &"bajo", "escala": 0.5, "fps": 30, "motivo": "GPU_MOTIVO_SOFTWARE", "regla": -1}
		TIPO_INTEGRADA:
			return {"preset": &"bajo", "escala": 0.75, "fps": 60, "motivo": "GPU_MOTIVO_INTEGRADA_MODERNA", "regla": -1}
		TIPO_DEDICADA:
			return {"preset": &"medio", "escala": 1.0, "fps": 0, "motivo": "GPU_MOTIVO_MEDIA", "regla": -1}
	return {"preset": &"medio", "escala": 1.0, "fps": 0, "motivo": "GPU_MOTIVO_DESCONOCIDA", "regla": -1}
