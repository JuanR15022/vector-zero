class_name EfectoPrueba
extends Control
## Animación del código de prueba (4-6 s, saltable). Se dibuja a pantalla completa con primitivas (sin texturas ni cuadrados):
##   1. TORRENTE: columnas de glifos de datos caen en espiral hacia la nave, con anillos de carga que se cierran sobre ella.
##   2. EQUIPO: los iconos reales de armas, mejoras, naves, habilidades y créditos del juego vuelan en espiral hacia la nave y
##      se funden en ella (un destello y un tic por cada uno).
##   3. ESTALLIDO: destello blanco, ondas de choque, rayos y chispas; ahí se aplica todo (señal `impacto`).
##   4. TÍTULO: banda de cabina con "ACCESO TOTAL · VECTOR-0", barrido de luz y la cuenta de lo desbloqueado.
## La versión inversa (desactivar) es corta (~1,9 s) y en naranja: los iconos salen de la nave, vuelve el estado anterior en
## el estallido inverso y el cartel dice "ACCESO REVOCADO". Cualquier botón la salta. Sin pantalla (headless) no dibuja
## nada: la lógica (`avanzar`, señales) sigue funcionando y se puede probar.

signal impacto
signal terminado

## Solo para pruebas: dibuja también sin pantalla (el renderizador vacío acepta los comandos) para ejercitar todas las rutas.
static var dibujar_en_headless: bool = false

var inverso: bool = false
var tiempo: float = 0.0
var duracion: float = 5.4
var t_impacto: float = 3.7
var centro: Vector2 = Vector2(960.0, 640.0)
var tam: Vector2 = Vector2(1920.0, 1080.0)
var impactado: bool = false
var finalizado: bool = false
var llegadas: int = 0
var saltado: bool = false
## Cuántas veces se ha dibujado (pruebas).
var dibujos: int = 0

var _glifos: Array[Dictionary] = []
var _iconos: Array[Dictionary] = []
var _chispas: Array[Dictionary] = []
var _rayos: Array[float] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _fuente_datos: Font = null
var _fuente_titulo: Font = null
var _cuentas: Array[int] = [0, 0, 0]


## Iconos del equipo que vuelan hacia la nave: {"icono": id de EstiloHud.icono, "color": Color, "tipo": StringName}.
static func lista_iconos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for aid: StringName in DatosRareza.ORDEN:
		var secundaria: bool = StringName(DatosRareza.arma(aid).get("ranura", &"primaria")) == &"secundaria"
		lista.append({"icono": &"misil" if secundaria else &"laser", "color": DatosRareza.color_de_arma(aid), "tipo": &"arma"})
	var iconos_rama: Dictionary = {"armas": &"laser", "escudo": &"escudo", "motor": &"turbo"}
	var colores_rama: Dictionary = {"armas": TemaUI.ROJO, "escudo": TemaUI.CIAN, "motor": TemaUI.NARANJA}
	for rama: String in DatosMejoras.RAMAS:
		lista.append({"icono": StringName(iconos_rama.get(rama, &"check")), "color": colores_rama.get(rama, TemaUI.CIAN), "tipo": &"mejora"})
	for nid: StringName in DatosNaves.ORDEN:
		lista.append({"icono": &"casco", "color": DatosRareza.color_rareza(FichaEquipo.rareza_nave(nid)), "tipo": &"nave"})
	for id: StringName in DatosPilotos.ORDEN:
		var habilidad: Dictionary = DatosPilotos.ficha(id)
		lista.append({"icono": habilidad["activa"], "color": habilidad["color"], "tipo": &"habilidad"})
	for _k: int in range(int(DatosCodigoPrueba.ANIM["creditos_iconos"])):
		lista.append({"icono": &"nucleo", "color": TemaUI.AMARILLO, "tipo": &"credito"})
	return lista


## `centro_nave`: dónde está la nave en pantalla; `tam_pantalla`: tamaño del lienzo.
func configurar(centro_nave: Vector2, tam_pantalla: Vector2, es_inverso: bool = false) -> void:
	centro = centro_nave
	tam = tam_pantalla
	inverso = es_inverso
	duracion = float(DatosCodigoPrueba.ANIM["inverso_duracion" if es_inverso else "duracion"])
	t_impacto = float(DatosCodigoPrueba.ANIM["inverso_impacto" if es_inverso else "impacto"])
	tiempo = 0.0
	impactado = false
	finalizado = false
	saltado = false
	llegadas = 0
	_cuentas = [DatosNaves.ORDEN.size(), DatosRareza.ORDEN.size(), DatosPilotos.ORDEN.size()]
	_rng.seed = 7743
	_construir_particulas()


func _construir_particulas() -> void:
	var radio_max: float = tam.length() * 0.5
	_glifos.clear()
	for _i: int in range(int(DatosCodigoPrueba.ANIM["glifos"])):
		_glifos.append({
			"a0": _rng.randf() * TAU, "r0": radio_max * _rng.randf_range(0.35, 1.0), "fase": _rng.randf(),
			"vel": _rng.randf_range(0.32, 0.78), "giro": _rng.randf_range(1.2, 3.2) * (1.0 if _rng.randf() < 0.5 else -1.0),
			"car": DatosCodigoPrueba.GLIFOS[_rng.randi_range(0, DatosCodigoPrueba.GLIFOS.length() - 1)],
			"tam": _rng.randi_range(13, 21),
		})
	var tipos: Array[Dictionary] = lista_iconos()
	# Orden mezclado (determinista) para que los tipos lleguen revueltos.
	for i: int in range(tipos.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: Dictionary = tipos[i]
		tipos[i] = tipos[j]
		tipos[j] = tmp
	_iconos.clear()
	var vuelo: float = 1.15 if not inverso else 1.1
	var inicio: float = 0.35 if not inverso else t_impacto
	var hueco: float = maxf(0.0, (t_impacto - 0.25 - vuelo - inicio) if not inverso else (duracion - t_impacto - vuelo - 0.1))
	var n: int = maxi(1, tipos.size() - 1)
	for i: int in range(tipos.size()):
		var it: Dictionary = tipos[i].duplicate()
		it["salida"] = inicio + hueco * float(i) / float(n)
		it["vuelo"] = vuelo
		it["a0"] = _rng.randf() * TAU
		it["r0"] = radio_max * _rng.randf_range(0.7, 1.0)
		it["giro"] = _rng.randf_range(1.6, 2.7) * (1.0 if _rng.randf() < 0.5 else -1.0)
		it["llego"] = false
		_iconos.append(it)
	_chispas.clear()
	for _i: int in range(int(DatosCodigoPrueba.ANIM["chispas"])):
		_chispas.append({"a": _rng.randf() * TAU, "v": _rng.randf_range(260.0, 980.0), "vida": _rng.randf_range(0.8, 1.6),
			"r": _rng.randf_range(1.6, 3.6), "c": _rng.randi_range(0, 2)})
	_rayos.clear()
	for k: int in range(int(DatosCodigoPrueba.ANIM["rayos"])):
		_rayos.append(TAU * float(k) / float(int(DatosCodigoPrueba.ANIM["rayos"])) + _rng.randf_range(-0.05, 0.05))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fuente_datos = TemaUI.fuente_dato()
	_fuente_titulo = TemaUI.fuente_titulo()
	if _glifos.is_empty():
		configurar(centro, tam, inverso)
	Sonido.efecto(&"transicion_whoosh" if inverso else &"emp_carga")


func _process(delta: float) -> void:
	avanzar(delta)
	if DisplayServer.get_name() != "headless" or dibujar_en_headless:
		queue_redraw()


## Lógica pura (testeable sin pantalla): avanza el reloj, cuenta llegadas y lanza `impacto` y `terminado`.
func avanzar(delta: float) -> void:
	if finalizado:
		return
	tiempo += delta
	if not inverso:
		for it: Dictionary in _iconos:
			if not bool(it["llego"]) and tiempo >= float(it["salida"]) + float(it["vuelo"]):
				it["llego"] = true
				llegadas += 1
				if llegadas % 4 == 1:
					Sonido.efecto(&"ui_puntos")
	if not impactado and tiempo >= t_impacto:
		impactado = true
		Sonido.efecto(&"emp_detonacion")
		Sonido.efecto(&"transicion_whoosh" if inverso else &"medalla_oro")
		impacto.emit()
	if tiempo >= duracion:
		finalizado = true
		terminado.emit()


## Salta la animación: aplica el estallido si no había llegado y termina.
func saltar() -> void:
	if finalizado:
		return
	saltado = true
	if not impactado:
		tiempo = maxf(tiempo, t_impacto)
		avanzar(0.0)
	tiempo = maxf(tiempo, duracion)
	avanzar(0.0)


func _input(evento: InputEvent) -> void:
	if finalizado or not is_visible_in_tree():
		return
	var pulsado: bool = (evento is InputEventKey and evento.pressed and not evento.echo) \
		or (evento is InputEventJoypadButton and evento.pressed) or (evento is InputEventMouseButton and evento.pressed)
	if pulsado:
		get_viewport().set_input_as_handled()
		saltar()


# --- Dibujo ------------------------------------------------------------------------------------------------------------

func _color_principal() -> Color:
	return DatosCodigoPrueba.COLOR_REVERSA if inverso else DatosCodigoPrueba.COLOR_ACTIVAR


func _draw() -> void:
	if (DisplayServer.get_name() == "headless" and not dibujar_en_headless) or finalizado:
		return
	dibujos += 1
	var col: Color = _color_principal()
	var carga: float = clampf(tiempo / t_impacto, 0.0, 1.0)
	var post: float = maxf(0.0, tiempo - t_impacto)
	var cola: float = clampf((duracion - tiempo) / 0.9, 0.0, 1.0)
	# Velo oscuro: entra rápido, sale al final.
	var velo: float = clampf(tiempo / 0.45, 0.0, 1.0) * 0.55 * cola
	draw_rect(Rect2(Vector2.ZERO, tam), Color(0.0, 0.012, 0.035, velo))
	_dibujar_escaneo(col, velo)
	var intensidad: float = 1.0 if not inverso else 0.0
	if not inverso:
		intensidad = clampf(tiempo / 0.6, 0.0, 1.0) * (1.0 - clampf(post / 0.55, 0.0, 1.0))
		_dibujar_glifos(col, intensidad)
		_dibujar_anillos_carga(col, carga, post)
	_dibujar_iconos(post)
	_dibujar_nucleo(col, carga, post)
	if impactado or tiempo >= t_impacto:
		_dibujar_estallido(col, post)
		_dibujar_titulo(col, post, cola)
	_dibujar_pie(cola)


func _dibujar_escaneo(col: Color, velo: float) -> void:
	if velo <= 0.01:
		return
	var segs: PackedVector2Array = PackedVector2Array()
	var y: float = fposmod(tiempo * 140.0, 36.0)
	while y < tam.y:
		segs.append(Vector2(0.0, y))
		segs.append(Vector2(tam.x, y))
		y += 36.0
	draw_multiline(segs, Color(col.r, col.g, col.b, 0.045 * velo / 0.55), 1.0)
	# Una barra de luz recorre la pantalla de arriba abajo mientras carga.
	var barra: float = fposmod(tiempo * 0.45, 1.0) * tam.y
	EstiloHud.degradado(self, PackedVector2Array([Vector2(0, barra - 70.0), Vector2(tam.x, barra - 70.0), Vector2(tam.x, barra), Vector2(0, barra)]),
		PackedColorArray([Color(col.r, col.g, col.b, 0.0), Color(col.r, col.g, col.b, 0.0), Color(col.r, col.g, col.b, 0.10 * velo / 0.55),
			Color(col.r, col.g, col.b, 0.10 * velo / 0.55)]))


func _dibujar_glifos(col: Color, intensidad: float) -> void:
	if intensidad <= 0.01:
		return
	for g: Dictionary in _glifos:
		var u: float = fposmod(float(g["fase"]) + tiempo * float(g["vel"]), 1.0)
		var r: float = float(g["r0"]) * pow(1.0 - u, 1.7) + 18.0
		var ang: float = float(g["a0"]) + float(g["giro"]) * u
		var pos: Vector2 = centro + Vector2(cos(ang), sin(ang) * 0.78) * r
		var u2: float = maxf(0.0, u - 0.035)
		var r2: float = float(g["r0"]) * pow(1.0 - u2, 1.7) + 18.0
		var ang2: float = float(g["a0"]) + float(g["giro"]) * u2
		var pos2: Vector2 = centro + Vector2(cos(ang2), sin(ang2) * 0.78) * r2
		var a: float = intensidad * pow(sin(u * PI), 0.6)
		var cercania: float = 1.0 - clampf(r / 260.0, 0.0, 1.0)
		var c: Color = col.lerp(Color(1.0, 1.0, 1.0), cercania * 0.85)
		draw_line(pos2, pos, Color(c.r, c.g, c.b, a * 0.35), 1.5)
		draw_string(_fuente_datos, pos, String(g["car"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(g["tam"]), Color(c.r, c.g, c.b, a * 0.9))


func _dibujar_anillos_carga(col: Color, carga: float, post: float) -> void:
	if post > 0.0:
		return
	var a: float = clampf(carga * 2.0, 0.0, 1.0)
	for k: int in range(3):
		var f: float = fposmod(tiempo * (0.7 + carga * 0.9) + float(k) / 3.0, 1.0)
		var r: float = lerpf(300.0 - carga * 60.0, 46.0, f)
		draw_arc(centro, r, 0.0, TAU, 64, Color(col.r, col.g, col.b, a * 0.5 * sin(f * PI)), 2.0, true)
	# Arcos de objetivo que giran en sentidos opuestos y se cierran al cargar.
	for k: int in range(4):
		var giro: float = tiempo * (2.2 if k % 2 == 0 else -1.6) + float(k) * TAU / 4.0
		var abre: float = lerpf(0.5, 1.15, carga)
		draw_arc(centro, 92.0 + float(k % 2) * 16.0, giro, giro + abre, 18, Color(1.0, 1.0, 1.0, a * 0.65), 3.0, true)


func _posicion_icono(it: Dictionary, u: float) -> Vector2:
	var r: float = float(it["r0"]) * pow(1.0 - u, 1.8) + 10.0
	var ang: float = float(it["a0"]) + float(it["giro"]) * u
	return centro + Vector2(cos(ang), sin(ang) * 0.78) * r


func _dibujar_iconos(post: float) -> void:
	var radio: float = float(DatosCodigoPrueba.ANIM["icono_radio"])
	for it: Dictionary in _iconos:
		var t_i: float = tiempo - float(it["salida"])
		if t_i < 0.0:
			continue
		var u: float = clampf(t_i / float(it["vuelo"]), 0.0, 1.0)
		var color: Color = it["color"] as Color
		if inverso:
			# Salen de la nave hacia fuera y se apagan.
			var uu: float = 1.0 - u
			var alfa_s: float = 1.0 - u
			var p_s: Vector2 = _posicion_icono(it, uu)
			EstiloHud.icono(self, StringName(it["icono"]), p_s, radio * (0.5 + 0.7 * u), EstiloHud.alfa(color.lightened(0.15), alfa_s))
			continue
		if u >= 1.0:
			continue
		var pos: Vector2 = _posicion_icono(it, u)
		var alfa: float = clampf(u * 6.0, 0.0, 1.0) * (1.0 - pow(u, 6.0) * 0.6)
		# Estela: cinco puntos hacia atrás en su trayectoria.
		for k: int in range(1, 6):
			var uk: float = maxf(0.0, u - float(k) * 0.035)
			var pk: Vector2 = _posicion_icono(it, uk)
			draw_circle(pk, maxf(1.0, radio * 0.28 * (1.0 - float(k) / 6.0)), Color(color.r, color.g, color.b, alfa * 0.4 * (1.0 - float(k) / 6.0)))
		# Halo suave y el icono real (el mismo del HUD).
		draw_circle(pos, radio * (1.25 - 0.4 * u), Color(color.r, color.g, color.b, 0.12 * alfa))
		EstiloHud.icono(self, StringName(it["icono"]), pos, radio * (1.0 - 0.5 * u), EstiloHud.alfa(color.lightened(0.2), alfa))
	# Destello de cada llegada reciente sobre la nave.
	if not inverso and post <= 0.0:
		for it2: Dictionary in _iconos:
			var t_l: float = tiempo - (float(it2["salida"]) + float(it2["vuelo"]))
			if t_l >= 0.0 and t_l < 0.22:
				var c2: Color = it2["color"] as Color
				draw_arc(centro, 22.0 + t_l * 220.0, 0.0, TAU, 28, Color(c2.r, c2.g, c2.b, (1.0 - t_l / 0.22) * 0.7), 2.0, true)


func _dibujar_nucleo(col: Color, carga: float, post: float) -> void:
	# La nave se envuelve en luz: capas concéntricas cuyo radio y brillo crecen con la carga.
	var base: float = (24.0 + 80.0 * carga * carga) * (1.0 + 0.08 * sin(tiempo * 18.0))
	if inverso:
		base = 40.0 * (1.0 - clampf(tiempo / duracion, 0.0, 1.0))
	if post > 0.0 and not inverso:
		base *= 1.0 - clampf(post / 0.5, 0.0, 1.0)
	if base <= 1.0:
		return
	for k: int in range(5):
		var f: float = 1.0 - float(k) / 5.0
		draw_circle(centro, base * (0.5 + 0.5 * f * 2.0), Color(col.r, col.g, col.b, 0.07 + 0.05 * (1.0 - f)))
	draw_circle(centro, base * 0.34, Color(1.0, 1.0, 1.0, 0.5 + 0.4 * carga))


func _dibujar_estallido(col: Color, post: float) -> void:
	var anim: Dictionary = DatosCodigoPrueba.ANIM
	var reducir: bool = Ajustes.reducir_destellos()
	var dur_destello: float = float(anim["destello"])
	# Destello de pantalla.
	var f: float = clampf(1.0 - post / dur_destello, 0.0, 1.0)
	if f > 0.0:
		draw_rect(Rect2(Vector2.ZERO, tam), Color(1.0, 1.0, 1.0, pow(f, 1.6) * (0.28 if reducir else 0.9)))
		draw_circle(centro, 90.0 + post * 700.0, Color(1.0, 1.0, 1.0, pow(f, 2.0) * 0.55))
	# Ondas de choque.
	for k: int in range(3):
		var p: float = post - float(k) * 0.09
		if p <= 0.0:
			continue
		var a: float = clampf(1.0 - p / 1.2, 0.0, 1.0)
		var c: Color = Color(1.0, 1.0, 1.0).lerp(col, clampf(p / 0.5, 0.0, 1.0))
		if inverso:
			# En la inversa la onda se cierra hacia la nave.
			draw_arc(centro, maxf(6.0, 700.0 * (1.0 - clampf(p / 0.9, 0.0, 1.0))), 0.0, TAU, 72, Color(c.r, c.g, c.b, a), 5.0 - float(k), true)
		else:
			draw_arc(centro, p * (950.0 + float(k) * 280.0), 0.0, TAU, 72, Color(c.r, c.g, c.b, a), 7.0 - float(k) * 2.0, true)
	# Rayos que salen de la nave.
	var largo: float = tam.length() * clampf(post / 0.45, 0.0, 1.0)
	var a_rayo: float = clampf(1.0 - post / 1.0, 0.0, 1.0)
	if a_rayo > 0.0 and not reducir:
		for i: int in range(_rayos.size()):
			var ang: float = _rayos[i]
			var dir: Vector2 = Vector2(cos(ang), sin(ang))
			var ini: float = 40.0 + post * 120.0
			var fin: float = ini + largo * (0.25 if i % 2 == 0 else 0.6)
			draw_line(centro + dir * ini, centro + dir * fin, Color(col.r, col.g, col.b, a_rayo * (0.7 if i % 2 == 0 else 0.4)),
				3.0 if i % 2 == 0 else 1.5)
	# Chispas (amarillo, blanco, color principal).
	if not inverso:
		for s: Dictionary in _chispas:
			var vida: float = float(s["vida"])
			if post >= vida:
				continue
			var ang_s: float = float(s["a"])
			var d: float = float(s["v"]) * post * (1.0 - 0.35 * post / vida)
			var cs: Color = [Color(1.0, 0.9, 0.35), Color(1.0, 1.0, 1.0), col][int(s["c"])] as Color
			draw_circle(centro + Vector2(cos(ang_s), sin(ang_s)) * d, float(s["r"]) * (1.0 - post / vida * 0.6),
				Color(cs.r, cs.g, cs.b, 1.0 - post / vida))


func _texto_espaciado(fuente: Font, texto: String, c: Vector2, tam_f: int, color: Color, espacio: float) -> void:
	var anchos: Array[float] = []
	var total: float = 0.0
	for letra: String in texto:
		var w: float = fuente.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_f).x
		anchos.append(w)
		total += w + espacio
	total -= espacio
	var x: float = c.x - total * 0.5
	for i: int in range(texto.length()):
		var letra_i: String = texto[i]
		draw_string_outline(fuente, Vector2(x, c.y), letra_i, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_f, maxi(2, roundi(float(tam_f) * 0.12)),
			Color(0.0, 0.02, 0.05, color.a * 0.9))
		draw_string(fuente, Vector2(x, c.y), letra_i, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_f, color)
		x += anchos[i] + espacio


func _dibujar_titulo(col: Color, post: float, cola: float) -> void:
	var e_ent: float = 1.0 - pow(1.0 - clampf(post / 0.6, 0.0, 1.0), 3.0)
	var a: float = e_ent * cola
	if a <= 0.01:
		return
	var esc: float = clampf(minf(tam.x / 1920.0, tam.y / 1080.0), 0.5, 1.6)
	var cx: float = tam.x * 0.5
	var cy: float = tam.y * 0.27
	var semi: float = tam.x * 0.36 * e_ent
	var alto: float = 150.0 * esc * (0.3 + 0.7 * clampf(post / 0.4, 0.0, 1.0))
	var y0: float = cy - alto * 0.5
	var y1: float = cy + alto * 0.5
	var fondo: Color = Color(col.r * 0.05, col.g * 0.05 + 0.01, col.b * 0.07 + 0.02, 0.78 * a)
	var nada: Color = Color(fondo.r, fondo.g, fondo.b, 0.0)
	for lado: float in [-1.0, 1.0]:
		var xb: float = cx + lado * semi
		var xm: float = cx + lado * semi * 0.5
		EstiloHud.degradado(self, PackedVector2Array([Vector2(cx, y0), Vector2(xm, y0), Vector2(xm, y1), Vector2(cx, y1)]),
			PackedColorArray([fondo, fondo, fondo, fondo]))
		EstiloHud.degradado(self, PackedVector2Array([Vector2(xm, y0), Vector2(xb, y0), Vector2(xb, y1), Vector2(xm, y1)]),
			PackedColorArray([fondo, nada, nada, fondo]))
		# Filos de luz arriba y abajo, más brillantes en el centro.
		for y_f: float in [y0, y1]:
			EstiloHud.degradado(self, PackedVector2Array([Vector2(cx, y_f - 1.2), Vector2(xb, y_f - 1.2), Vector2(xb, y_f + 1.2), Vector2(cx, y_f + 1.2)]),
				PackedColorArray([EstiloHud.alfa(col.lightened(0.4), a), EstiloHud.alfa(col, 0.0), EstiloHud.alfa(col, 0.0), EstiloHud.alfa(col.lightened(0.4), a)]))
	var f_tit: int = roundi(66.0 * esc)
	var f_sub: int = roundi(24.0 * esc)
	var f_lista: int = roundi(17.0 * esc)
	var espacio: float = lerpf(46.0, 8.0, e_ent) * esc
	var clave_tit: String = "PRUEBA_REV_TITULO" if inverso else "PRUEBA_ANIM_TITULO"
	var clave_sub: String = "PRUEBA_REV_SUB" if inverso else "PRUEBA_ANIM_SUB"
	_texto_espaciado(_fuente_titulo, tr(clave_tit).to_upper(), Vector2(cx, cy + float(f_tit) * 0.1), f_tit, Color(1.0, 0.99, 0.96, a), espacio)
	_texto_espaciado(_fuente_titulo, tr(clave_sub).to_upper(), Vector2(cx, cy + float(f_tit) * 0.1 + float(f_sub) * 1.5), f_sub,
		Color(col.lightened(0.25).r, col.lightened(0.25).g, col.lightened(0.25).b, a * clampf((post - 0.25) / 0.4, 0.0, 1.0)), 5.0 * esc)
	# Barrido de luz sobre el título.
	var fase: float = (post - 0.2) / 0.8
	if fase >= 0.0 and fase <= 1.0:
		var bx: float = lerpf(cx - semi * 0.9, cx + semi * 0.9, fase)
		EstiloHud.barrido(self, bx, y0 + 8.0, y1 - 8.0, 90.0 * esc, 26.0 * esc, 0.3 * a * (1.0 - absf(fase - 0.5) * 2.0))
	# Cuenta de lo desbloqueado (sube de 0 al total) o aviso de estado restaurado.
	if not inverso:
		var avance: float = clampf((post - 0.5) / 0.7, 0.0, 1.0)
		var texto: String = tr("PRUEBA_ANIM_LISTA") % [roundi(avance * float(_cuentas[0])), roundi(avance * float(_cuentas[1])),
			roundi(avance * float(_cuentas[2]))]
		var ancho: float = _fuente_datos.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, f_lista).x
		draw_string(_fuente_datos, Vector2(cx - ancho * 0.5, y1 + 34.0 * esc), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, f_lista,
			Color(0.93, 0.97, 1.0, a * clampf((post - 0.45) / 0.4, 0.0, 1.0)))


func _dibujar_pie(cola: float) -> void:
	if saltado or tiempo < 0.8:
		return
	var texto: String = tr("PRUEBA_ANIM_SALTAR")
	var tam_f: int = 15
	var ancho: float = _fuente_datos.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_f).x
	draw_string(_fuente_datos, Vector2(tam.x * 0.5 - ancho * 0.5, tam.y - 42.0), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam_f,
		Color(0.6, 0.74, 0.85, 0.55 * cola))
