class_name Limites
extends RefCounted
## Límite suave de una zona libre (esfera o caja orientada): aviso en el HUD, giro asistido de regreso y nunca muerte.
## Más allá del límite duro la nave se reubica en el último punto seguro (se registra como evento: debe ser 0).

var centro: Vector3 = Vector3.ZERO
var radio: float = 300.0
var aviso: float = 0.85
var duro: float = 1.35
## Medias medidas de la caja (Vector3.ZERO = esfera de `radio`) y su orientación.
var caja: Vector3 = Vector3.ZERO
var orientacion: Basis = Basis.IDENTITY
## v1.4 · CORREDOR: si no es null, el límite es un tubo alrededor de esta curva (los tramos &"rail" volados en libre).
## `centro`/`radio` quedan como referencia (inicio y radio útil); la distancia se mide al punto más cercano del eje.
var curva: Curve3D = null
## Otras ramas de una bifurcación todavía sin decidir: el tubo también las cubre (TramoRail._tubo).
var curvas_extra: Array[Curve3D] = []
var _cache_frame: int = -1
var _cache_pos: Vector3 = Vector3.ZERO
var _cache_punto: Vector3 = Vector3.ZERO


func _init(centro_zona: Vector3 = Vector3.ZERO, radio_zona: float = 300.0, fraccion_aviso: float = 0.85, fraccion_duro: float = 1.35) -> void:
	centro = centro_zona
	radio = radio_zona
	aviso = fraccion_aviso
	duro = fraccion_duro


## Caja de `medidas` (ancho, alto, largo) centrada y orientada.
static func de_caja(centro_zona: Vector3, base: Basis, medidas: Vector3, fraccion_aviso: float, fraccion_duro: float) -> Limites:
	var limites: Limites = Limites.new(centro_zona, maxf(maxf(medidas.x, medidas.y), medidas.z) * 0.5, fraccion_aviso, fraccion_duro)
	limites.caja = medidas * 0.5
	limites.orientacion = base.orthonormalized()
	return limites


## v1.4 · CORREDOR: tubo de `radio_util` m alrededor de `eje` (la curva del tramo). `fraccion_aviso` 1.0 = el aviso
## empieza justo en el radio útil; `fraccion_duro` > 1 deja el empuje progresivo antes de cualquier reubicación.
static func de_corredor(eje: Curve3D, radio_util: float, fraccion_aviso: float, fraccion_duro: float) -> Limites:
	var limites: Limites = Limites.new(Vector3.ZERO, radio_util, fraccion_aviso, fraccion_duro)
	limites.curva = eje
	limites.centro = eje.sample_baked(0.0, true) if eje.get_baked_length() > 0.0 else Vector3.ZERO
	return limites


## Punto del eje más cercano a `posicion` (el centro, en esfera y caja). Se cachea por frame de física: TramoRail, Nave,
## HUD y bot preguntan varias veces por tick y solo se busca una vez.
func punto_eje(posicion: Vector3) -> Vector3:
	if curva == null:
		return centro
	var frame: int = Engine.get_physics_frames()
	if frame != _cache_frame or posicion.distance_squared_to(_cache_pos) > 4.0:
		_cache_frame = frame
		_cache_pos = posicion
		_cache_punto = _cercano(curva, posicion)
		for extra: Curve3D in curvas_extra:
			var otro: Vector3 = _cercano(extra, posicion)
			if otro.distance_squared_to(posicion) < _cache_punto.distance_squared_to(posicion):
				_cache_punto = otro
	return _cache_punto


static func _cercano(eje: Curve3D, posicion: Vector3) -> Vector3:
	return eje.sample_baked(clampf(eje.get_closest_offset(posicion), 0.0, eje.get_baked_length()), true)


## Punto hacia el que volver (el más cercano útil del corredor, o el centro de la zona).
func punto_regreso(posicion: Vector3) -> Vector3:
	return punto_eje(posicion)


## 0 en el centro, 1 en el borde (en la caja, el eje más cercano a su borde manda; en el corredor, la distancia al eje).
func fraccion(posicion: Vector3) -> float:
	if curva != null:
		return posicion.distance_to(punto_eje(posicion)) / maxf(radio, 1.0)
	if caja == Vector3.ZERO:
		return posicion.distance_to(centro) / maxf(radio, 1.0)
	var local: Vector3 = orientacion.inverse() * (posicion - centro)
	return maxf(maxf(absf(local.x) / maxf(caja.x, 1.0), absf(local.y) / maxf(caja.y, 1.0)), absf(local.z) / maxf(caja.z, 1.0))


func en_aviso(posicion: Vector3) -> bool:
	return fraccion(posicion) >= aviso


func fuera_duro(posicion: Vector3) -> bool:
	return fraccion(posicion) >= duro


## Peso 0..1 del giro asistido: 0 dentro del borde, 1 al llegar a medio camino del límite duro.
func peso_asistencia(posicion: Vector3) -> float:
	var f: float = fraccion(posicion)
	if f <= 1.0:
		return 0.0
	return clampf((f - 1.0) / ((duro - 1.0) * 0.5), 0.0, 1.0)


## Ejes (guiñada, cabeceo) que llevan el morro hacia el centro, para mezclar con la entrada del piloto.
func ejes_regreso(posicion: Vector3, base: Basis) -> Vector2:
	var hacia: Vector3 = base.inverse() * (punto_regreso(posicion) - posicion).normalized()
	var guinada: float = atan2(hacia.x, -hacia.z)
	var cabeceo: float = atan2(hacia.y, Vector2(hacia.x, hacia.z).length())
	return Vector2(clampf(guinada * 2.0, -1.0, 1.0), clampf(cabeceo * 2.0, -1.0, 1.0))


## v1.4 · Empuje de la tormenta del borde del corredor (m/s hacia el eje). 0 dentro del radio útil; crece con el exceso
## y se topa en EMPUJE_MAX. Se suma a la velocidad de la nave (Nave lo pasa a `empuje_externo`).
func empuje_corredor(posicion: Vector3) -> Vector3:
	if curva == null:
		return Vector3.ZERO
	var f: float = fraccion(posicion)
	if f <= 1.0:
		return Vector3.ZERO
	var hacia: Vector3 = punto_eje(posicion) - posicion
	if hacia.length_squared() < 0.01:
		return Vector3.ZERO
	var exceso: float = f - 1.0
	var fuerza: float = minf(DatosCorredor.EMPUJE_POR_FRACCION * exceso + DatosCorredor.EMPUJE_BASE * exceso * exceso,
		DatosCorredor.EMPUJE_MAX)
	return hacia.normalized() * fuerza
