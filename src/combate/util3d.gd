class_name Util3D
extends RefCounted
## Ayudas 3D seguras (sin errores por vectores colineales o nulos).


## Basis cuyo -Z apunta a `direccion` (si es nula, identidad).
static func mirando(direccion: Vector3, arriba: Vector3 = Vector3.UP) -> Basis:
	if direccion.length_squared() < 0.000001:
		return Basis.IDENTITY
	var dir: Vector3 = direccion.normalized()
	var sube: Vector3 = arriba.normalized() if arriba.length_squared() > 0.000001 else Vector3.UP
	if absf(dir.dot(sube)) > 0.98:
		sube = Vector3.RIGHT if absf(dir.dot(Vector3.RIGHT)) < 0.9 else Vector3.BACK
	return Basis.looking_at(dir, sube)


## Gira el vector unitario `actual` hacia `objetivo` como mucho `angulo_max` rad.
static func girar_hacia(actual: Vector3, objetivo: Vector3, angulo_max: float) -> Vector3:
	if objetivo.length_squared() < 0.000001:
		return actual
	var a: Vector3 = actual.normalized()
	var b: Vector3 = objetivo.normalized()
	var angulo: float = a.angle_to(b)
	if angulo <= angulo_max or angulo < 0.0001:
		return b
	var eje: Vector3 = a.cross(b)
	if eje.length_squared() < 0.000001:
		eje = Vector3.UP if absf(a.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	return a.rotated(eje.normalized(), angulo_max)


## Punto de intercepción simple (primer orden) para un proyectil de velocidad `rapidez`.
static func intercepcion(origen: Vector3, blanco: Vector3, vel_blanco: Vector3, rapidez: float) -> Vector3:
	var tiempo: float = origen.distance_to(blanco) / maxf(rapidez, 1.0)
	var punto: Vector3 = blanco + vel_blanco * tiempo
	tiempo = origen.distance_to(punto) / maxf(rapidez, 1.0)
	return blanco + vel_blanco * tiempo
