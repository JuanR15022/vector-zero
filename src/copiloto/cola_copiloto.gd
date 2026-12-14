class_name ColaCopiloto
extends RefCounted
## Cola de avisos del copiloto: lógica PURA (sin nodos ni audio), testeable. Decide qué se dice y qué se descarta:
## - cada categoría tiene prioridad, espera (no se repite hasta que pase) y caducidad (un aviso viejo no sale);
## - lo trivial se descarta si ya hay algo sonando o en cola; la cola es corta (DatosCopiloto.COLA_MAX) y pierde lo de menos
##   prioridad;
## - lo crítico corta el aviso en curso si vale menos; lo urgente corta cualquiera;
## - el bloqueo de la radio: 0 libre · 1 solo lo crítico · 2 nada (línea de historia): lo que espera puede caducar.
## El reloj lo pone quien la usa (segundos): así las pruebas la manejan a mano.

const LIBRE: int = 0
const SOLO_CRITICO: int = 1
const BLOQUEADO: int = 2

var nivel: int = DatosCopiloto.NIVEL_DEFECTO
## Contadores para pruebas y para medir la saturación con el bot.
var dichas: int = 0
var descartadas: int = 0
var por_categoria: Dictionary = {}

var _cola: Array[Dictionary] = []
var _actual: Dictionary = {}
var _restante: float = 0.0
var _libre_desde: Dictionary = {}


## Pide decir una línea. Devuelve true si quedó en cola (o va a sonar); false si se descartó.
func pedir(categoria: StringName, clave: String, ahora: float) -> bool:
	if clave.is_empty() or nivel <= DatosCopiloto.NIVEL_APAGADO:
		return false
	var ficha: Dictionary = DatosCopiloto.categoria(categoria)
	if nivel == DatosCopiloto.NIVEL_ESENCIAL and not bool(ficha["esencial"]):
		return false
	if ahora < float(_libre_desde.get(categoria, -INF)):
		descartadas += 1
		return false
	if String(_actual.get("clave", "")) == clave:
		return false
	for item: Dictionary in _cola:
		if String(item["clave"]) == clave:
			return false
	var prio: int = int(ficha["prio"])
	if prio <= DatosCopiloto.PRIO_TRIVIAL and (hablando() or not _cola.is_empty()):
		descartadas += 1
		return false
	var entrada: Dictionary = {"categoria": categoria, "clave": clave, "prio": prio, "pedido": ahora,
		"caduca": float(ficha["caduca"]), "espera": float(ficha["espera"])}
	# De lo crítico solo queda pendiente lo último de cada categoría (el escalón de distancia nuevo reemplaza al viejo).
	if prio >= DatosCopiloto.PRIO_CRITICA:
		for i: int in range(_cola.size()):
			if StringName(_cola[i]["categoria"]) == categoria:
				_cola[i] = entrada
				return true
	var puesto: int = _cola.size()
	for i: int in range(_cola.size()):
		if int(_cola[i]["prio"]) < prio:
			puesto = i
			break
	_cola.insert(puesto, entrada)
	while _cola.size() > DatosCopiloto.COLA_MAX:
		_cola.pop_back()
		descartadas += 1
	return entrada in _cola


## Avanza el reloj. Devuelve la línea que empieza a sonar AHORA ({"categoria", "clave", "prio", "interrumpe"}) o {}.
## Quien la reproduce llama después a fijar_duracion() con lo que dura su audio.
func avanzar(delta: float, ahora: float, bloqueo: int = LIBRE) -> Dictionary:
	if _restante > 0.0:
		_restante = maxf(0.0, _restante - delta)
		if _restante <= 0.0:
			_actual = {}
	var vivas: Array[Dictionary] = []
	for item: Dictionary in _cola:
		if ahora - float(item["pedido"]) <= float(item["caduca"]):
			vivas.append(item)
		else:
			descartadas += 1
	_cola = vivas
	if _cola.is_empty() or bloqueo >= BLOQUEADO:
		return {}
	var siguiente: Dictionary = _cola[0]
	var prio: int = int(siguiente["prio"])
	if bloqueo == SOLO_CRITICO and prio < DatosCopiloto.PRIO_CRITICA:
		return {}
	var interrumpe: bool = false
	if hablando():
		var prio_actual: int = int(_actual.get("prio", 0))
		if prio >= DatosCopiloto.PRIO_URGENTE or (prio >= DatosCopiloto.PRIO_CRITICA and prio_actual < prio):
			interrumpe = true
		else:
			return {}
	_cola.pop_front()
	_actual = siguiente
	_restante = DatosCopiloto.duracion_estimada(siguiente["clave"] as String)
	var categoria: StringName = StringName(siguiente["categoria"])
	_libre_desde[categoria] = ahora + float(siguiente["espera"])
	dichas += 1
	por_categoria[categoria] = int(por_categoria.get(categoria, 0)) + 1
	return {"categoria": categoria, "clave": String(siguiente["clave"]), "prio": prio, "interrumpe": interrumpe}


## Duración real de la línea que acaba de empezar (audio + respiro).
func fijar_duracion(segundos: float) -> void:
	if not _actual.is_empty():
		_restante = maxf(segundos, 0.1) + DatosCopiloto.RESPIRO


func hablando() -> bool:
	return _restante > 0.0 and not _actual.is_empty()


func actual() -> Dictionary:
	return _actual.duplicate()


func pendientes() -> int:
	return _cola.size()


## ¿Podría pedirse ya esa categoría? (su espera terminó).
func categoria_libre(categoria: StringName, ahora: float) -> bool:
	return ahora >= float(_libre_desde.get(categoria, -INF))


## Corta lo que suena y vacía la cola (fin de misión, muerte, línea de historia). Las esperas se conservan salvo `todo`.
func vaciar(todo: bool = false) -> void:
	_cola.clear()
	_actual = {}
	_restante = 0.0
	if todo:
		_libre_desde.clear()