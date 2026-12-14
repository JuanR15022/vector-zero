class_name Fijacion
extends RefCounted
## Fijación de misiles: mientras se mantiene el botón, cada `intervalo` s fija el enemigo más centrado dentro del cono
## (hasta `blancos_max`). Al soltar devuelve los blancos para lanzar un misil a cada uno (vacío = misil sin guía).

var datos: Dictionary = DatosArmas.FIJACION
var blancos: Array[Enemigo] = []
## Blancos que se pueden fijar ahora (los de la nave, limitados por los misiles cargados).
var maximo: int = 4
## true el tick en que se soltó el botón (aunque no haya blancos).
var soltado: bool = false
## Multiplica el intervalo entre fijaciones (rasgo de la Cernícalo: 0,75 = 25 % más rápida).
var intervalo_factor: float = 1.0
## Fijación sostenida en el cono frontal / cola (fase 10).
var blanco_cola: Enemigo = null
var progreso_cola: float = 0.0
var listo_cola: bool = false
var _reloj: float = 0.0
var _mantenido: bool = false
## v1.2 · Interferencia de un Bloqueador (s que le quedan): mientras dure no se fija nada, se sueltan los blancos y el
## radar del HUD solo muestra estática. El Bloqueador la renueva cada tick; al caer se va sola en un instante.
var interferencia: float = 0.0


func interferir(segundos: float) -> void:
	interferencia = maxf(interferencia, segundos)


func interferida() -> bool:
	return interferencia > 0.0


func actualizar(delta: float, mantener: bool, desde: Vector3, frente: Vector3, candidatos: Array[Enemigo]) -> Array[Enemigo]:
	soltado = false
	interferencia = maxf(0.0, interferencia - delta)
	if interferida():
		blancos.clear()
		blanco_cola = null
		progreso_cola = 0.0
		listo_cola = false
		if mantener:
			_mantenido = true
		elif _mantenido:
			_mantenido = false
			soltado = true
			_reloj = 0.0
		return []
	for i: int in range(blancos.size() - 1, -1, -1):
		if not is_instance_valid(blancos[i]) or not blancos[i].vivo():
			blancos.remove_at(i)
	_actualizar_cola(delta, desde, frente, candidatos)
	if mantener:
		_mantenido = true
		if listo_cola and blancos.is_empty() and maximo > 0 and is_instance_valid(blanco_cola) and blanco_cola.atacable():
			blancos.append(blanco_cola)
			_reloj = float(datos["intervalo"]) * intervalo_factor
			Sonido.efecto(&"fijar", desde)
		_reloj -= delta
		if _reloj <= 0.0 and blancos.size() < maximo:
			var nuevo: Enemigo = _mejor(desde, frente, candidatos)
			if nuevo != null:
				blancos.append(nuevo)
				_reloj = float(datos["intervalo"]) * intervalo_factor
				Sonido.efecto(&"fijar", desde)
		return []
	if not _mantenido:
		return []
	_mantenido = false
	soltado = true
	_reloj = 0.0
	var lanzados: Array[Enemigo] = blancos.duplicate()
	blancos.clear()
	return lanzados


func fijado(enemigo: Enemigo) -> bool:
	return blancos.has(enemigo)


func _actualizar_cola(delta: float, desde: Vector3, frente: Vector3, candidatos: Array[Enemigo]) -> void:
	var cono_c: float = float(datos.get("cono_cola", 0.26))
	var alc_c: float = float(datos.get("alcance_cola", 340.0))
	if not is_instance_valid(blanco_cola) or not blanco_cola.atacable():
		blanco_cola = null
		progreso_cola = 0.0
		listo_cola = false
	else:
		var hacia: Vector3 = blanco_cola.global_position - desde
		if hacia.length() > alc_c or frente.angle_to(hacia) > cono_c:
			blanco_cola = null
			progreso_cola = 0.0
			listo_cola = false
	if blanco_cola == null:
		blanco_cola = _mejor_cola(desde, frente, candidatos, cono_c, alc_c)
		progreso_cola = 0.0
		listo_cola = false
		return
	var ritmo: float = 1.0 / maxf(float(datos.get("tiempo_cola", 1.15)) * intervalo_factor, 0.1)
	if blanco_cola is EnemigoCaza and (blanco_cola as EnemigoCaza).direccion.dot(frente) > 0.25:
		ritmo *= float(datos.get("bonus_cola", 1.35))
	progreso_cola = minf(1.0, progreso_cola + ritmo * delta)
	if progreso_cola >= 1.0 and not listo_cola:
		listo_cola = true
		Sonido.efecto(&"fijacion_jugador_tono", desde)


func _mejor_cola(desde: Vector3, frente: Vector3, candidatos: Array[Enemigo], cono_c: float, alc_c: float) -> Enemigo:
	var mejor: Enemigo = null
	var mejor_angulo: float = cono_c
	for enemigo: Enemigo in candidatos:
		if not is_instance_valid(enemigo) or not enemigo.atacable():
			continue
		if not (enemigo is EnemigoCaza or enemigo is EnemigoFragata or enemigo is ParteJefe):
			continue
		var hacia: Vector3 = enemigo.global_position - desde
		if hacia.length() > alc_c:
			continue
		var angulo: float = frente.angle_to(hacia)
		if angulo < mejor_angulo:
			mejor_angulo = angulo
			mejor = enemigo
	return mejor


func _mejor(desde: Vector3, frente: Vector3, candidatos: Array[Enemigo]) -> Enemigo:
	var mejor: Enemigo = null
	var mejor_angulo: float = float(datos["cono"])
	for enemigo: Enemigo in candidatos:
		if not is_instance_valid(enemigo) or not enemigo.atacable() or blancos.has(enemigo):
			continue
		var hacia: Vector3 = enemigo.global_position - desde
		if hacia.length() > float(datos["alcance"]):
			continue
		var angulo: float = frente.angle_to(hacia)
		if angulo < mejor_angulo:
			mejor_angulo = angulo
			mejor = enemigo
	return mejor
