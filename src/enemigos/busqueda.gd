class_name Busqueda
extends RefCounted
## v1.4 · SIGILO: guion de un enemigo que perdió el rastro de la nave (ver DatosSigilo). Mientras dura sustituye a su IA
## (igual que Sobrepaso): los tipos buscadores van al último punto donde la vieron y luego recorren anillos cada vez más
## anchos alrededor (puntos alternando altura), esquivando rocas con su sonda; el resto se queda en su sitio, vigilando hacia
## ese punto. Termina cuando el detector (Sigilo) le devuelve el rastro.

## Último punto donde vio a la nave y punto al que va ahora.
var centro: Vector3 = Vector3.ZERO
var punto: Vector3 = Vector3.ZERO
## true = se mueve buscando; false = vigila quieto.
var busca: bool = true
## Índice del punto del patrón (-1 = aún va al centro) y segundos buscando.
var indice: int = -1
var tiempo: float = 0.0
var _t_punto: float = 0.0
var _fase: float = 0.0
var _sonda: float = 0.0
var _desvio: Vector3 = Vector3.ZERO
## Lado por el que bordea el obstáculo actual (se mantiene mientras lo tenga delante: no duda entre un lado y otro).
var _borde: Vector3 = Vector3.ZERO
var _sin_obstaculo: float = 0.0


func _init(e: Enemigo, ultima: Vector3, se_mueve: bool) -> void:
	centro = ultima
	punto = ultima
	busca = se_mueve
	_fase = fposmod(float(e.get_instance_id() % 6283) * 0.001, TAU)


## Punto `i` del patrón: anillos de BUSCAR_PUNTOS puntos que crecen BUSCAR_CRECE m por vuelta, alternando altura.
func punto_patron(i: int) -> Vector3:
	var vuelta: int = i / DatosSigilo.BUSCAR_PUNTOS
	var radio: float = minf(DatosSigilo.BUSCAR_RADIO + DatosSigilo.BUSCAR_CRECE * float(vuelta), DatosSigilo.BUSCAR_RADIO_MAX)
	var angulo: float = _fase + TAU * float(i % DatosSigilo.BUSCAR_PUNTOS) / float(DatosSigilo.BUSCAR_PUNTOS) + float(vuelta) * 0.7
	var alto: float = DatosSigilo.BUSCAR_ALTO * (1.0 if i % 2 == 0 else -1.0)
	return centro + Vector3(cos(angulo) * radio, alto, sin(angulo) * radio)


func paso(e: Enemigo, delta: float) -> void:
	tiempo += delta
	var hacia: Vector3 = punto - e.global_position
	if not busca:
		# Vigila: gira despacio hacia donde la vio por última vez.
		if hacia.length_squared() > 1.0:
			e.direccion = Util3D.girar_hacia(e.direccion, hacia, float(e.datos.get("giro", 1.0)) * 0.5 * delta)
			e.global_basis = Util3D.mirando(e.direccion)
		return
	_t_punto += delta
	if hacia.length() <= DatosSigilo.BUSCAR_LLEGADA or _t_punto >= DatosSigilo.BUSCAR_PUNTO_T:
		indice += 1
		_t_punto = 0.0
		punto = punto_patron(indice)
		hacia = punto - e.global_position
	_sonda -= delta
	if _sonda <= 0.0:
		_sonda = 1.0 / DatosEnemigos.IA_HZ
		# Dos sondas: por donde va y hacia su punto (si la roca tapa la línea a su punto, la bordea aunque vuele en paralelo).
		_desvio = e.sondear(e.direccion, DatosSigilo.BUSCAR_SONDA)
		if _desvio == Vector3.ZERO:
			_desvio = e.sondear(hacia, minf(DatosSigilo.BUSCAR_SONDA, hacia.length()))
	var deseada: Vector3 = hacia.normalized()
	if _desvio != Vector3.ZERO:
		# Roca por delante: la bordea deslizándose por su superficie, siempre por el mismo lado, y se separa un poco.
		_sin_obstaculo = 0.0
		var borde: Vector3 = _borde.slide(_desvio) if _borde != Vector3.ZERO else deseada.slide(_desvio)
		if borde.length_squared() < 0.04:
			borde = _desvio.cross(Vector3.UP if absf(_desvio.y) < 0.9 else Vector3.RIGHT) * (1.0 if _fase < PI else -1.0)
		_borde = borde.normalized()
		deseada = (_borde + _desvio * 0.5).normalized()
	elif _borde != Vector3.ZERO:
		_sin_obstaculo += delta
		if _sin_obstaculo >= 1.0:
			_borde = Vector3.ZERO
	e.direccion = Util3D.girar_hacia(e.direccion, deseada, float(e.datos.get("giro", 1.5)) * delta)
	e.global_position += e.direccion * float(e.datos.get("velocidad", 40.0)) * DatosSigilo.BUSCAR_VELOCIDAD * delta
	e.global_basis = Util3D.mirando(e.direccion)
