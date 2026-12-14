class_name RadioPanel
extends Control
## Panel de radio arriba a la izquierda (GDD §11.4, fase 11): marco de transmisión holográfico del color del hablante,
## retrato con shader (scanlines, ruido, estática al abrir/cerrar canal y al cambiar de hablante, fallos si está herido),
## boca y brillo sincronizados con el "beep" de cada sílaba, onda de voz que reacciona a cada beep, barras de señal,
## texto con máquina de escribir y variantes de expresión (normal / alerta / herido) según la línea del guion o la
## salud del jugador. Escala por altura con DisposicionHud (720p-1440p).
## v1.3 M: con los subtítulos encendidos (Accesibilidad) el texto ya sale grande abajo (Subtitulos): el panel queda
## compacto (retrato, nombre y una onda de voz grande donde iba el texto) y la frase no se lee dos veces.

const TAMANO_PANEL: Vector2 = DisposicionHud.RADIO
const VELOCIDAD_TEXTO: float = 42.0
const COOLDOWN_BEEP: float = 0.055
const BOCA_ABIERTA: float = 0.075
const BARRAS_ONDA: int = 10
const ENTRADA: float = 0.24
const ESTATICA_ABRIR: float = 0.38
## Nombre del hablante y onda de voz (coordenadas a 1080p). La onda es corta para que el nombre completo quepa
## ("Cmdte. Valeria Méndez · CIS Faro"): la fuente baja hasta NOMBRE_FUENTE_MIN y, si aún no cabe, se quita el cargo.
const NOMBRE_POS: Vector2 = Vector2(132.0, 9.0)
const NOMBRE_TAM: Vector2 = Vector2(240.0, 24.0)
const NOMBRE_FUENTE: int = 16
const NOMBRE_FUENTE_MIN: int = 12
const ONDA_POS: Vector2 = Vector2(376.0, 12.0)
const ONDA_TAM: Vector2 = Vector2(28.0, 20.0)
## Onda de voz del panel compacto (con subtítulos): ocupa el sitio del texto.
const ONDA_COMPACTA_POS: Vector2 = Vector2(134.0, 50.0)
const ONDA_COMPACTA_TAM: Vector2 = Vector2(290.0, 52.0)
const RUTA_SHADER: String = "res://src/arte/shaders/ui_retrato_radio.gdshader"
const EXPRESIONES: Array[StringName] = [&"normal", &"alerta", &"herido"]
## Personajes del bando enemigo (sufren cuando el jefe pierde partes o cae).
const VILLANOS: Array[StringName] = [&"krane", &"abaco"]
## Por debajo de esta fracción de casco el piloto del jugador habla herido y los aliados en alerta.
const VIDA_PREOCUPANTE: float = 0.35
## El texto del panel crece con el tamaño de subtítulos solo hasta aquí (los subtítulos grandes van abajo, Subtitulos).
const RADIO_ESCALA_MAX: float = 1.3

var expresion: StringName = &"normal"
var _retrato: TextureRect
var _material: ShaderMaterial = null
var _nombre_lbl: Label
var _texto_lbl: Label
var _onda: Control

var _cache_texturas: Dictionary = {}
var _tex_normal: Texture2D = null
var _tex_habla: Texture2D = null

var _hablando: bool = false
var _mostrando: bool = false
var _aparicion: float = 0.0
var _estatica: float = 0.0
var _pulso_voz: float = 0.0
var _boca_t: float = 0.0
var _caracteres_acum: float = 0.0
var _letras_previas: int = 0
var _cooldown_beep: float = 0.0
var _frecuencia: float = 520.0
var _frecuencia_extra: float = 0.0
var _sfx_beep: StringName = &""
var _color_actual: Color = Color(0.0, 0.898, 1.0)
var _visible_restante: float = 0.0
var _personaje: StringName = &""
var _alturas: PackedFloat32Array = PackedFloat32Array()
var _tiempo: float = 0.0
var _esc: float = 1.0
var _esc_aplicada: float = 0.0
## v1.2: la línea tiene voz (DatosVoces): sin "beeps" y el texto se escribe al ritmo del audio.
var _con_voz: bool = false
var _velocidad_texto: float = VELOCIDAD_TEXTO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	size = TAMANO_PANEL
	modulate.a = 0.0
	visible = false
	_alturas.resize(BARRAS_ONDA)

	_retrato = TextureRect.new()
	_retrato.name = "Retrato"
	_retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_retrato.position = Vector2(8.0, 8.0)
	_retrato.size = Vector2(112.0, 112.0)
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var shader: Shader = load(RUTA_SHADER) as Shader
	if shader != null:
		_material = ShaderMaterial.new()
		_material.shader = shader
		_retrato.material = _material
	add_child(_retrato)

	_nombre_lbl = Label.new()
	_nombre_lbl.name = "Nombre"
	_nombre_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nombre_lbl.position = NOMBRE_POS
	_nombre_lbl.size = NOMBRE_TAM
	_nombre_lbl.clip_text = true
	_nombre_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_nombre_lbl.add_theme_font_size_override("font_size", 16)
	_nombre_lbl.add_theme_color_override("font_color", _color_actual)
	_nombre_lbl.add_theme_color_override("font_outline_color", EstiloHud.CONTORNO)
	_nombre_lbl.add_theme_constant_override("outline_size", 4)
	add_child(_nombre_lbl)

	_onda = Control.new()
	_onda.name = "Onda"
	_onda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_onda.position = ONDA_POS
	_onda.size = ONDA_TAM
	_onda.draw.connect(_dibujar_onda)
	add_child(_onda)

	_texto_lbl = Label.new()
	_texto_lbl.name = "Texto"
	_texto_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texto_lbl.position = Vector2(132.0, 42.0)
	_texto_lbl.size = Vector2(308.0, 78.0)
	_texto_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto_lbl.add_theme_font_size_override("font_size", 15)
	_texto_lbl.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	_texto_lbl.add_theme_color_override("font_outline_color", EstiloHud.CONTORNO)
	_texto_lbl.add_theme_constant_override("outline_size", 3)
	_texto_lbl.add_theme_constant_override("line_spacing", -1)
	add_child(_texto_lbl)

	if not Radio.linea.is_connected(_al_recibir_linea):
		Radio.linea.connect(_al_recibir_linea)
	if not Radio.vaciado.is_connected(_al_vaciar):
		Radio.vaciado.connect(_al_vaciar)


func _exit_tree() -> void:
	if Radio.linea.is_connected(_al_recibir_linea):
		Radio.linea.disconnect(_al_recibir_linea)
	if Radio.vaciado.is_connected(_al_vaciar):
		Radio.vaciado.disconnect(_al_vaciar)


func _process(delta: float) -> void:
	if not visible:
		return
	_tiempo += delta
	_colocar(delta)
	_cooldown_beep = maxf(0.0, _cooldown_beep - delta)
	_estatica = maxf(0.0, _estatica - delta / ESTATICA_ABRIR) if _mostrando else minf(1.0, _estatica + delta / 0.2)
	_pulso_voz = maxf(0.0, _pulso_voz - delta * 6.0)
	for i: int in range(_alturas.size()):
		_alturas[i] = maxf(0.08, _alturas[i] - delta * 3.2)
	if _boca_t > 0.0:
		_boca_t -= delta
		if _boca_t <= 0.0:
			_retrato.texture = _tex_normal
	if _mostrando:
		_visible_restante -= delta
		if _hablando:
			_avanzar_texto(delta)
		if _visible_restante <= 0.0 and Radio.pendientes() == 0:
			_ocultar_panel()
	if _material != null:
		_material.set_shader_parameter(&"estatica", _estatica)
		_material.set_shader_parameter(&"habla", _pulso_voz)
	_onda.queue_redraw()
	queue_redraw()


func _avanzar_texto(delta: float) -> void:
	_caracteres_acum += delta * _velocidad_texto
	var total_chars: int = _texto_lbl.get_total_character_count()
	var nuevos: int = mini(total_chars, int(floorf(_caracteres_acum)))
	if nuevos > _letras_previas:
		var tramo_nuevo: String = _texto_lbl.text.substr(_letras_previas, nuevos - _letras_previas)
		if _tiene_caracter_sonoro(tramo_nuevo) and _cooldown_beep <= 0.0:
			if not _con_voz:
				Sonido.beep_radio(_frecuencia, _frecuencia_extra, _sfx_beep)
			_cooldown_beep = COOLDOWN_BEEP
			_al_beep(tramo_nuevo)
		_letras_previas = nuevos
		_texto_lbl.visible_characters = nuevos
	if nuevos >= total_chars:
		_hablando = false
		_boca_t = 0.0
		_retrato.texture = _tex_normal


## Cada beep abre la boca un instante, enciende el retrato y levanta la onda (alturas según las letras: sin azar).
func _al_beep(letras: String) -> void:
	_boca_t = BOCA_ABIERTA
	_pulso_voz = 1.0
	if _tex_habla != null:
		_retrato.texture = _tex_habla
	var semilla: int = letras.unicode_at(0) if not letras.is_empty() else 7
	for i: int in range(_alturas.size()):
		var h: float = float((semilla * (i + 3) * 37) % 100) / 100.0
		var centro: float = 1.0 - absf(float(i) - float(BARRAS_ONDA - 1) * 0.5) / (float(BARRAS_ONDA) * 0.5)
		_alturas[i] = maxf(_alturas[i], 0.25 + 0.75 * h * (0.45 + 0.55 * centro))


func _colocar(delta: float) -> void:
	var tam: Vector2 = get_viewport_rect().size
	_esc = DisposicionHud.escala(tam)
	var destino: float = 1.0 if _mostrando else 0.0
	_aparicion = move_toward(_aparicion, destino, delta / ENTRADA)
	var r: Rect2 = DisposicionHud.calcular(tam)["radio"] as Rect2
	var t: float = 1.0 - pow(1.0 - _aparicion, 3.0)
	if not is_equal_approx(_esc, _esc_aplicada):
		_aplicar_escala(_esc)
	position = Vector2(lerpf(-r.size.x - 20.0 * _esc, r.position.x, t), r.position.y)
	modulate.a = _aparicion
	if not _mostrando and _aparicion <= 0.0:
		visible = false


## Escala sin `scale` del nodo (el texto no se emborrona): posiciones, tamaños y fuentes por `e`; el dibujo propio usa
## draw_set_transform.
func _aplicar_escala(e: float) -> void:
	_esc_aplicada = e
	size = TAMANO_PANEL * e
	_retrato.position = Vector2(8.0, 8.0) * e
	_retrato.size = Vector2(112.0, 112.0) * e
	_nombre_lbl.position = NOMBRE_POS * e
	_nombre_lbl.size = NOMBRE_TAM * e
	_nombre_lbl.add_theme_constant_override("outline_size", maxi(2, roundi(4.0 * e)))
	_ajustar_nombre()
	_aplicar_modo()
	_texto_lbl.position = Vector2(132.0, 42.0) * e
	_texto_lbl.size = Vector2(308.0, 78.0) * e
	_texto_lbl.add_theme_font_size_override("font_size", maxi(11, roundi(15.0 * e * minf(Ajustes.subtitulos_escala(), RADIO_ESCALA_MAX))))
	_texto_lbl.add_theme_constant_override("outline_size", maxi(2, roundi(3.0 * e)))
	_material_lineas()


## Fuente del nombre: la mayor (16 → 12 a 1080p) con la que el nombre entero cabe; si ni así, sin el cargo.
func _ajustar_nombre() -> void:
	if _nombre_lbl == null:
		return
	var e: float = _esc_aplicada if _esc_aplicada > 0.0 else 1.0
	var texto: String = _nombre_lbl.text
	var ancho: float = NOMBRE_TAM.x * e
	var fuente: Font = _nombre_lbl.get_theme_font(&"font")
	var tam: int = maxi(11, roundi(float(NOMBRE_FUENTE) * e))
	if fuente != null:
		var minimo: int = maxi(10, roundi(float(NOMBRE_FUENTE_MIN) * e))
		while tam > minimo and fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > ancho:
			tam -= 1
		if fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > ancho and texto.contains(" · "):
			_nombre_lbl.text = texto.get_slice(" · ", 0)
	_nombre_lbl.add_theme_font_size_override("font_size", tam)


func _material_lineas() -> void:
	if _material != null:
		_material.set_shader_parameter(&"lineas", 38.0 * _esc_aplicada)


## Compacto (subtítulos encendidos): sin texto y con la onda de voz grande; si no, texto con máquina de escribir.
func _aplicar_modo() -> void:
	var es_compacto: bool = compacto()
	_texto_lbl.visible = not es_compacto
	_onda.position = (ONDA_COMPACTA_POS if es_compacto else ONDA_POS) * _esc
	_onda.size = (ONDA_COMPACTA_TAM if es_compacto else ONDA_TAM) * _esc


## ¿El panel va compacto? (los subtítulos de abajo ya muestran la frase).
static func compacto() -> bool:
	return Ajustes.subtitulos_activos()


func _al_recibir_linea(personaje: StringName, clave: String, duracion: float) -> void:
	var info: Dictionary = DatosRadioGuion.personaje(personaje)
	_aplicar_modo()
	var cambio_hablante: bool = personaje != _personaje
	_personaje = personaje
	_color_actual = info["color"] as Color
	_nombre_lbl.add_theme_color_override("font_color", _color_actual.lightened(0.15))
	_nombre_lbl.text = tr(String(info["nombre"]))
	_ajustar_nombre()
	_texto_lbl.text = tr(clave)
	_texto_lbl.visible_characters = 0
	_caracteres_acum = 0.0
	_letras_previas = 0
	_cooldown_beep = 0.0
	_boca_t = 0.0
	_hablando = true
	_visible_restante = duracion

	_frecuencia = float(info["frecuencia"])
	_frecuencia_extra = float(info.get("frecuencia_extra", 0.0))
	_sfx_beep = StringName(info.get("sfx", &""))

	var entrada: Dictionary = {}
	var actual: Dictionary = Radio.activa()
	var voz: float = float(actual.get("voz", 0.0)) if String(actual.get("clave", "")) == clave else 0.0
	_con_voz = voz > 0.0
	_velocidad_texto = VELOCIDAD_TEXTO
	if _con_voz:
		_velocidad_texto = maxf(float(_texto_lbl.text.length()) / maxf(voz * DatosVoces.FRACCION_TEXTO, 0.3), 6.0)
	if not actual.is_empty() and String(actual.get("clave", "")) == clave:
		entrada = DatosRadioGuion.buscar_por_id(StringName(actual.get("id", &""))) if not StringName(actual.get("id", &"")).is_empty() else {}
	expresion = expresion_linea(personaje, entrada, _fraccion_vida_jugador(), _piloto_jugador())
	_tex_normal = _textura_expresion(String(info["retrato"]), expresion)
	_tex_habla = _textura_expresion(String(info["retrato_habla"]), expresion)
	_retrato.texture = _tex_normal
	if _material != null:
		_material.set_shader_parameter(&"tinte", _color_actual)
		_material.set_shader_parameter(&"dano", 1.0 if expresion == &"herido" else 0.0)
	if cambio_hablante and _mostrando:
		_estatica = maxf(_estatica, 0.55)
	_mostrar_panel()


## Expresión de una línea: la que marque el guion ("expresion"), o según el evento y la salud del jugador.
static func expresion_linea(personaje: StringName, entrada: Dictionary, fraccion_vida: float, piloto: StringName) -> StringName:
	var marcada: StringName = StringName(entrada.get("expresion", &""))
	if marcada in EXPRESIONES:
		return marcada
	var evento: StringName = StringName(entrada.get("evento", &""))
	var es_piloto: bool = personaje == piloto
	var villano: bool = personaje in VILLANOS
	if personaje == &"piloto_rescatado":
		return &"normal" if evento in [&"mision_terminada", &"mision_terminada_extra"] else &"herido"
	if evento in [&"jugador_muerto", &"jugador_golpeado"]:
		if villano:
			return &"normal"
		return &"herido" if es_piloto else &"alerta"
	if evento in [&"jefe_parte_destruida", &"jefe_derrotado", &"jefe_derrotado_extra"]:
		return &"herido" if villano else &"normal"
	if evento in [&"jefe_fase", &"jefe_fase_extra"]:
		return &"alerta"
	if fraccion_vida < VIDA_PREOCUPANTE and not villano:
		return &"herido" if es_piloto else &"alerta"
	return &"normal"


func _fraccion_vida_jugador() -> float:
	var hud: Hud = get_parent() as Hud
	if hud == null or hud.mision == null or hud.mision.nave == null or hud.mision.nave.salud == null:
		return 1.0
	var salud: Salud = hud.mision.nave.salud
	return salud.vida / salud.vida_max if salud.vida_max > 0.0 else 1.0


func _piloto_jugador() -> StringName:
	var hud: Hud = get_parent() as Hud
	if hud != null and hud.mision != null and hud.mision.nave != null:
		var piloto: Variant = hud.mision.nave.get(&"piloto_id")
		if piloto != null:
			return StringName(piloto)
	return &"mateo"


## "res://.../clara.png" + alerta -> "res://.../clara_alerta.png" (y "_habla" -> "_alerta_habla"); si falta, la normal.
func _textura_expresion(ruta: String, expr: StringName) -> Texture2D:
	if expr != &"normal":
		var base: String = ruta.get_basename()
		var variante: String = ""
		if base.ends_with("_habla"):
			variante = "%s_%s_habla.png" % [base.trim_suffix("_habla"), expr]
		else:
			variante = "%s_%s.png" % [base, expr]
		var tex: Texture2D = _cargar_textura(variante)
		if tex != null:
			return tex
	return _cargar_textura(ruta)


func _al_vaciar() -> void:
	_hablando = false
	_visible_restante = 0.0
	_ocultar_panel()


func _mostrar_panel() -> void:
	if not _mostrando:
		_estatica = 1.0
	_mostrando = true
	visible = true


func _ocultar_panel() -> void:
	if not _mostrando:
		return
	_mostrando = false
	_hablando = false


func mostrando() -> bool:
	return _mostrando


func _cargar_textura(ruta: String) -> Texture2D:
	if _cache_texturas.has(ruta):
		return _cache_texturas[ruta] as Texture2D
	if not ResourceLoader.exists(ruta):
		return null
	var tex: Texture2D = ResourceLoader.load(ruta) as Texture2D
	_cache_texturas[ruta] = tex
	return tex


# --- Dibujo ------------------------------------------------------------------------------------------------------

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_esc_aplicada, _esc_aplicada) if _esc_aplicada > 0.0 else Vector2.ONE)
	var r: Rect2 = Rect2(Vector2.ZERO, TAMANO_PANEL)
	if Ajustes.subtitulos_fondo_opaco():
		# Subtítulos con fondo opaco (Accesibilidad): el panel entero, y más abajo si el texto grande se sale de él.
		var e_txt: float = _esc_aplicada if _esc_aplicada > 0.0 else 1.0
		var alto_texto: float = _texto_lbl.position.y / e_txt + float(_texto_lbl.get_line_count()) * float(_texto_lbl.get_line_height()) / e_txt + 8.0
		draw_rect(Rect2(Vector2.ZERO, Vector2(TAMANO_PANEL.x, maxf(TAMANO_PANEL.y, alto_texto))), DatosAccesibilidad.SUBTITULOS_FONDO)
	var col: Color = _color_actual
	var alerta: bool = expresion == &"alerta"
	if alerta:
		col = _color_actual.lerp(Paleta.ROJO_AMENAZA, 0.35 + 0.35 * sin(_tiempo * 9.0))
	EstiloHud.panel(self, r, col, 1.0, EstiloHud.SI | EstiloHud.ID)
	# Pantalla del retrato: fondo oscuro y halo del color del hablante que late con la voz.
	var c_ret: Vector2 = Vector2(64.0, 64.0)
	draw_circle(c_ret, 50.0 + 6.0 * _pulso_voz, EstiloHud.alfa(_color_actual, 0.08 + 0.16 * _pulso_voz))
	# Línea separadora con degradado bajo el nombre.
	EstiloHud.degradado(self, PackedVector2Array([Vector2(132.0, 36.0), Vector2(440.0, 36.0), Vector2(440.0, 37.5), Vector2(132.0, 37.5)]),
		PackedColorArray([EstiloHud.alfa(col, 0.9), EstiloHud.alfa(col, 0.0), EstiloHud.alfa(col, 0.0), EstiloHud.alfa(col, 0.9)]))
	# Señal: 4 barras (fallan si el hablante está herido) y piloto de transmisión.
	var fallando: bool = expresion == &"herido" and fposmod(_tiempo, 0.9) < 0.35
	for k: int in range(4):
		var h: float = 5.0 + float(k) * 3.5
		var encendida: bool = k < (2 if fallando else 4)
		draw_rect(Rect2(Vector2(416.0 + float(k) * 6.0, 28.0 - h), Vector2(4.0, h)), EstiloHud.alfa(col, 0.95 if encendida else 0.2))
	var en_aire: bool = _hablando and fposmod(_tiempo, 0.6) < 0.4
	draw_circle(Vector2(410.0, 16.0), 3.0, Paleta.ROJO_AMENAZA if en_aire else EstiloHud.alfa(Paleta.ROJO_AMENAZA, 0.25))


func _dibujar_onda() -> void:
	var ancho: float = _onda.size.x
	var alto: float = _onda.size.y
	var paso: float = ancho / float(BARRAS_ONDA)
	for i: int in range(BARRAS_ONDA):
		var h: float = maxf(2.0, (alto - 2.0) * (_alturas[i] if _hablando or _alturas[i] > 0.09 else 0.08))
		var x: float = float(i) * paso + 1.0
		var y: float = (alto - h) * 0.5
		var col: Color = _color_actual.lerp(Color.WHITE, 0.35 * _alturas[i])
		var grueso: float = paso * 0.42 if not _texto_lbl.visible else paso - 2.0
		_onda.draw_rect(Rect2(Vector2(x + (paso - 2.0 - grueso) * 0.5, y), Vector2(maxf(grueso, 1.5), h)),
			EstiloHud.alfa(col, 0.45 + 0.55 * _alturas[i]))


static func _tiene_caracter_sonoro(texto: String) -> bool:
	for i: int in range(texto.length()):
		var c: String = texto[i]
		if c != " " and c != "\n" and c != "\t":
			return true
	return false
