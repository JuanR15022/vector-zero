extends Node
## Ajustes: volúmenes por bus, preset gráfico, pantalla completa/VSync/motion blur, sensibilidad, invertir Y,
## remapeo completo de teclado/ratón/mando e idioma (ARQUITECTURA §2, GDD §13.3).
## v1.2: detección del preset por la GPU en el primer arranque, límite de fps, escala 3D propia, brillo y contraste,
## contador de fps, seguridad en el renderizador de Compatibilidad (OpenGL), volumen de interfaz, invertir X y la
## accesibilidad (texto, subtítulos, daltonismo, destellos, sacudida, modo asistido, pausa automática).

signal cambiado(clave: String)

const BUSES: Array[StringName] = [&"Master", &"Musica", &"Efectos", &"Voces"]
## v1.2: la interfaz no es un bus; su volumen es un factor que Sonido aplica a los sonidos ui_* (volumen_interfaz_db).
const VOLUMEN_INTERFAZ_DEFECTO: float = 1.0
## Brillo y contraste del Environment (1 = sin cambio).
const IMAGEN_MIN: float = 0.8
const IMAGEN_MAX: float = 1.3
## Método de render con el que no existen niebla volumétrica, SSAO, SSIL, SDFGI ni SSR (--rendering-method gl_compatibility).
const METODO_COMPATIBILIDAD: String = "gl_compatibility"
## Segundos que el cartel de "guardado recuperado" está en pantalla.
const AVISO_GUARDADO_SEGUNDOS: float = 7.0
const ACCIONES_REMAP: Array[StringName] = [
	&"cabeceo_arriba", &"cabeceo_abajo", &"guinada_izq", &"guinada_der",
	&"mira_arriba", &"mira_abajo", &"mira_izq", &"mira_der",
	&"disparo", &"misil", &"barrel", &"roll_izq", &"roll_der",
	&"turbo", &"freno", &"vuelta", &"especial", &"habilidad", &"bengalas", &"vista_trasera", &"pausa", &"reiniciar",
]
const ZONA_MUERTA_MANDO: float = 0.15
const ZONA_MINIMA: float = 0.05
const ZONA_MAXIMA: float = 0.40
## Render por preset (GDD §13.2; "escala" es la del preset: Opciones la puede retocar con "escala_3d", ver escala_base(); fase 9B: "ultra" pensado para la RTX 4060, decidido con tools/perf.sh, docs/QA.md).
## escala: escala 3D · msaa: 0/2/4 · taa · aniso: 0..4 (1×..16×) · sombras: tamaño del atlas direccional ·
## cascadas: 0 (sin sombras), 2 o 4 · sombra_suave: calidad del filtro 0..5 · vol: niebla volumétrica · vol_tam: rejilla
## de la niebla volumétrica · vol_factor: densidad respecto al dato de la misión · ssao / ssil / sdfgi / ssr ·
## glow_bicubico · lod: umbral de LOD de mallas (más bajo = más detalle) · fxaa: antialias de pantalla (v1.4: Medio
## sin MSAA por rendimiento en gráficas integradas; FXAA recupera los bordes casi gratis).
const GRAFICOS: Dictionary = {
	&"bajo": {"escala": 0.85, "msaa": 0, "taa": false, "aniso": 1, "sombras": 1024, "cascadas": 0, "sombra_suave": 1,
		"vol": false, "vol_tam": 64, "vol_factor": 0.0, "ssao": false, "ssil": false, "sdfgi": false, "ssr": false,
		"glow_bicubico": false, "lod": 2.0, "fxaa": false},
	&"medio": {"escala": 1.0, "msaa": 0, "taa": false, "aniso": 2, "sombras": 1024, "cascadas": 1, "sombra_suave": 1,
		"vol": false, "vol_tam": 64, "vol_factor": 0.0, "ssao": false, "ssil": false, "sdfgi": false, "ssr": false,
		"glow_bicubico": false, "lod": 1.25, "fxaa": true},
	&"alto": {"escala": 1.0, "msaa": 4, "taa": false, "aniso": 3, "sombras": 4096, "cascadas": 4, "sombra_suave": 3,
		"vol": true, "vol_tam": 64, "vol_factor": 0.45, "ssao": true, "ssil": false, "sdfgi": false, "ssr": false,
		"glow_bicubico": true, "lod": 1.0, "fxaa": false},
	&"ultra": {"escala": 1.0, "msaa": 4, "taa": false, "aniso": 4, "sombras": 8192, "cascadas": 4, "sombra_suave": 4,
		"vol": true, "vol_tam": 128, "vol_factor": 0.45, "ssao": true, "ssil": true, "sdfgi": false, "ssr": false,
		"glow_bicubico": true, "lod": 0.5, "fxaa": false},
}
const PRESETS_GRAFICOS: Array[StringName] = [&"bajo", &"medio", &"alto", &"ultra"]
## Modo de ventana (v1.1): ventana, pantalla completa sin bordes (la de siempre de Godot: ventana del tamaño del monitor)
## y pantalla completa exclusiva. Por defecto, sin bordes a la resolución nativa del monitor.
const MODOS_VENTANA: Array[StringName] = [&"ventana", &"sin_bordes", &"exclusiva"]
const MODO_VENTANA_DEFECTO: StringName = &"sin_bordes"
const RESOLUCION_NATIVA: String = "nativa"
## Resoluciones que se ofrecen además de la nativa (solo las que caben en el monitor). En ventana es el tamaño de la
## ventana; en pantalla completa, la resolución a la que se dibuja el 3D (la interfaz sigue nítida a la nativa).
const RESOLUCIONES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440),
	Vector2i(3840, 2160)]
## Escala 3D mínima al bajar la resolución en pantalla completa.
const ESCALA_RESOLUCION_MIN: float = 0.5
## Escala 3D final mínima (la propia por la de la resolución).
const ESCALA_3D_FINAL_MIN: float = 0.25
## Argumentos del motor o del juego con los que no se toca el modo de ventana (herramientas, bot, capturas).
const ARGS_VENTANA_FIJA: Array[String] = ["--windowed", "-w", "--resolution", "--fullscreen", "-f", "--maximized", "-m", "--position"]
const ARGS_JUEGO_VENTANA_FIJA: Array[String] = ["--bot", "--perf", "--jefe=", "--cine=", "--capturas=", "--ventana"]

var valores: Dictionary = {}
## Preset forzado por argumento `-- --preset=bajo|medio|alto|ultra` (capturas/perf): no se guarda en los ajustes.
var _preset_forzado: StringName = &""
## Retoques de render por argumento `-- --grafico=ssr:true,msaa:2` (tools/perf.sh, tabla coste/beneficio): no se guardan.
var _grafico_forzado: Dictionary = {}
## Último render global aplicado (aplicar_render_global).
var _render_global: Dictionary = {}
var _teclas_defecto: Dictionary = {}
## Con herramientas (bot, perf, capturas) o si la línea de comandos ya fija la ventana, el modo guardado no se aplica.
var _ventana_fija: bool = false
## Opciones lo apaga mientras captura una tecla para remapear (F11 o Alt+Enter se asignan en vez de alternar la pantalla).
var atajos_pantalla: bool = true
## Pruebas: simula otro método de render ("gl_compatibility", "forward_plus"...). Vacío = el real del motor.
var metodo_simulado: String = ""
var _entornos: Array = []
var _capa_fps: CanvasLayer = null
var _etiqueta_fps: Label = null
var _reloj_fps: float = 0.0
var _capa_aviso: CanvasLayer = null


func _ready() -> void:
	# Los atajos de pantalla completa (Alt+Enter, F11) también valen con el juego en pausa.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ventana_fija = ventana_fija_por_args(OS.get_cmdline_args(), OS.get_cmdline_user_args())
	_capturar_teclas_defecto()
	valores = Guardado.datos["ajustes"]
	_aplicar_idioma_interno(String(valores.get("idioma", "es")), true)
	# Primer arranque (sin ningún guardado): el preset se elige según la tarjeta de vídeo. Solo con pantalla y sin
	# herramientas (bot, perf, capturas) ni preset forzado por argumento.
	if Guardado.primer_arranque and not _ventana_fija and _preset_forzado == &"" and DisplayServer.get_name() != "headless":
		aplicar_deteccion()
	aplicar_render_global()
	_preparar_buses()
	aplicar_pantalla()
	aplicar_limite_fps()
	aplicar_remapeo()
	set_process(false)
	_actualizar_contador_fps()
	_aplicar_texto_tema()
	if Guardado.recuperado_de_bak:
		_mostrar_aviso_guardado()


func sensibilidad() -> float:
	return clampf(float(valores.get("sensibilidad", 1.0)), 0.2, 3.0)


func invertir_y() -> bool:
	return bool(valores.get("invertir_y", false))


## v1.2: invertir también el eje horizontal (guiñada) del ratón y del stick.
func invertir_x() -> bool:
	return bool(valores.get("invertir_x", false))


func zona_muerta_mando() -> float:
	return clampf(float(valores.get("zona_muerta_mando", ZONA_MUERTA_MANDO)), ZONA_MINIMA, ZONA_MAXIMA)


func vibracion_mando() -> bool:
	return bool(valores.get("vibracion_mando", true))


func fuerza_vibracion_mando() -> float:
	return clampf(float(valores.get("fuerza_vibracion_mando", 1.0)), 0.0, 1.0)


## Nivel de calidad para efectos, partículas y distancia de dibujo: bajo / medio / alto. "Ultra (NVIDIA)" se comporta
## como alto en todo eso (solo cambia el render: ver preset_grafico() y GRAFICOS).
func preset() -> StringName:
	var nivel: StringName = preset_grafico()
	return &"alto" if nivel == &"ultra" else nivel


## Preset gráfico elegido tal cual: bajo / medio / alto / ultra.
func preset_grafico() -> StringName:
	var nivel: StringName = _preset_forzado
	if nivel == &"":
		nivel = StringName(String(valores.get("preset", "medio")))
	return nivel if GRAFICOS.has(nivel) else &"medio"


## Valor de render del preset actual (o del `nivel` dado), ver GRAFICOS.
func grafico(clave: String, nivel: StringName = &"") -> Variant:
	if GRAFICOS.has(nivel):
		return GRAFICOS[nivel][clave]
	return ficha_grafica()[clave]


## Ficha de render del preset actual, con los retoques de `-- --grafico=clave:valor,...` (solo mediciones de perf).
func ficha_grafica() -> Dictionary:
	var ficha: Dictionary = (GRAFICOS[preset_grafico()] as Dictionary).duplicate()
	ficha["escala"] = escala_base()
	ficha.merge(_grafico_forzado, true)
	if es_compatibilidad():
		# OpenGL (gl_compatibility) no tiene niebla volumétrica, SSAO, SSIL, SDFGI, SSR ni TAA: se apagan aquí para que
		# todo el juego (Entorno, precalentado, pruebas) lea la misma ficha.
		for clave: String in ["vol", "ssao", "ssil", "sdfgi", "ssr", "taa"]:
			ficha[clave] = false
		ficha["vol_factor"] = 0.0
	return ficha


## Método de render en uso ("forward_plus", "mobile" o "gl_compatibility"). Se fuerza con `--rendering-method gl_compatibility`
## y es el que el motor elige solo si Vulkan/D3D12 no están disponibles (project.godot: rendering_device/fallback_to_opengl3).
func metodo_render() -> String:
	if not metodo_simulado.is_empty():
		return metodo_simulado
	return RenderingServer.get_current_rendering_method()


func es_compatibilidad() -> bool:
	return metodo_render() == METODO_COMPATIBILIDAD


## Escala 3D propia (v1.2): la elegida en Opciones (50 a 100 %) o, si no se tocó, la del preset. Un preset forzado por
## argumento o un retoque `--grafico=escala:` mandan sobre la elección.
func escala_base() -> float:
	if _grafico_forzado.has("escala"):
		return float(_grafico_forzado["escala"])
	var del_preset: float = float(GRAFICOS[preset_grafico()]["escala"])
	if _preset_forzado != &"" or not valores.has("escala_3d"):
		return del_preset
	return clampf(float(valores["escala_3d"]) / 100.0, float(DatosGpu.ESCALA_3D_MIN) / 100.0, 1.0)


func escala_3d_porcentaje() -> int:
	return roundi(escala_base() * 100.0)


## Límite de fps (0 = sin límite), una de DatosGpu.LIMITES_FPS.
func limite_fps() -> int:
	var elegido: int = int(valores.get("limite_fps", 0))
	return elegido if elegido in DatosGpu.LIMITES_FPS else 0


func aplicar_limite_fps() -> void:
	if DisplayServer.get_name() == "headless" or _ventana_fija:
		return
	Engine.max_fps = limite_fps()


func mostrar_fps() -> bool:
	return bool(valores.get("mostrar_fps", false))


func brillo() -> float:
	return clampf(float(valores.get("brillo", 1.0)), IMAGEN_MIN, IMAGEN_MAX)


func contraste() -> float:
	return clampf(float(valores.get("contraste", 1.0)), IMAGEN_MIN, IMAGEN_MAX)


## Guarda el Environment de la misión para ponerle el brillo y el contraste (también en vivo desde Opciones).
## `contraste_base`: el contraste de la propia misión; `ajuste_base`: si la misión ya activaba el ajuste de color.
func registrar_entorno(entorno: Environment, contraste_base: float, ajuste_base: bool) -> void:
	entorno.set_meta(&"contraste_base", contraste_base)
	entorno.set_meta(&"ajuste_base", ajuste_base)
	_entornos = _entornos.filter(func(r: WeakRef) -> bool: return r.get_ref() != null)
	_entornos.append(weakref(entorno))
	aplicar_imagen(entorno)


func aplicar_imagen(entorno: Environment) -> void:
	var propio: float = brillo()
	var por_usuario: float = contraste()
	entorno.adjustment_brightness = propio
	entorno.adjustment_contrast = float(entorno.get_meta(&"contraste_base", 1.0)) * por_usuario
	entorno.adjustment_enabled = bool(entorno.get_meta(&"ajuste_base", false)) or not is_equal_approx(propio, 1.0) \
		or not is_equal_approx(por_usuario, 1.0)


## v1.4: al cambiar de preset en vivo, el cielo de la misión en curso ajusta su calidad y su radiancia (como Cielo.crear).
func _reaplicar_cielo() -> void:
	for referencia: Variant in _entornos:
		var entorno: Environment = (referencia as WeakRef).get_ref() as Environment
		if entorno == null or entorno.sky == null:
			continue
		var material: ShaderMaterial = entorno.sky.sky_material as ShaderMaterial
		if material != null:
			material.set_shader_parameter(&"calidad_cielo", Cielo.calidad_por_preset(preset()))
		entorno.sky.radiance_size = Sky.RADIANCE_SIZE_128 if preset() == &"alto" else Sky.RADIANCE_SIZE_64


func _reaplicar_imagen() -> void:
	_entornos = _entornos.filter(func(r: WeakRef) -> bool: return r.get_ref() != null)
	for referencia: Variant in _entornos:
		var entorno: Environment = (referencia as WeakRef).get_ref() as Environment
		if entorno != null:
			aplicar_imagen(entorno)


## Detección por la tarjeta de vídeo (DatosGpu): {"preset", "escala", "fps", "motivo", "regla", "gpu"}.
func deteccion_actual() -> Dictionary:
	return deteccion_de(RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor(),
		int(RenderingServer.get_video_adapter_type()))


func deteccion_de(nombre: String, proveedor: String, tipo: int) -> Dictionary:
	var perfil: Dictionary = DatosGpu.perfil(nombre, proveedor, tipo)
	perfil["gpu"] = nombre.strip_edges()
	return perfil


## Aplica un perfil detectado (el del hardware si no se pasa ninguno): preset, escala 3D, límite de fps. Primer arranque
## y botón "Volver a detectar".
func aplicar_deteccion(perfil: Dictionary = {}) -> Dictionary:
	var elegido: Dictionary = perfil if not perfil.is_empty() else deteccion_actual()
	var nivel: StringName = StringName(elegido["preset"])
	valores["preset"] = String(nivel if GRAFICOS.has(nivel) else &"medio")
	var escala: float = float(elegido["escala"])
	if absf(escala - float(GRAFICOS[preset_grafico()]["escala"])) > 0.001:
		valores["escala_3d"] = clampi(roundi(escala * 100.0), DatosGpu.ESCALA_3D_MIN, DatosGpu.ESCALA_3D_MAX)
	else:
		valores.erase("escala_3d")
	valores["limite_fps"] = int(elegido["fps"])
	valores["gpu_detectada"] = String(elegido.get("gpu", ""))
	aplicar_render_global()
	_aplicar_escala_raiz()
	aplicar_limite_fps()
	Guardado.guardar()
	cambiado.emit("preset")
	return elegido


func _aplicar_escala_raiz() -> void:
	if is_inside_tree():
		aplicar_escala_3d(get_tree().root)


# --- v1.2: audio, versión y accesibilidad -------------------------------------------------------------------------

## Factor (0 a 1) del volumen de los sonidos de interfaz (ui_*), por encima del bus de Efectos.
func volumen_interfaz() -> float:
	return clampf(float(valores.get("vol_interfaz", VOLUMEN_INTERFAZ_DEFECTO)), 0.0, 1.0)


func volumen_interfaz_db() -> float:
	return linear_to_db(volumen_interfaz()) if volumen_interfaz() > 0.001 else -80.0


## v1.4 · Copiloto (DatosCopiloto): volumen propio (0 a 1, dentro del bus de Voces) y nivel de avisos
## (0 apagado, 1 solo lo esencial, 2 completo).
func volumen_copiloto() -> float:
	return clampf(float(valores.get("vol_copiloto", DatosCopiloto.VOLUMEN_DEFECTO)), 0.0, 1.0)


func copiloto_nivel() -> int:
	return clampi(int(valores.get("copiloto_nivel", DatosCopiloto.NIVEL_DEFECTO)), DatosCopiloto.NIVEL_APAGADO, DatosCopiloto.NIVEL_COMPLETO)


## Versión del juego ("1.3.0"): project.godot › application/config/version.
func version() -> String:
	return String(ProjectSettings.get_setting("application/config/version", "0.0.0"))


## Factor del texto de la interfaz: 1,0 / 1,15 / 1,3 (DatosAccesibilidad.TEXTO_ESCALAS).
func escala_texto() -> float:
	return _cercano(float(valores.get("tamano_texto", 100)) / 100.0, DatosAccesibilidad.TEXTO_ESCALAS)


func subtitulos_escala() -> float:
	return _cercano(float(valores.get("subtitulos_tamano", 100)) / 100.0, DatosAccesibilidad.SUBTITULOS_ESCALAS)


## v1.2: subtítulos grandes abajo (HUD y cinemáticas) encendidos o apagados (Accesibilidad). Por defecto, encendidos.
func subtitulos_activos() -> bool:
	return bool(valores.get("subtitulos", true))


func subtitulos_fondo_opaco() -> bool:
	return bool(valores.get("subtitulos_fondo", false))


## Modo para daltonismo: ninguno | protanopia | deuteranopia | tritanopia.
func daltonismo() -> StringName:
	var modo: StringName = StringName(String(valores.get("daltonismo", "ninguno")))
	return modo if modo in DatosAccesibilidad.DALTONISMO_MODOS else &"ninguno"


## Color de un bando (&"enemigo", &"aliado", &"objetivo", &"peligro") según el modo de daltonismo. El radar y los
## marcadores deben pedir aquí sus colores (con el modo "ninguno" son los de siempre).
func color_bando(bando: StringName) -> Color:
	return DatosAccesibilidad.color_bando(daltonismo(), bando)


func reducir_destellos() -> bool:
	return bool(valores.get("reducir_destellos", false))


## Factor (0 a 1) del temblor de cámara: Efectos.agregar_trauma lo aplica.
func sacudida_camara() -> float:
	return clampf(float(valores.get("sacudida_camara", DatosAccesibilidad.SACUDIDA_DEFECTO * 100.0)) / 100.0, 0.0, 1.0)


## v1.2: fuerza del foco (cámara lenta al fijar misiles), 0 (apagado) a 1. Los guardados viejos sin la clave usan el defecto.
func foco_intensidad() -> float:
	return clampf(float(valores.get("foco_intensidad", DatosFoco.INTENSIDAD_DEFECTO)) / 100.0, 0.0, 1.0)


func modo_asistido() -> bool:
	return bool(valores.get("modo_asistido", false))


## Multiplicador del daño que recibe la nave del jugador (1 sin modo asistido).
func factor_dano_recibido() -> float:
	return DatosAccesibilidad.ASISTIDO_FACTOR_DANO if modo_asistido() else 1.0


func pausa_automatica() -> bool:
	return bool(valores.get("pausa_automatica", true))


## Pausar solos al perder el foco o desconectarse el mando: nunca sin pantalla, con herramientas (bot, perf, capturas) ni
## si el jugador lo apagó.
func pausa_automatica_permitida() -> bool:
	return DisplayServer.get_name() != "headless" and not _ventana_fija and pausa_automatica()


## El guardado de esta sesión salió de la copia .bak (el cartel ya se muestra solo al arrancar).
func guardado_recuperado() -> bool:
	return Guardado.recuperado_de_bak


static func _cercano(valor: float, lista: Array[float]) -> float:
	var mejor: float = lista[0]
	for opcion: float in lista:
		if absf(opcion - valor) < absf(mejor - valor):
			mejor = opcion
	return mejor


func _aplicar_texto_tema() -> void:
	TemaUI.aplicar_escala_texto(escala_texto())


## Contador de fps (esquina superior derecha): se crea la primera vez que se activa.
func _actualizar_contador_fps() -> void:
	var quiere: bool = mostrar_fps()
	if quiere and _capa_fps == null:
		_capa_fps = CanvasLayer.new()
		_capa_fps.name = "ContadorFps"
		_capa_fps.layer = 120
		_etiqueta_fps = Label.new()
		_etiqueta_fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_etiqueta_fps.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_etiqueta_fps.offset_left = -170.0
		_etiqueta_fps.offset_right = -18.0
		_etiqueta_fps.offset_top = 10.0
		_etiqueta_fps.offset_bottom = 40.0
		_etiqueta_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_etiqueta_fps.add_theme_font_size_override("font_size", 20)
		_etiqueta_fps.add_theme_color_override("font_color", TemaUI.VERDE)
		_etiqueta_fps.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
		_etiqueta_fps.add_theme_constant_override("outline_size", 4)
		_capa_fps.add_child(_etiqueta_fps)
		add_child(_capa_fps)
	if _capa_fps != null:
		_capa_fps.visible = quiere
	_reloj_fps = 0.0
	set_process(quiere)


func _process(delta: float) -> void:
	_reloj_fps -= delta
	if _reloj_fps <= 0.0 and _etiqueta_fps != null:
		_reloj_fps = 0.25
		_etiqueta_fps.text = tr("OPC_FPS_CONTADOR") % roundi(Engine.get_frames_per_second())


## Cartel de "guardado recuperado": unos segundos, arriba al centro, sobre cualquier pantalla.
func _mostrar_aviso_guardado() -> void:
	if DisplayServer.get_name() == "headless" or _capa_aviso != null:
		return
	_capa_aviso = CanvasLayer.new()
	_capa_aviso.name = "AvisoGuardado"
	_capa_aviso.layer = 125
	add_child(_capa_aviso)
	var panel: PanelContainer = PanelContainer.new()
	panel.theme = TemaUI.obtener()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var etiqueta: Label = Label.new()
	etiqueta.text = tr("AVISO_GUARDADO_BAK")
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.custom_minimum_size = Vector2(620.0, 0.0)
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.add_theme_color_override("font_color", TemaUI.AMARILLO)
	panel.add_child(etiqueta)
	_capa_aviso.add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.offset_top = 24.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var movimiento: Tween = panel.create_tween()
	movimiento.tween_interval(AVISO_GUARDADO_SEGUNDOS)
	movimiento.tween_property(panel, "modulate:a", 0.0, 0.6)
	movimiento.tween_callback(func() -> void:
		if is_instance_valid(_capa_aviso):
			_capa_aviso.queue_free()
		_capa_aviso = null
	)


## Compatibilidad con la v1 (casilla "Pantalla completa"): cierto en cualquiera de los dos modos de pantalla completa.
func pantalla_completa() -> bool:
	return modo_ventana() != &"ventana"


## Modo de ventana elegido: ventana | sin_bordes | exclusiva.
func modo_ventana() -> StringName:
	var modo: StringName = StringName(String(valores.get("modo_ventana", MODO_VENTANA_DEFECTO)))
	return modo if modo in MODOS_VENTANA else MODO_VENTANA_DEFECTO


## Resolución elegida: "nativa" o "ANCHOxALTO" (una de RESOLUCIONES).
func resolucion() -> String:
	var elegida: String = String(valores.get("resolucion", RESOLUCION_NATIVA))
	return elegida if leer_resolucion(elegida) != Vector2i.ZERO else RESOLUCION_NATIVA


static func texto_resolucion(tam: Vector2i) -> String:
	return "%dx%d" % [tam.x, tam.y]


## "1920x1080" -> Vector2i(1920, 1080) si está en RESOLUCIONES; si no (o "nativa"), Vector2i.ZERO.
static func leer_resolucion(texto: String) -> Vector2i:
	var partes: PackedStringArray = texto.split("x")
	if partes.size() != 2 or not partes[0].is_valid_int() or not partes[1].is_valid_int():
		return Vector2i.ZERO
	var tam: Vector2i = Vector2i(partes[0].to_int(), partes[1].to_int())
	return tam if tam in RESOLUCIONES else Vector2i.ZERO


## Opciones del selector de resolución para un monitor de `pantalla` píxeles: "nativa" y las de la lista que caben.
static func resoluciones_disponibles(pantalla: Vector2i) -> Array[String]:
	var lista: Array[String] = [RESOLUCION_NATIVA]
	for tam: Vector2i in RESOLUCIONES:
		if tam.x <= pantalla.x and tam.y <= pantalla.y and tam != pantalla:
			lista.append(texto_resolucion(tam))
	return lista


## Qué hacer con la ventana para un modo, una resolución y un monitor: {"modo": DisplayServer.WindowMode, "tam": tamaño de
## la ventana (en pantalla completa, el del monitor), "escala": factor de la escala 3D (1 = nativa)}.
## En ventana, "nativa" es la mayor resolución de la lista que deja ver los bordes (menor que el monitor).
static func plan_pantalla(modo: StringName, resolucion_txt: String, pantalla: Vector2i) -> Dictionary:
	var pedida: Vector2i = leer_resolucion(resolucion_txt)
	if pedida.x > pantalla.x or pedida.y > pantalla.y:
		pedida = Vector2i.ZERO
	if modo == &"ventana":
		var tam: Vector2i = pedida
		if tam == Vector2i.ZERO or tam == pantalla:
			tam = RESOLUCIONES[0]
			for candidata: Vector2i in RESOLUCIONES:
				if candidata.x < pantalla.x and candidata.y < pantalla.y:
					tam = candidata
		return {"modo": DisplayServer.WINDOW_MODE_WINDOWED, "tam": Vector2i(mini(tam.x, maxi(pantalla.x, 320)), mini(tam.y, maxi(pantalla.y, 240))),
			"escala": 1.0}
	var escala: float = 1.0
	if pedida != Vector2i.ZERO and pantalla.y > 0:
		escala = clampf(float(pedida.y) / float(pantalla.y), ESCALA_RESOLUCION_MIN, 1.0)
	return {"modo": DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if modo == &"exclusiva" else DisplayServer.WINDOW_MODE_FULLSCREEN,
		"tam": pantalla, "escala": escala}


## ¿La línea de comandos fija la ventana (herramientas, bot, capturas, --windowed/--resolution del motor)?
static func ventana_fija_por_args(args_motor: PackedStringArray, args_juego: PackedStringArray) -> bool:
	for argumento: String in args_motor:
		if argumento in ARGS_VENTANA_FIJA:
			return true
	for argumento: String in args_juego:
		for prefijo: String in ARGS_JUEGO_VENTANA_FIJA:
			if argumento.begins_with(prefijo):
				return true
	return false


## Factor de la escala 3D por la resolución elegida (1 en ventana, a la nativa, sin pantalla o con la ventana fija).
func escala_resolucion() -> float:
	if DisplayServer.get_name() == "headless" or _ventana_fija:
		return 1.0
	var pantalla: Vector2i = DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	return float(plan_pantalla(modo_ventana(), resolucion(), pantalla)["escala"])


## Escala 3D final de un viewport: la propia (Opciones; la del preset si no se tocó) por la de la resolución, con FSR 1 si
## queda por debajo de 1 (en Compatibilidad, bilineal: FSR no existe en OpenGL).
func aplicar_escala_3d(viewport: Viewport) -> void:
	if viewport == null:
		return
	var escala: float = clampf(float(ficha_grafica()["escala"]) * escala_resolucion(), ESCALA_3D_FINAL_MIN, 1.0)
	viewport.scaling_3d_scale = escala
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if escala < 1.0 and not es_compatibilidad() else Viewport.SCALING_3D_MODE_BILINEAR


## Alt+Enter / F11: alterna entre ventana y el último modo de pantalla completa usado (sin bordes si no hubo ninguno).
func alternar_pantalla_completa() -> void:
	var actual: StringName = modo_ventana()
	if actual == &"ventana":
		var ultimo: StringName = StringName(String(valores.get("ultimo_completo", MODO_VENTANA_DEFECTO)))
		cambiar("modo_ventana", String(ultimo if ultimo in MODOS_VENTANA and ultimo != &"ventana" else MODO_VENTANA_DEFECTO))
	else:
		valores["ultimo_completo"] = String(actual)
		cambiar("modo_ventana", "ventana")


static func es_atajo_pantalla(evento: InputEvent) -> bool:
	var tecla: InputEventKey = evento as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo:
		return false
	var codigo: Key = tecla.physical_keycode if tecla.physical_keycode != KEY_NONE else tecla.keycode
	return codigo == KEY_F11 or (tecla.alt_pressed and (codigo == KEY_ENTER or codigo == KEY_KP_ENTER))


func _input(evento: InputEvent) -> void:
	if atajos_pantalla and es_atajo_pantalla(evento):
		alternar_pantalla_completa()
		get_viewport().set_input_as_handled()


func vsync() -> bool:
	return bool(valores.get("vsync", true))


func motion_blur() -> bool:
	return bool(valores.get("motion_blur", true))


func idioma() -> String:
	var actual: String = String(valores.get("idioma", "es"))
	return actual if actual in ["es", "en"] else "es"


func volumen(bus: StringName) -> float:
	var clave: String = "vol_" + String(bus).to_lower()
	return clampf(float(valores.get(clave, 0.8)), 0.0, 1.0)


func cambiar(clave: String, valor: Variant) -> void:
	valores[clave] = valor
	if clave.begins_with("vol_"):
		_preparar_buses()
	elif clave == "idioma":
		_aplicar_idioma_interno(String(valor), false)
	elif clave == "pantalla_completa":
		# Clave de la v1: se traduce al modo de ventana.
		valores.erase("pantalla_completa")
		valores["modo_ventana"] = String(MODO_VENTANA_DEFECTO) if bool(valor) else "ventana"
		aplicar_pantalla()
	elif clave == "modo_ventana" or clave == "resolucion" or clave == "vsync":
		aplicar_pantalla()
	elif clave == "preset":
		# Elegir un preset devuelve la escala 3D a la suya; después se puede retocar con el control de escala.
		valores.erase("escala_3d")
		aplicar_render_global()
		Materiales.aplicar_calidad(preset())
		_reaplicar_cielo()
		_aplicar_escala_raiz()
	elif clave == "escala_3d":
		_aplicar_escala_raiz()
	elif clave == "limite_fps":
		aplicar_limite_fps()
	elif clave == "mostrar_fps":
		_actualizar_contador_fps()
	elif clave == "brillo" or clave == "contraste":
		_reaplicar_imagen()
	elif clave == "tamano_texto":
		_aplicar_texto_tema()
	elif clave == "teclas":
		aplicar_remapeo()
	elif clave == "zona_muerta_mando":
		_aplicar_zonas_muertas()
	Guardado.guardar()
	cambiado.emit(clave)


## Vuelve a enlazar valores con Guardado.datos["ajustes"] y reaplica todo (útil tras cargar/pruebas).
func recargar_desde_guardado() -> void:
	valores = Guardado.datos["ajustes"]
	_aplicar_idioma_interno(String(valores.get("idioma", "es")), false)
	_preparar_buses()
	aplicar_pantalla()
	aplicar_limite_fps()
	aplicar_remapeo()
	_actualizar_contador_fps()
	_aplicar_texto_tema()
	_reaplicar_imagen()
	_aplicar_escala_raiz()


## Ajusta el Environment, el viewport y el render global al preset gráfico (bajo / medio / alto / ultra, ver GRAFICOS).
func aplicar_preset(entorno: Environment, viewport: Viewport) -> void:
	var ficha: Dictionary = ficha_grafica()
	entorno.volumetric_fog_enabled = bool(ficha["vol"])
	entorno.volumetric_fog_density = 0.004 if preset() == &"medio" else 0.008
	entorno.volumetric_fog_temporal_reprojection_enabled = true
	entorno.ssao_enabled = bool(ficha["ssao"])
	entorno.ssil_enabled = bool(ficha["ssil"])
	entorno.sdfgi_enabled = bool(ficha["sdfgi"])
	entorno.ssr_enabled = bool(ficha["ssr"])
	entorno.glow_enabled = true
	if viewport != null:
		aplicar_escala_3d(viewport)
		viewport.msaa_3d = _msaa(int(ficha["msaa"]))
		viewport.use_taa = bool(ficha["taa"])
		viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if bool(ficha.get("fxaa", false)) else Viewport.SCREEN_SPACE_AA_DISABLED
		viewport.anisotropic_filtering_level = int(ficha["aniso"]) as Viewport.AnisotropicFiltering
		viewport.mesh_lod_threshold = float(ficha["lod"])
	aplicar_render_global()


## Ajustes globales del RenderingServer (atlas y filtro de sombras, rejilla de niebla volumétrica, glow, SSAO). Solo se
## tocan si cambian: cambiar el filtro de sombras o la rejilla con el render en marcha reconstruye shaders y buffers y,
## con tareas de compilación en curso, Godot da "Invalid Task ID" (worker_thread_pool). Se aplican al arrancar y al
## cambiar de preset en Opciones.
func aplicar_render_global() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var ficha: Dictionary = ficha_grafica()
	var global: Dictionary = {"sombras": ficha["sombras"], "sombra_suave": ficha["sombra_suave"], "vol_tam": ficha["vol_tam"],
		"glow_bicubico": ficha["glow_bicubico"], "ssao_alto": preset_grafico() == &"ultra"}
	if global == _render_global:
		return
	if global["sombras"] != _render_global.get("sombras"):
		RenderingServer.directional_shadow_atlas_set_size(int(global["sombras"]), true)
	if global["sombra_suave"] != _render_global.get("sombra_suave"):
		RenderingServer.directional_soft_shadow_filter_set_quality(int(global["sombra_suave"]) as RenderingServer.ShadowQuality)
	# En Compatibilidad (OpenGL) no existen la niebla volumétrica ni el SSAO: no se les pide nada.
	var con_rd: bool = not es_compatibilidad()
	if con_rd and global["vol_tam"] != _render_global.get("vol_tam"):
		RenderingServer.environment_set_volumetric_fog_volume_size(int(global["vol_tam"]), int(global["vol_tam"]))
	if global["glow_bicubico"] != _render_global.get("glow_bicubico"):
		RenderingServer.environment_glow_set_use_bicubic_upscale(bool(global["glow_bicubico"]))
	if con_rd and global["ssao_alto"] != _render_global.get("ssao_alto"):
		RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH if bool(global["ssao_alto"])
			else RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50.0, 300.0)
	_render_global = global


## "ssr:true,msaa:2,escala:0.77" → {"ssr": true, "msaa": 2, "escala": 0.77} (solo claves de GRAFICOS, con su tipo).
static func leer_retoques(texto: String) -> Dictionary:
	var retoques: Dictionary = {}
	var referencia: Dictionary = GRAFICOS[&"medio"]
	for par: String in texto.split(",", false):
		var clave: String = par.get_slice(":", 0).strip_edges()
		var valor: String = par.get_slice(":", 1).strip_edges()
		if not referencia.has(clave):
			continue
		match typeof(referencia[clave]):
			TYPE_BOOL:
				retoques[clave] = valor == "true" or valor == "1"
			TYPE_INT:
				retoques[clave] = valor.to_int()
			_:
				retoques[clave] = valor.to_float()
	return retoques


static func _msaa(muestras: int) -> Viewport.MSAA:
	match muestras:
		2:
			return Viewport.MSAA_2X
		4:
			return Viewport.MSAA_4X
		8:
			return Viewport.MSAA_8X
	return Viewport.MSAA_DISABLED


func aplicar_pantalla() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not _ventana_fija:
		var pantalla_id: int = DisplayServer.window_get_current_screen()
		var pantalla: Vector2i = DisplayServer.screen_get_size(pantalla_id)
		var plan: Dictionary = plan_pantalla(modo_ventana(), resolucion(), pantalla)
		var modo_ds: DisplayServer.WindowMode = plan["modo"]
		if DisplayServer.window_get_mode() != modo_ds:
			DisplayServer.window_set_mode(modo_ds)
		if modo_ds == DisplayServer.WINDOW_MODE_WINDOWED:
			var tam: Vector2i = plan["tam"]
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			if DisplayServer.window_get_size() != tam:
				DisplayServer.window_set_size(tam)
			DisplayServer.window_set_position(DisplayServer.screen_get_position(pantalla_id) + (pantalla - tam) / 2)
		if is_inside_tree():
			aplicar_escala_3d(get_tree().root)
	var modo_vsync: DisplayServer.VSyncMode = DisplayServer.VSYNC_ENABLED if vsync() else DisplayServer.VSYNC_DISABLED
	if DisplayServer.window_get_vsync_mode() != modo_vsync:
		DisplayServer.window_set_vsync_mode(modo_vsync)


func aplicar_remapeo() -> void:
	var mapa_guardado: Dictionary = _como_diccionario(valores.get("teclas"))
	var enlaces_guardados: Dictionary = {}
	for accion: StringName in ACCIONES_REMAP:
		var entrada: Dictionary = _como_diccionario(mapa_guardado.get(String(accion)))
		for slot: String in ["teclado", "mando"]:
			var entrada_evento: InputEvent = deserializar_evento(_como_diccionario(entrada.get(slot)))
			if entrada_evento != null:
				enlaces_guardados[JSON.stringify(serializar_evento(entrada_evento))] = accion
	for accion: StringName in ACCIONES_REMAP:
		if not InputMap.has_action(accion):
			continue
		Input.action_release(accion)
		InputMap.action_erase_events(accion)
		var entrada: Dictionary = _como_diccionario(mapa_guardado.get(String(accion)))
		var base_lista: Array = _teclas_defecto.get(String(accion), [])
		for mando: bool in [false, true]:
			var slot: String = "mando" if mando else "teclado"
			var serie: Dictionary = _como_diccionario(entrada.get(slot))
			var extra: InputEvent = deserializar_evento(serie)
			if extra != null and es_evento_mando(extra) == mando:
				InputMap.action_add_event(accion, extra)
			elif not bool(serie.get("sin_enlace", false)):
				for evento: InputEvent in base_lista:
					var propietario: StringName = enlaces_guardados.get(JSON.stringify(serializar_evento(evento)), accion)
					if es_evento_mando(evento) == mando and propietario == accion:
						InputMap.action_add_event(accion, evento)
	_aplicar_zonas_muertas()


func _aplicar_zonas_muertas() -> void:
	for accion: StringName in ACCIONES_REMAP:
		var zona: float = zona_muerta_mando()
		for evento: InputEvent in InputMap.action_get_events(accion):
			if evento is InputEventJoypadMotion and (evento as InputEventJoypadMotion).axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
				zona = ZONA_MINIMA
				break
		InputMap.action_set_deadzone(accion, zona)


static func _como_diccionario(valor: Variant) -> Dictionary:
	return valor as Dictionary if valor is Dictionary else {}


func evento_actual(accion: StringName, mando: bool) -> InputEvent:
	if not InputMap.has_action(accion):
		return null
	for ev: InputEvent in InputMap.action_get_events(accion):
		if es_evento_mando(ev) == mando:
			return ev
	return null


## Busca si otra acción ya usa este evento en la misma categoría (teclado/ratón o mando). Devuelve &"" si está libre.
func buscar_conflicto(accion: StringName, evento: InputEvent, mando: bool) -> StringName:
	for otra: StringName in ACCIONES_REMAP:
		if otra == accion:
			continue
		for ev: InputEvent in InputMap.action_get_events(otra):
			if es_evento_mando(ev) == mando and _eventos_iguales(ev, evento):
				return otra
	return &""


## Reasigna `accion` con `evento` (teclado/ratón o mando). Si hay conflicto con otra acción, intercambia su enlace
## con el anterior de `accion` y devuelve el StringName de la acción en conflicto (&"" si no hubo).
func remapear(accion: StringName, evento: InputEvent, mando: bool) -> StringName:
	if not accion in ACCIONES_REMAP or evento == null or es_evento_mando(evento) != mando:
		return &""
	var serie: Dictionary = serializar_evento(evento)
	if deserializar_evento(serie) == null:
		return &""
	var conflicto: StringName = buscar_conflicto(accion, evento, mando)
	var previo: InputEvent = evento_actual(accion, mando)
	var teclas: Dictionary = _como_diccionario(valores.get("teclas")).duplicate(true)
	var slot: String = "mando" if mando else "teclado"
	var ficha: Dictionary = _como_diccionario(teclas.get(String(accion)))
	ficha[slot] = serie
	teclas[String(accion)] = ficha
	if conflicto != &"":
		var ficha_conf: Dictionary = _como_diccionario(teclas.get(String(conflicto)))
		ficha_conf[slot] = serializar_evento(previo) if previo != null else {"sin_enlace": true}
		teclas[String(conflicto)] = ficha_conf
	valores["teclas"] = teclas
	aplicar_remapeo()
	Guardado.guardar()
	cambiado.emit("teclas")
	return conflicto


func restaurar_controles() -> void:
	valores["sensibilidad"] = 1.0
	valores["invertir_y"] = false
	valores["invertir_x"] = false
	valores["zona_muerta_mando"] = ZONA_MUERTA_MANDO
	valores["vibracion_mando"] = true
	valores["fuerza_vibracion_mando"] = 1.0
	valores["teclas"] = {}
	aplicar_remapeo()
	Guardado.guardar()
	cambiado.emit("controles")


static func es_evento_mando(ev: InputEvent) -> bool:
	return ev is InputEventJoypadButton or ev is InputEventJoypadMotion


static func serializar_evento(ev: InputEvent) -> Dictionary:
	if ev is InputEventKey:
		var k: InputEventKey = ev as InputEventKey
		var codigo: int = int(k.physical_keycode) if k.physical_keycode != KEY_NONE else int(k.keycode)
		return {"tipo": "key", "codigo": codigo}
	if ev is InputEventMouseButton:
		var m: InputEventMouseButton = ev as InputEventMouseButton
		return {"tipo": "mouse", "boton": int(m.button_index)}
	if ev is InputEventJoypadButton:
		var jb: InputEventJoypadButton = ev as InputEventJoypadButton
		return {"tipo": "joy_btn", "boton": int(jb.button_index)}
	if ev is InputEventJoypadMotion:
		var jm: InputEventJoypadMotion = ev as InputEventJoypadMotion
		return {"tipo": "joy_axis", "eje": int(jm.axis), "valor": 1.0 if jm.axis_value >= 0.0 else -1.0}
	return {}


static func deserializar_evento(datos: Dictionary) -> InputEvent:
	var tipo: String = String(datos.get("tipo", ""))
	match tipo:
		"key":
			var k: InputEventKey = InputEventKey.new()
			k.physical_keycode = int(datos.get("codigo", 0)) as Key
			return k if k.physical_keycode != KEY_NONE else null
		"mouse":
			var m: InputEventMouseButton = InputEventMouseButton.new()
			m.button_index = int(datos.get("boton", 1)) as MouseButton
			return m
		"joy_btn":
			var jb: InputEventJoypadButton = InputEventJoypadButton.new()
			var indice: int = int(datos.get("boton", -1))
			if indice < 0 or indice >= JOY_BUTTON_MAX:
				return null
			jb.button_index = indice as JoyButton
			jb.device = -1
			return jb
		"joy_axis":
			var jm: InputEventJoypadMotion = InputEventJoypadMotion.new()
			var eje: int = int(datos.get("eje", -1))
			if eje < 0 or eje >= JOY_AXIS_MAX:
				return null
			jm.axis = eje as JoyAxis
			jm.axis_value = 1.0 if float(datos.get("valor", 1.0)) >= 0.0 else -1.0
			jm.device = -1
			return jm
	return null


static func nombre_evento(ev: InputEvent) -> String:
	if ev == null:
		return "—"
	if ev is InputEventKey:
		var k: InputEventKey = ev as InputEventKey
		var codigo: Key = k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		return OS.get_keycode_string(codigo)
	if ev is InputEventMouseButton:
		var m: InputEventMouseButton = ev as InputEventMouseButton
		match m.button_index:
			MOUSE_BUTTON_LEFT:
				return TranslationServer.translate("CTRL_RATON_IZQ")
			MOUSE_BUTTON_RIGHT:
				return TranslationServer.translate("CTRL_RATON_DER")
			MOUSE_BUTTON_MIDDLE:
				return TranslationServer.translate("CTRL_RATON_CEN")
			_:
				return "M%d" % int(m.button_index)
	if ev is InputEventJoypadButton:
		var jb: InputEventJoypadButton = ev as InputEventJoypadButton
		match jb.button_index:
			JOY_BUTTON_A:
				return "A / Cross"
			JOY_BUTTON_B:
				return "B / Circle"
			JOY_BUTTON_X:
				return "X / Square"
			JOY_BUTTON_Y:
				return "Y / Triangle"
			JOY_BUTTON_LEFT_SHOULDER:
				return "LB / L1"
			JOY_BUTTON_RIGHT_SHOULDER:
				return "RB / R1"
			JOY_BUTTON_LEFT_STICK:
				return "L3"
			JOY_BUTTON_RIGHT_STICK:
				return "R3"
			JOY_BUTTON_START:
				return "Start"
			JOY_BUTTON_BACK:
				return "Select / Back"
			JOY_BUTTON_DPAD_UP:
				return "D-Pad ↑"
			JOY_BUTTON_DPAD_DOWN:
				return "D-Pad ↓"
			JOY_BUTTON_DPAD_LEFT:
				return "D-Pad ←"
			JOY_BUTTON_DPAD_RIGHT:
				return "D-Pad →"
			_:
				return "Pad %d" % int(jb.button_index)
	if ev is InputEventJoypadMotion:
		var jm: InputEventJoypadMotion = ev as InputEventJoypadMotion
		var signo: String = "+" if jm.axis_value >= 0.0 else "-"
		match jm.axis:
			JOY_AXIS_LEFT_X:
				return "Stick L " + ("→" if jm.axis_value >= 0.0 else "←")
			JOY_AXIS_LEFT_Y:
				return "Stick L " + ("↓" if jm.axis_value >= 0.0 else "↑")
			JOY_AXIS_RIGHT_X:
				return "Stick R " + ("→" if jm.axis_value >= 0.0 else "←")
			JOY_AXIS_RIGHT_Y:
				return "Stick R " + ("↓" if jm.axis_value >= 0.0 else "↑")
			JOY_AXIS_TRIGGER_LEFT:
				return "LT / L2"
			JOY_AXIS_TRIGGER_RIGHT:
				return "RT / R2"
			_:
				return "Axis %d%s" % [int(jm.axis), signo]
	return ev.as_text()


static func _eventos_iguales(a: InputEvent, b: InputEvent) -> bool:
	return serializar_evento(a) == serializar_evento(b)


func _capturar_teclas_defecto() -> void:
	_teclas_defecto.clear()
	for accion: StringName in ACCIONES_REMAP:
		if not InputMap.has_action(accion):
			continue
		var copia: Array = []
		for ev: InputEvent in InputMap.action_get_events(accion):
			var copia_evento: InputEvent = ev.duplicate() as InputEvent
			if es_evento_mando(copia_evento):
				copia_evento.device = -1
			copia.append(copia_evento)
		_teclas_defecto[String(accion)] = copia


func _aplicar_idioma_interno(idioma_base: String, leer_args: bool) -> void:
	var elegido: String = idioma_base
	if leer_args:
		for argumento: String in OS.get_cmdline_user_args():
			if argumento.begins_with("--idioma="):
				elegido = argumento.get_slice("=", 1)
			elif argumento.begins_with("--preset=") and argumento.get_slice("=", 1) in ["bajo", "medio", "alto", "ultra"]:
				_preset_forzado = StringName(argumento.get_slice("=", 1))
			elif argumento.begins_with("--grafico="):
				_grafico_forzado = leer_retoques(argumento.get_slice("=", 1))
	TranslationServer.set_locale(elegido if elegido in ["es", "en"] else "es")


func _preparar_buses() -> void:
	for bus: StringName in BUSES:
		var indice: int = AudioServer.get_bus_index(bus)
		if indice < 0:
			AudioServer.add_bus()
			indice = AudioServer.bus_count - 1
			AudioServer.set_bus_name(indice, bus)
			AudioServer.set_bus_send(indice, &"Master")
		var clave: String = "vol_" + String(bus).to_lower()
		AudioServer.set_bus_volume_linear(indice, clampf(float(valores.get(clave, 0.8)), 0.0, 1.0))
