class_name Oleadas
extends RefCounted
## Programador de oleadas de un tramo. Cada oleada se dispara por una condición y, tras su `retraso`, se entrega para
## que el tramo la haga aparecer:
##   "d" (o "cuando": &"distancia")  → al recorrer d m del raíl.
##   &"inicio"                        → al empezar el tramo.
##   &"tiempo" + "t"                  → a los t s del tramo.
##   &"despejada"                     → cuando la oleada anterior ya salió y no quedan enemigos suyos vivos.
##   &"evento" + "evento"             → al recibir `evento(id)` (blanco destruido, objetivo...).
## Las oleadas que entrega `avanzar` son copias con "_indice". Si el tramo anota sus enemigos (`actual` + `anotar`),
## `marcar_superadas()` (al caer el jugador) recuerda las que ya se derrotaron por completo y `reintentar()` (al
## reaparecer en una zona abierta) las deja lanzadas: no se repiten. Las demás vuelven a empezar, pero sin los enemigos
## que ya se derribaron y con el daño que llevaban (B-029): vuelve solo lo que seguía vivo, así cada intento conserva
## lo ganado.

var lista: Array = []
var _estado: PackedInt32Array = PackedInt32Array()
var _espera: PackedFloat32Array = PackedFloat32Array()
var _eventos: Array[StringName] = []
## Oleada que el tramo está haciendo aparecer (para `anotar`); -1 = ninguna.
var actual: int = -1
var _anotados: Array = []
## Tipo de cada anotado (en el mismo orden): al caer se liberan y ya no se puede leer.
var _tipos_anotados: Array = []
var _superadas: PackedByteArray = PackedByteArray()
## Por oleada, {tipo: cantidad} de enemigos ya derribados en intentos anteriores (se restan al volver a salir).
var _caidos: Array = []
## Lo contado en `marcar_superadas()` de la última caída; `reintentar()` lo pasa a `_caidos` (así contar dos veces
## antes de reaparecer no lo duplica).
var _caidos_pendientes: Array = []
## Por oleada, {tipo: [fracción de vida]} de los que seguían vivos al caer el jugador: vuelven así de dañados (como
## las partes rotas del jefe, B-024), no enteros. Lo entrega `avanzar` en la copia como "_salud".
var _heridos: Array = []
var _heridos_pendientes: Array = []

const PENDIENTE: int = 0
const ESPERANDO: int = 1
const LANZADA: int = 2


func configurar(oleadas: Array) -> void:
	lista = oleadas
	reiniciar()


func reiniciar() -> void:
	_estado.resize(lista.size())
	_estado.fill(PENDIENTE)
	_espera.resize(lista.size())
	_espera.fill(0.0)
	_eventos.clear()
	_anotados.clear()
	_anotados.resize(lista.size())
	_caidos.clear()
	_caidos.resize(lista.size())
	_caidos_pendientes.clear()
	_caidos_pendientes.resize(lista.size())
	_tipos_anotados.clear()
	_tipos_anotados.resize(lista.size())
	_heridos.clear()
	_heridos.resize(lista.size())
	_heridos_pendientes.clear()
	_heridos_pendientes.resize(lista.size())
	for i: int in range(lista.size()):
		_anotados[i] = []
		_tipos_anotados[i] = []
		_heridos[i] = {}
		_heridos_pendientes[i] = {}
		_caidos[i] = {}
		_caidos_pendientes[i] = {}
	_superadas.resize(lista.size())
	_superadas.fill(0)
	actual = -1


## Enemigo que salió de la oleada `actual`.
func anotar(enemigo: Enemigo) -> void:
	if actual >= 0 and actual < _anotados.size():
		(_anotados[actual] as Array).append(enemigo)
		(_tipos_anotados[actual] as Array).append(enemigo.tipo)


## Al caer el jugador: las oleadas lanzadas cuyos enemigos ya no viven quedan superadas; de las demás se cuentan los
## enemigos ya derribados (por tipo) para que no vuelvan a salir.
func marcar_superadas() -> void:
	for i: int in range(lista.size()):
		_caidos_pendientes[i] = {}
		_heridos_pendientes[i] = {}
		if _estado[i] != LANZADA or (_anotados[i] as Array).is_empty():
			continue
		var queda: bool = false
		var caidos: Dictionary = {}
		var heridos: Dictionary = {}
		var anotados: Array = _anotados[i]
		for k: int in range(anotados.size()):
			if is_instance_valid(anotados[k]) and (anotados[k] as Enemigo).vivo():
				queda = true
				var vivo: Enemigo = anotados[k]
				if not heridos.has(vivo.tipo):
					heridos[vivo.tipo] = []
				(heridos[vivo.tipo] as Array).append(clampf(vivo.salud.vida / maxf(vivo.salud.vida_max, 0.001), 0.0, 1.0))
			else:
				# Los caídos ya están liberados: su tipo se guardó al anotarlos.
				var tipo: StringName = (_tipos_anotados[i] as Array)[k]
				caidos[tipo] = int(caidos.get(tipo, 0)) + 1
		if not queda:
			_superadas[i] = 1
		else:
			_caidos_pendientes[i] = caidos
			_heridos_pendientes[i] = heridos


## Reintento desde el checkpoint de una zona abierta (también con fin por oleadas): las superadas siguen lanzadas y
## las de evento ya lanzadas que no soltaron enemigos tampoco vuelven (su evento no se repite: el blanco sigue
## destruido). Las que quedaron a medias (B-025) y el resto vuelven a esperar su condición; los eventos ya ocurridos se
## conservan, así que una de evento a medias sale otra vez, solo con los enemigos que seguían vivos (B-029).
func reintentar() -> void:
	for i: int in range(lista.size()):
		var por_evento: bool = not (lista[i] as Dictionary).has("d") 			and StringName((lista[i] as Dictionary).get("cuando", &"inicio")) == &"evento"
		var sin_anotar: bool = (_anotados[i] as Array).is_empty()
		var queda: bool = _superadas[i] == 1 or (por_evento and _estado[i] == LANZADA and sin_anotar)
		_estado[i] = LANZADA if queda else PENDIENTE
		_espera[i] = 0.0
		if not queda:
			var caidos: Dictionary = _caidos[i]
			var pendientes: Dictionary = _caidos_pendientes[i]
			for tipo: Variant in pendientes:
				caidos[tipo] = int(caidos.get(tipo, 0)) + int(pendientes[tipo])
			# Los supervivientes de esta caída. Si en este intento no llegó a salir (nada anotado), conserva el daño que
			# traía de antes; si no, volvía entera (B-038).
			if not sin_anotar:
				_heridos[i] = _heridos_pendientes[i]
			_anotados[i] = []
			_tipos_anotados[i] = []
		_caidos_pendientes[i] = {}
		_heridos_pendientes[i] = {}
	actual = -1


## Copia de la oleada sin los enemigos ya derribados en intentos anteriores (grupos vacíos fuera).
func _sin_caidos(oleada: Dictionary, caidos: Dictionary) -> Dictionary:
	var copia: Dictionary = oleada.duplicate()
	if caidos.is_empty() or not oleada.has("grupos"):
		return copia
	var restan: Dictionary = caidos.duplicate()
	var grupos: Array = []
	for grupo: Dictionary in oleada["grupos"]:
		var tipo: StringName = grupo.get("tipo", &"")
		var quitar: int = mini(int(restan.get(tipo, 0)), int(grupo.get("cantidad", 0)))
		if quitar > 0:
			restan[tipo] = int(restan[tipo]) - quitar
		if int(grupo.get("cantidad", 0)) - quitar <= 0:
			continue
		var nuevo: Dictionary = grupo.duplicate()
		nuevo["cantidad"] = int(grupo.get("cantidad", 0)) - quitar
		grupos.append(nuevo)
	copia["grupos"] = grupos
	return copia


func superadas() -> int:
	return _superadas.count(1)


func evento(id: StringName) -> void:
	if not id in _eventos:
		_eventos.append(id)


func lanzadas() -> int:
	return _estado.count(LANZADA)


func todas_lanzadas() -> bool:
	return lanzadas() == lista.size()


## Avanza y devuelve las oleadas que toca hacer aparecer ahora. `vivos` = enemigos de oleada todavía vivos.
func avanzar(delta: float, distancia: float, tiempo: float, vivos: int) -> Array[Dictionary]:
	var salen: Array[Dictionary] = []
	var recien: int = -1
	actual = -1
	for i: int in range(lista.size()):
		var oleada: Dictionary = lista[i]
		# "despejada" no cuenta una oleada anterior que acaba de salir en este mismo paso (aún no hay enemigos suyos).
		var anterior_recien: bool = i > 0 and recien == i - 1 and not oleada.has("d") \
			and StringName(oleada.get("cuando", &"inicio")) == &"despejada"
		if _estado[i] == PENDIENTE and not anterior_recien and _disparada(i, oleada, distancia, tiempo, vivos):
			_estado[i] = ESPERANDO
			_espera[i] = float(oleada.get("retraso", 0.0))
		if _estado[i] == ESPERANDO:
			_espera[i] -= delta
			if _espera[i] <= 0.0:
				_estado[i] = LANZADA
				var copia: Dictionary = _sin_caidos(oleada, _caidos[i])
				copia["_indice"] = i
				if not (_heridos[i] as Dictionary).is_empty():
					copia["_salud"] = (_heridos[i] as Dictionary).duplicate(true)
				salen.append(copia)
				recien = i
	return salen


func _disparada(i: int, oleada: Dictionary, distancia: float, tiempo: float, vivos: int) -> bool:
	if oleada.has("d"):
		return distancia >= float(oleada["d"])
	match StringName(oleada.get("cuando", &"inicio")):
		&"inicio":
			return true
		&"tiempo":
			return tiempo >= float(oleada.get("t", 0.0))
		&"despejada":
			return i > 0 and _estado[i - 1] == LANZADA and vivos == 0
		&"evento":
			return StringName(oleada.get("evento", &"")) in _eventos
	return false
