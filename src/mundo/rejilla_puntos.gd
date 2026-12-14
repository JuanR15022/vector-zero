class_name RejillaPuntos
extends RefCounted
## Puntos (muestras del raíl, de las rutas del bot...) en una rejilla espacial, para preguntar rápido si una pieza de
## mundo queda a menos de cierta distancia de alguno.

const CELDA: float = 20.0

var _celdas: Dictionary = {}
var cantidad: int = 0


func agregar(punto: Vector3) -> void:
	var clave: Vector3i = Vector3i(floori(punto.x / CELDA), floori(punto.y / CELDA), floori(punto.z / CELDA))
	if not _celdas.has(clave):
		_celdas[clave] = PackedVector3Array()
	var puntos: PackedVector3Array = _celdas[clave]
	puntos.append(punto)
	_celdas[clave] = puntos
	cantidad += 1


## Muestras del segmento a..b cada `paso` m (incluye ambos extremos).
func agregar_segmento(a: Vector3, b: Vector3, paso: float) -> void:
	var pasos: int = maxi(1, ceili(a.distance_to(b) / paso))
	for i: int in range(pasos + 1):
		agregar(a.lerp(b, float(i) / float(pasos)))


## ¿Algún punto queda a menos de `margen` de la pieza (Piezas.distancia)?
func toca(pieza: Dictionary, margen: float) -> bool:
	var caja: AABB = Piezas.caja_global(pieza).grow(margen)
	var desde: Vector3i = Vector3i(floori(caja.position.x / CELDA), floori(caja.position.y / CELDA), floori(caja.position.z / CELDA))
	var hasta: Vector3i = Vector3i(floori(caja.end.x / CELDA), floori(caja.end.y / CELDA), floori(caja.end.z / CELDA))
	for x: int in range(desde.x, hasta.x + 1):
		for y: int in range(desde.y, hasta.y + 1):
			for z: int in range(desde.z, hasta.z + 1):
				var clave: Vector3i = Vector3i(x, y, z)
				if not _celdas.has(clave):
					continue
				for punto: Vector3 in _celdas[clave] as PackedVector3Array:
					if caja.has_point(punto) and Piezas.distancia(pieza, punto) < margen:
						return true
	return false
