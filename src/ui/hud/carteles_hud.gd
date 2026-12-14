class_name CartelesHud
extends RefCounted
## Carteles cinematográficos del HUD (fase 13): inicio de misión, sector nuevo, objetivo cumplido, jefe, fase del jefe y
## amenaza neutralizada. UNO a la vez con prioridad JEFE > NEUTRALIZADO > FASE > OBJETIVO > INICIO > SECTOR: el de mayor
## prioridad reemplaza al menor (que vuelve a la cola si le queda tiempo); la cola es corta y caduca.
## Entrada: dos filos de luz se abren desde el centro, banda oscura con líneas de escaneo y degradado hacia los lados,
## antetítulo con tracking, título grande que entra deslizándose con un barrido de luz encima y subtítulo. El jefe lleva
## franjas de peligro y latido rojo. Salida: la banda se cierra hacia el centro. Suena al entrar.
## Mientras hay una alerta urgente (misil, fijación) el cartel baja su opacidad para no competir con ella.
## Se dibuja en el lienzo dinámico del HUD (primitivas, sin nodos); sin pantalla no se dibuja nada.

const PRIO_SECTOR: int = 5
const PRIO_INICIO: int = 10
const PRIO_OBJETIVO: int = 20
const PRIO_FASE: int = 25
const PRIO_NEUTRALIZADO: int = 28
const PRIO_JEFE: int = 30

const ENTRADA: float = 0.55
const SALIDA: float = 0.35
const ESPERA_MAXIMA: float = 4.0
const COLA_MAX: int = 3
## Centro vertical del cartel (fracción de la altura): bajo la franja de alertas y lejos de la retícula.
const ALTURA: float = 0.335

var actual: Dictionary = {}
var ultimo_sonido: StringName = &""
var entradas: int = 0
var _cola: Array[Dictionary] = []


## `tipo`: &"inicio" | &"sector" | &"objetivo" | &"jefe" | &"fase" | &"neutralizado".
func pedir(tipo: StringName, titulo: String, subtitulo: String = "", antetitulo: String = "", color: Color = Paleta.CIAN_PULSO,
		prioridad: int = PRIO_INICIO, duracion: float = 3.0, sonido: StringName = &"ui_cartel") -> void:
	if titulo.is_empty():
		return
	var entrada: Dictionary = {"tipo": tipo, "titulo": titulo, "sub": subtitulo, "ante": antetitulo, "color": color,
		"prioridad": prioridad, "duracion": maxf(duracion, ENTRADA + SALIDA + 0.4), "sonido": sonido, "edad": 0.0, "espera": 0.0,
		"saliendo": false, "salida_t": 0.0}
	if actual.is_empty():
		_mostrar(entrada)
		return
	if String(actual["titulo"]) == titulo and StringName(actual["tipo"]) == tipo:
		actual["duracion"] = maxf(float(actual["duracion"]), float(actual["edad"]) + duracion * 0.6)
		return
	if prioridad > int(actual["prioridad"]):
		var desplazado: Dictionary = actual
		_mostrar(entrada)
		var resto: float = float(desplazado["duracion"]) - float(desplazado["edad"])
		if resto > 0.9 and not bool(desplazado["saliendo"]):
			desplazado["duracion"] = maxf(resto, ENTRADA + SALIDA + 0.4)
			desplazado["edad"] = 0.0
			_encolar(desplazado)
		return
	_encolar(entrada)


func _encolar(entrada: Dictionary) -> void:
	for i: int in range(_cola.size()):
		if String(_cola[i]["titulo"]) == String(entrada["titulo"]):
			_cola[i] = entrada
			return
	var pos: int = _cola.size()
	for i: int in range(_cola.size()):
		if int(_cola[i]["prioridad"]) < int(entrada["prioridad"]):
			pos = i
			break
	_cola.insert(pos, entrada)
	while _cola.size() > COLA_MAX:
		_cola.pop_back()


func _mostrar(entrada: Dictionary) -> void:
	actual = entrada
	actual["edad"] = 0.0
	actual["saliendo"] = false
	actual["salida_t"] = 0.0
	entradas += 1
	var sonido: StringName = StringName(entrada.get("sonido", &""))
	if not sonido.is_empty():
		ultimo_sonido = sonido
		Sonido.efecto(sonido)


## `detenido`: no avanza (pantalla de carga encima); el cartel espera a que se vea.
func actualizar(delta: float, detenido: bool = false) -> void:
	if detenido:
		return
	var viva: Array[Dictionary] = []
	for item: Dictionary in _cola:
		item["espera"] = float(item["espera"]) + delta
		if float(item["espera"]) < ESPERA_MAXIMA:
			viva.append(item)
	_cola = viva
	if not actual.is_empty():
		actual["edad"] = float(actual["edad"]) + delta
		if bool(actual["saliendo"]):
			actual["salida_t"] = float(actual["salida_t"]) + delta
			if float(actual["salida_t"]) >= SALIDA:
				actual = {}
		elif float(actual["edad"]) >= float(actual["duracion"]) - SALIDA or \
				(not _cola.is_empty() and int(_cola[0]["prioridad"]) > int(actual["prioridad"])):
			actual["saliendo"] = true
			actual["salida_t"] = 0.0
	if actual.is_empty() and not _cola.is_empty():
		_mostrar(_cola.pop_front())


func activo() -> StringName:
	return StringName(actual.get("tipo", &"")) if not actual.is_empty() else &""


func en_cola() -> int:
	return _cola.size()


func vaciar() -> void:
	actual = {}
	_cola.clear()


## Franja vertical que ocupa un cartel grande con subtítulo (para las pruebas de solapes): de la banda al subtítulo.
static func rect_banda(tam: Vector2, esc: float) -> Rect2:
	var alto: float = 112.0 * esc
	var arriba: float = tam.y * ALTURA - alto * 0.5
	var abajo: float = tam.y * ALTURA + alto * 0.5 + 19.0 * esc * 1.2
	return Rect2(Vector2(tam.x * 0.02, arriba), Vector2(tam.x * 0.96, abajo - arriba))


# --- Dibujo -------------------------------------------------------------------------------------------------------

## `atenuar`: 0..1, baja la opacidad (alerta urgente en pantalla).
func dibujar(lienzo: CanvasItem, tam: Vector2, esc: float, tiempo: float, atenuar: float = 0.0) -> void:
	if actual.is_empty():
		return
	var edad: float = float(actual["edad"])
	var t_in: float = clampf(edad / ENTRADA, 0.0, 1.0)
	var t_out: float = clampf(float(actual["salida_t"]) / SALIDA, 0.0, 1.0) if bool(actual["saliendo"]) else 0.0
	var tipo: StringName = StringName(actual["tipo"])
	var col: Color = actual["color"] as Color
	var grande: bool = tipo in [&"inicio", &"jefe", &"neutralizado"]
	var opacidad: float = (1.0 - t_out) * lerpf(1.0, 0.38, clampf(atenuar, 0.0, 1.0))
	if opacidad <= 0.01:
		return
	var centro: Vector2 = Vector2(tam.x * 0.5, tam.y * ALTURA)
	var f_tit: int = maxi(22, roundi((50.0 if grande else 34.0) * esc))
	var f_ante: int = maxi(11, roundi(15.0 * esc))
	var f_sub: int = maxi(12, roundi(19.0 * esc))
	var f_titulo: Font = TemaUI.fuente_titulo()
	var f_texto: Font = TemaUI.fuente_cuerpo()
	var titulo: String = String(actual["titulo"]).to_upper()
	var ante: String = String(actual["ante"]).to_upper()
	var sub: String = String(actual["sub"])
	# Medidas de texto una vez por cartel y tamaño (no en cada frame).
	if int(actual.get("medido", -1)) != f_tit:
		actual["medido"] = f_tit
		actual["ancho_tit"] = f_titulo.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, f_tit).x
		actual["ancho_sub"] = f_texto.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, f_sub).x if not sub.is_empty() else 0.0
		actual["ancho_ante"] = f_titulo.get_string_size(ante, HORIZONTAL_ALIGNMENT_LEFT, -1, f_ante).x if not ante.is_empty() else 0.0
	var ancho_tit: float = float(actual["ancho_tit"])
	var ancho_sub: float = float(actual["ancho_sub"])
	var media: float = minf(maxf(ancho_tit, ancho_sub) * 0.5 + 150.0 * esc, tam.x * 0.48)
	# Apertura: los filos crecen desde el centro (ease-out); cierre: se recogen hacia el centro.
	var abre: float = 1.0 - pow(1.0 - clampf(t_in / 0.6, 0.0, 1.0), 3.0)
	abre *= 1.0 - t_out * t_out
	var semi: float = media * abre
	var alto: float = (112.0 if grande else 84.0) * esc * (0.25 + 0.75 * clampf(t_in / 0.45, 0.0, 1.0)) * (1.0 - t_out * 0.6)
	var y0: float = centro.y - alto * 0.5
	var y1: float = centro.y + alto * 0.5
	# Banda oscura con degradado hacia los lados.
	var fondo: Color = Color(col.r * 0.06, col.g * 0.06 + 0.01, col.b * 0.08 + 0.025, 0.72 * opacidad)
	var nada: Color = Color(fondo.r, fondo.g, fondo.b, 0.0)
	for lado: float in [-1.0, 1.0]:
		var xb: float = centro.x + lado * semi
		var xm: float = centro.x + lado * semi * 0.55
		EstiloHud.degradado(lienzo, PackedVector2Array([Vector2(centro.x, y0), Vector2(xm, y0), Vector2(xm, y1), Vector2(centro.x, y1)]),
			PackedColorArray([fondo, fondo, fondo, fondo]))
		EstiloHud.degradado(lienzo, PackedVector2Array([Vector2(xm, y0), Vector2(xb, y0), Vector2(xb, y1), Vector2(xm, y1)]),
			PackedColorArray([fondo, nada, nada, fondo]))
	# Líneas de escaneo dentro de la banda.
	if alto > 8.0 and semi > 20.0:
		var segs: PackedVector2Array = PackedVector2Array()
		var y: float = y0 + 2.0
		while y < y1 - 1.0:
			segs.append(Vector2(centro.x - semi * 0.8, y))
			segs.append(Vector2(centro.x + semi * 0.8, y))
			y += 3.0 * maxf(esc, 0.75)
		lienzo.draw_multiline(segs, EstiloHud.alfa(col, 0.05 * opacidad), 1.0)
	# Filos de luz arriba y abajo (más brillantes en el centro) con halo.
	for y_f: float in [y0, y1]:
		for lado: float in [-1.0, 1.0]:
			var xb2: float = centro.x + lado * semi
			EstiloHud.degradado(lienzo, PackedVector2Array([Vector2(centro.x, y_f - 3.0 * esc), Vector2(xb2, y_f - 3.0 * esc), Vector2(xb2, y_f + 3.0 * esc), Vector2(centro.x, y_f + 3.0 * esc)]),
				PackedColorArray([EstiloHud.alfa(col, 0.22 * opacidad), EstiloHud.alfa(col, 0.0), EstiloHud.alfa(col, 0.0), EstiloHud.alfa(col, 0.22 * opacidad)]))
			EstiloHud.degradado(lienzo, PackedVector2Array([Vector2(centro.x, y_f - 0.9 * esc), Vector2(xb2, y_f - 0.9 * esc), Vector2(xb2, y_f + 0.9 * esc), Vector2(centro.x, y_f + 0.9 * esc)]),
				PackedColorArray([EstiloHud.alfa(col.lightened(0.35), opacidad), EstiloHud.alfa(col, 0.0), EstiloHud.alfa(col, 0.0), EstiloHud.alfa(col.lightened(0.35), opacidad)]))
	# Franjas de peligro (jefe) a los lados del título, que se desplazan.
	if tipo == &"jefe" and abre > 0.6:
		var latido: float = 0.55 + 0.45 * sin(tiempo * 9.0)
		for lado2: float in [-1.0, 1.0]:
			var x_ini: float = centro.x + lado2 * (ancho_tit * 0.5 + 34.0 * esc)
			var lote: EstiloHud.Lote = EstiloHud.Lote.new()
			for k: int in range(7):
				var paso: float = 16.0 * esc
				var x_k: float = x_ini + lado2 * (float(k) * paso + fposmod(tiempo * 26.0 * esc, paso))
				var a_k: float = (1.0 - float(k) / 7.0) * opacidad * latido
				lote.cuad(x_k - 4.0 * esc, centro.y - 13.0 * esc, 7.0 * esc, 26.0 * esc, 9.0 * esc * -lado2, EstiloHud.alfa(col, 0.85 * a_k))
			lote.pintar(lienzo)
	# Antetítulo (arriba), título y subtítulo.
	var entra_txt: float = clampf((edad - 0.12) / 0.45, 0.0, 1.0)
	var e_txt: float = 1.0 - pow(1.0 - entra_txt, 3.0)
	var a_txt: float = e_txt * opacidad
	if a_txt <= 0.01:
		return
	var base_tit: float = centro.y + float(f_tit) * 0.36 + (4.0 * esc if not ante.is_empty() else 0.0)
	if not sub.is_empty():
		base_tit -= float(f_sub) * 0.55
	if not ante.is_empty():
		var y_ante: float = base_tit - float(f_tit) * 0.92
		var ancho_ante: float = float(actual["ancho_ante"])
		EstiloHud.texto(lienzo, f_titulo, ante, Vector2(centro.x, y_ante), f_ante, EstiloHud.alfa(col.lightened(0.2), a_txt), 1, maxi(2, roundi(3.0 * esc)))
		for lado3: float in [-1.0, 1.0]:
			var xa: float = centro.x + lado3 * (ancho_ante * 0.5 + 12.0 * esc)
			lienzo.draw_line(Vector2(xa, y_ante - float(f_ante) * 0.35), Vector2(xa + lado3 * 40.0 * esc * e_txt, y_ante - float(f_ante) * 0.35),
				EstiloHud.alfa(col, 0.8 * a_txt), maxf(1.0, 1.5 * esc))
	# Título: entra desde abajo con el tracking cerrándose (se dibuja con un halo del color debajo).
	var desliz: float = (1.0 - e_txt) * 18.0 * esc
	var pos_tit: Vector2 = Vector2(centro.x, base_tit + desliz)
	EstiloHud.texto(lienzo, f_titulo, titulo, pos_tit, f_tit, EstiloHud.alfa(Color(1.0, 0.99, 0.97), a_txt), 1)
	# Barrido de luz sobre el título (una vez al entrar; el jefe lo repite).
	var fase_b: float = (edad - 0.3) / 0.7
	if tipo == &"jefe" and edad > 1.2:
		fase_b = fposmod(edad - 1.2, 1.6) / 0.7
	if fase_b >= 0.0 and fase_b <= 1.0:
		var bx: float = lerpf(centro.x - ancho_tit * 0.6, centro.x + ancho_tit * 0.6, fase_b)
		var ht: float = float(f_tit)
		EstiloHud.barrido(lienzo, bx, pos_tit.y - ht * 0.95, pos_tit.y + ht * 0.2, 64.0 * esc, ht * 0.4,
			0.26 * a_txt * (1.0 - absf(fase_b - 0.5) * 2.0))
	if not sub.is_empty():
		var a_sub: float = clampf((edad - 0.3) / 0.4, 0.0, 1.0) * opacidad
		EstiloHud.texto(lienzo, f_texto, sub, Vector2(centro.x, pos_tit.y + float(f_sub) * 1.45), f_sub, EstiloHud.alfa(EstiloHud.TEXTO, 0.92 * a_sub), 1)
	# Ícono de objetivo cumplido / neutralizado a la izquierda del título.
	if tipo in [&"objetivo", &"neutralizado"]:
		var r_i: float = float(f_tit) * 0.34
		EstiloHud.icono(lienzo, &"check", Vector2(centro.x - ancho_tit * 0.5 - r_i - 16.0 * esc, pos_tit.y - float(f_tit) * 0.34), r_i,
			EstiloHud.alfa(col.lightened(0.2), a_txt))
