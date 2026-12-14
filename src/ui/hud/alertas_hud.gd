class_name AlertasHud
extends RefCounted
## Gestor de alertas del HUD (fase 11): UNA alerta visible a la vez, con prioridad
## MISIL > FIJACIÓN > LÍMITE > ESCUDO BAJO > objetivo cumplido > otras. La de mayor prioridad reemplaza a la menor
## (que vuelve a la cola si le queda tiempo); las menores esperan en una cola corta y caducan si esperan demasiado.
## Dos tipos: `avisar()` (aviso puntual con duración) y `sostener()` (condición continua: se llama cada frame mientras
## dure, con duración mínima en pantalla). Cada alerta entra con escala + barrido, sale encogiéndose, y suena al entrar.

const PRIO_MISIL: int = 50
const PRIO_FIJACION: int = 40
const PRIO_LIMITE: int = 35
const PRIO_ESCUDO: int = 30
const PRIO_OBJETIVO: int = 20
const PRIO_OTRA: int = 10

const ENTRADA: float = 0.22
const SALIDA: float = 0.2
const MINIMO_SOSTENIDA: float = 0.8
const ESPERA_MAXIMA: float = 3.0
const COLA_MAX: int = 3
## v1.5: segundos mínimos que le deben quedar de plazo a un aviso para que valga la pena enseñarlo.
const MINIMO_VISIBLE: float = 0.25

var actual: Dictionary = {}
var ultimo_sonido: StringName = &""
var entradas: int = 0
var _cola: Array[Dictionary] = []
var _sostenidas: Dictionary = {}
## Reloj propio (s): los avisos con plazo guardan cuándo vencen ("vence"), así el plazo cuenta desde que se pidieron
## aunque esperen, se muestren y vuelvan a la cola (revisión Codex).
var _reloj: float = 0.0


## Aviso puntual (cartel, objetivo cumplido, esquivado...).
## `plazo` (> 0): segundos tras los que el aviso ya no sirve (p. ej. el ataque del jefe ya salió). Si espera en la cola
## más que eso, se descarta; si entra tarde, solo dura lo que le queda.
func avisar(id: StringName, prioridad: int, texto: String, color: Color, icono: StringName = &"", duracion: float = 2.4, sonido: StringName = &"", plazo: float = -1.0) -> void:
	_pedir({"id": id, "prioridad": prioridad, "texto": texto, "color": color, "icono": icono, "duracion": maxf(duracion, 0.4),
		"sonido": sonido, "sostenida": false, "progreso": -1.0, "vence": _reloj + plazo if plazo > 0.0 else -1.0})


## Condición continua (misil, fijación, escudo bajo, límite): llamar cada frame mientras se cumpla, ANTES de actualizar().
func sostener(id: StringName, prioridad: int, texto: String, color: Color, icono: StringName = &"", sonido: StringName = &"", progreso: float = -1.0) -> void:
	_sostenidas[id] = progreso
	if not actual.is_empty() and actual["id"] == id:
		actual["texto"] = texto
		actual["color"] = color
		actual["progreso"] = progreso
		if bool(actual["saliendo"]):
			# Volvió la condición mientras salía: entra de nuevo sin repetir el sonido.
			actual["saliendo"] = false
			actual["salida_t"] = 0.0
		return
	for item: Dictionary in _cola:
		if item["id"] == id:
			item["progreso"] = progreso
			return
	_pedir({"id": id, "prioridad": prioridad, "texto": texto, "color": color, "icono": icono, "duracion": MINIMO_SOSTENIDA,
		"sonido": sonido, "sostenida": true, "progreso": progreso})


func _pedir(entrada: Dictionary) -> void:
	entrada["edad"] = 0.0
	entrada["espera"] = 0.0
	entrada["saliendo"] = false
	entrada["salida_t"] = 0.0
	if actual.is_empty():
		_mostrar(entrada)
		return
	if actual["id"] == entrada["id"]:
		# Repetida: se renueva sin volver a entrar.
		actual["texto"] = entrada["texto"]
		actual["color"] = entrada["color"]
		actual["icono"] = entrada["icono"]
		var vence: float = float(entrada.get("vence", -1.0))
		if vence > 0.0:
			# Aviso con plazo renovado (otro ataque): manda el plazo nuevo, también si acorta (revisión Codex).
			actual["vence"] = vence
			actual["duracion"] = float(actual["edad"]) + clampf(vence - _reloj, 0.0, float(entrada["duracion"]))
		else:
			actual["duracion"] = maxf(float(actual["duracion"]), float(actual["edad"]) + float(entrada["duracion"]))
		actual["saliendo"] = false
		actual["salida_t"] = 0.0
		return
	if int(entrada["prioridad"]) > int(actual["prioridad"]):
		var desplazada: Dictionary = actual
		_mostrar(entrada)
		if not bool(desplazada["sostenida"]) and float(desplazada["duracion"]) - float(desplazada["edad"]) > 0.5 and not bool(desplazada["saliendo"]):
			desplazada["duracion"] = float(desplazada["duracion"]) - float(desplazada["edad"])
			desplazada["edad"] = 0.0
			# Vuelve a la cola con la espera a cero (lo que le queda de pantalla no se pierde); su plazo, si tiene, sigue.
			desplazada["espera"] = 0.0
			_encolar(desplazada)
		return
	_encolar(entrada)


func _encolar(entrada: Dictionary) -> void:
	for i: int in range(_cola.size()):
		if _cola[i]["id"] == entrada["id"]:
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


func _vencido(item: Dictionary) -> bool:
	var vence: float = float(item.get("vence", -1.0))
	return vence > 0.0 and _reloj >= vence


func _mostrar(entrada: Dictionary) -> void:
	var vence: float = float(entrada.get("vence", -1.0))
	if vence > 0.0:
		# Entra tarde: solo dura lo que le queda de plazo (y lo que dura su salida).
		entrada["duracion"] = clampf(vence - _reloj, 0.0, float(entrada["duracion"]))
	actual = entrada
	actual["edad"] = 0.0
	actual["saliendo"] = false
	actual["salida_t"] = 0.0
	entradas += 1
	var sonido: StringName = StringName(entrada.get("sonido", &""))
	if not sonido.is_empty():
		ultimo_sonido = sonido
		Sonido.efecto(sonido)


func actualizar(delta: float) -> void:
	_reloj += delta
	# Cola: caducan los avisos que esperaron demasiado y las condiciones que ya no se cumplen.
	var viva: Array[Dictionary] = []
	for item: Dictionary in _cola:
		item["espera"] = float(item["espera"]) + delta
		if bool(item["sostenida"]):
			if _sostenidas.has(item["id"]):
				viva.append(item)
		elif float(item["espera"]) < ESPERA_MAXIMA and not _vencido(item):
			viva.append(item)
	_cola = viva
	if not actual.is_empty():
		actual["edad"] = float(actual["edad"]) + delta
		if bool(actual["saliendo"]):
			actual["salida_t"] = float(actual["salida_t"]) + delta
			if float(actual["salida_t"]) >= SALIDA:
				actual = {}
		else:
			var termina: bool = false
			if bool(actual["sostenida"]):
				termina = not _sostenidas.has(actual["id"]) and float(actual["edad"]) >= MINIMO_SOSTENIDA
			else:
				termina = float(actual["edad"]) >= float(actual["duracion"])
			# Si espera alguien de más prioridad (p. ej. tras salir la condición), se cede el sitio.
			if not termina and not _cola.is_empty() and int(_cola[0]["prioridad"]) > int(actual["prioridad"]):
				termina = true
			if termina:
				actual["saliendo"] = true
				actual["salida_t"] = 0.0
	# Un aviso con plazo al que le queda menos que MINIMO_VISIBLE ya no se enseña (entraría cuando su ataque ya salió).
	while actual.is_empty() and not _cola.is_empty():
		var siguiente: Dictionary = _cola.pop_front()
		var vence: float = float(siguiente.get("vence", -1.0))
		if vence > 0.0 and vence - _reloj < MINIMO_VISIBLE:
			continue
		_mostrar(siguiente)
	_sostenidas.clear()


func activa() -> StringName:
	return StringName(actual.get("id", &"")) if not actual.is_empty() else &""


func en_cola() -> int:
	return _cola.size()


func vaciar() -> void:
	actual = {}
	_cola.clear()
	_sostenidas.clear()


# --- Dibujo -------------------------------------------------------------------------------------------------------

## Cinta hexagonal centrada en `centro`: entra con escala horizontal (rebote) y un barrido de luz, sale encogiéndose.
func dibujar(lienzo: CanvasItem, fuente: Font, centro: Vector2, esc: float, tiempo: float) -> void:
	if actual.is_empty():
		return
	var prio: int = int(actual["prioridad"])
	var col: Color = actual["color"] as Color
	var texto: String = String(actual["texto"])
	var edad: float = float(actual["edad"])
	var t_in: float = clampf(edad / ENTRADA, 0.0, 1.0)
	var t_out: float = clampf(float(actual["salida_t"]) / SALIDA, 0.0, 1.0) if bool(actual["saliendo"]) else 0.0
	var escala_x: float = _rebote(t_in)
	var escala_y: float = 1.0 - t_out * t_out
	var opacidad: float = minf(clampf(t_in * 3.0, 0.0, 1.0), 1.0 - t_out)
	if opacidad <= 0.01 or escala_y <= 0.02:
		return
	var urgente: bool = prio >= PRIO_FIJACION
	var f_tam: int = maxi(16, roundi((30.0 if urgente else 24.0) * esc))
	var ancho_txt: float = fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, f_tam).x
	var icono: StringName = StringName(actual["icono"])
	var r_ico: float = (13.0 if urgente else 11.0) * esc
	var alto: float = (54.0 if urgente else 44.0) * esc
	var ancho: float = ancho_txt + (r_ico * 2.0 + 14.0 * esc if not icono.is_empty() else 0.0) + 2.0 * alto
	var h: float = alto
	# Toda la cinta (fondo, borde, ícono y texto) se dibuja a tamaño final en coordenadas locales y se escala con la
	# animación: el texto se estira y encoge con ella.
	var pantalla: Vector2 = centro
	centro = Vector2.ZERO
	lienzo.draw_set_transform(pantalla, 0.0, Vector2(maxf(escala_x, 0.02), maxf(escala_y, 0.02)))
	var x0: float = centro.x - ancho * 0.5
	var x1: float = centro.x + ancho * 0.5
	var punta: float = minf(h * 0.5, ancho * 0.5)
	var cinta: PackedVector2Array = PackedVector2Array([
		Vector2(x0 + punta, centro.y - h * 0.5), Vector2(x1 - punta, centro.y - h * 0.5), Vector2(x1, centro.y),
		Vector2(x1 - punta, centro.y + h * 0.5), Vector2(x0 + punta, centro.y + h * 0.5), Vector2(x0, centro.y)])
	# Fondo: más intenso y latiendo en las urgentes.
	var latido: float = 0.5 + 0.5 * sin(tiempo * (16.0 if prio >= PRIO_MISIL else 9.0)) if urgente else 0.0
	var fondo: Color = Color(col.r * 0.22, col.g * 0.1 + 0.02, col.b * 0.1 + 0.04, (0.62 + 0.18 * latido) * opacidad)
	EstiloHud.abanico(lienzo, cinta, fondo)
	var cerrada: PackedVector2Array = cinta.duplicate()
	cerrada.append(cinta[0])
	lienzo.draw_polyline(cerrada, EstiloHud.alfa(col, (0.16 + 0.14 * latido) * opacidad), 8.0 * esc)
	lienzo.draw_polyline(cerrada, EstiloHud.alfa(col.lightened(0.2), 0.95 * opacidad), maxf(1.5, 2.0 * esc), true)
	# Barrido de entrada (y repetido cada 1,2 s en las urgentes).
	var fase_barrido: float = edad / 0.45 if edad < 0.45 else (fposmod(edad, 1.2) / 0.45 if urgente else 2.0)
	if fase_barrido <= 1.0 and escala_y > 0.5 and opacidad > 0.3:
		var bx: float = lerpf(x0, x1, fase_barrido)
		var bw: float = 26.0 * esc
		var banda: PackedVector2Array = PackedVector2Array([
			Vector2(clampf(bx, x0 + punta, x1 - punta), centro.y - h * 0.5), Vector2(clampf(bx + bw, x0 + punta, x1 - punta), centro.y - h * 0.5),
			Vector2(clampf(bx + bw - h * 0.4, x0 + punta * 0.5, x1), centro.y + h * 0.5), Vector2(clampf(bx - h * 0.4, x0 + punta * 0.5, x1), centro.y + h * 0.5)])
		EstiloHud.abanico(lienzo, banda, Color(1.0, 1.0, 1.0, 0.22 * opacidad * (1.0 - fase_barrido * 0.5)))
	var contenido_x: float = centro.x - (ancho_txt + (r_ico * 2.0 + 14.0 * esc if not icono.is_empty() else 0.0)) * 0.5
	if not icono.is_empty():
		EstiloHud.icono(lienzo, icono, Vector2(contenido_x + r_ico, centro.y), r_ico, EstiloHud.alfa(col.lightened(0.15), opacidad))
		contenido_x += r_ico * 2.0 + 14.0 * esc
	var base_y: float = centro.y + float(f_tam) * 0.36
	EstiloHud.texto(lienzo, fuente, texto, Vector2(contenido_x, base_y), f_tam, EstiloHud.alfa(Color(1.0, 0.98, 0.96), opacidad))
	# Barra de progreso (fijación enemiga) bajo la cinta.
	var prog: float = float(actual.get("progreso", -1.0))
	if prog >= 0.0:
		var w_b: float = (ancho - 2.0 * punta) * 0.8
		var y_b: float = centro.y + h * 0.5 + 6.0 * esc
		var r_b: Rect2 = Rect2(Vector2(centro.x - w_b * 0.5, y_b), Vector2(w_b, 5.0 * esc))
		lienzo.draw_rect(r_b, Color(0.0, 0.0, 0.0, 0.55 * opacidad))
		lienzo.draw_rect(Rect2(r_b.position, Vector2(w_b * clampf(prog, 0.0, 1.0), r_b.size.y)), EstiloHud.alfa(col, opacidad))
	lienzo.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Chevrones laterales que se cierran hacia la cinta (misil y fijación).
	if urgente and t_in >= 1.0 and t_out <= 0.0:
		for lado: float in [-1.0, 1.0]:
			for k: int in range(3):
				var avance: float = fposmod(tiempo * 2.6 + float(k) / 3.0, 1.0)
				var cx: float = pantalla.x + lado * (ancho * 0.5 + (46.0 - avance * 30.0) * esc)
				var a_ch: float = (1.0 - absf(avance - 0.5) * 2.0) * opacidad
				var s: float = 9.0 * esc
				lienzo.draw_polyline(PackedVector2Array([Vector2(cx + lado * s * 0.6, pantalla.y - s), Vector2(cx - lado * s * 0.6, pantalla.y),
					Vector2(cx + lado * s * 0.6, pantalla.y + s)]), EstiloHud.alfa(col, a_ch), maxf(2.0, 3.0 * esc))


static func _rebote(t: float) -> float:
	# Ease-out-back: se pasa un poco y vuelve (entrada con "golpe").
	var c1: float = 1.4
	var c3: float = c1 + 1.0
	var u: float = t - 1.0
	return 1.0 + c3 * u * u * u + c1 * u * u
