class_name Piezas
extends RefCounted
## Piezas de geometría de un mundo (fase 4A): cada una es una malla unidad (Mallas) escalada a `medidas`, con un material
## compartido y una colisión simple (caja orientada, esfera o ninguna). Datos puros (sin nodos): los generadores las
## crean, las pruebas las comprueban y CampoAsteroides las dibuja (MultiMesh por malla+material+zona) y activa su
## colisión solo cerca de la nave. Una rejilla espacial evita recorrer todas las piezas en cada consulta.
##
## Pieza: {"malla": StringName, "material": StringName, "t": Transform3D (base ortonormal), "medidas": Vector3 (tamaño
## total), "colision": SIN_COLISION|CAJA|ESFERA, "grupo": StringName (secreto o rama a la que pertenece, o &"")}.

const SIN_COLISION: int = 0
const CAJA: int = 1
const ESFERA: int = 2
const CELDA: float = 80.0

var lista: Array[Dictionary] = []
## Celda (Vector3i) -> índices de piezas con colisión que la tocan.
var _celdas: Dictionary = {}


## `detalle` (fase 12): pieza de decoración (se dibuja con alcance corto y sin sombra; ver CampoAsteroides).
func agregar(malla: StringName, material: StringName, t: Transform3D, medidas: Vector3, colision: int = CAJA,
		grupo: StringName = &"", detalle: bool = false) -> Dictionary:
	var pieza: Dictionary = {"malla": malla, "material": material, "t": Transform3D(t.basis.orthonormalized(), t.origin),
		"medidas": medidas, "colision": colision, "grupo": grupo, "detalle": detalle}
	lista.append(pieza)
	if colision != SIN_COLISION:
		_indexar(lista.size() - 1)
	return pieza


func _indexar(indice: int) -> void:
	var pieza: Dictionary = lista[indice]
	var caja: AABB = caja_global(pieza)
	var desde: Vector3i = _celda(caja.position)
	var hasta: Vector3i = _celda(caja.end)
	for x: int in range(desde.x, hasta.x + 1):
		for y: int in range(desde.y, hasta.y + 1):
			for z: int in range(desde.z, hasta.z + 1):
				var clave: Vector3i = Vector3i(x, y, z)
				if not _celdas.has(clave):
					_celdas[clave] = PackedInt32Array()
				var indices: PackedInt32Array = _celdas[clave]
				indices.append(indice)
				_celdas[clave] = indices


static func _celda(p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x / CELDA), floori(p.y / CELDA), floori(p.z / CELDA))


## Caja alineada a los ejes que envuelve la pieza.
static func caja_global(pieza: Dictionary) -> AABB:
	var medidas: Vector3 = pieza["medidas"]
	return (pieza["t"] as Transform3D) * AABB(-medidas * 0.5, medidas)


## Radio de la esfera que envuelve la pieza.
static func radio(pieza: Dictionary) -> float:
	return (pieza["medidas"] as Vector3).length() * 0.5


## Distancia (con signo: negativa dentro) de un punto a la forma de colisión de la pieza.
static func distancia(pieza: Dictionary, punto: Vector3) -> float:
	var t: Transform3D = pieza["t"]
	var medidas: Vector3 = pieza["medidas"]
	var local: Vector3 = t.basis.transposed() * (punto - t.origin)
	if int(pieza["colision"]) == ESFERA:
		return local.length() - medidas.x * 0.5
	var q: Vector3 = local.abs() - medidas * 0.5
	var fuera: Vector3 = Vector3(maxf(q.x, 0.0), maxf(q.y, 0.0), maxf(q.z, 0.0))
	return fuera.length() + minf(maxf(q.x, maxf(q.y, q.z)), 0.0)


## Índices de las piezas con colisión cuyas celdas tocan la esfera (punto, alcance). Puede repetir índices.
func cercanas(punto: Vector3, alcance: float) -> PackedInt32Array:
	var salida: PackedInt32Array = PackedInt32Array()
	var desde: Vector3i = _celda(punto - Vector3.ONE * alcance)
	var hasta: Vector3i = _celda(punto + Vector3.ONE * alcance)
	for x: int in range(desde.x, hasta.x + 1):
		for y: int in range(desde.y, hasta.y + 1):
			for z: int in range(desde.z, hasta.z + 1):
				var clave: Vector3i = Vector3i(x, y, z)
				if _celdas.has(clave):
					salida.append_array(_celdas[clave] as PackedInt32Array)
	return salida


## Distancia mínima del punto a cualquier pieza con colisión (hasta `alcance`; INF si no hay ninguna a ese alcance).
func distancia_minima(punto: Vector3, alcance: float) -> float:
	var minima: float = INF
	for indice: int in cercanas(punto, alcance):
		minima = minf(minima, distancia(lista[indice], punto))
	return minima


## ¿Hay geometría a menos de `margen` del punto?
func choca(punto: Vector3, margen: float) -> bool:
	for indice: int in cercanas(punto, margen):
		if distancia(lista[indice], punto) < margen:
			return true
	return false


func vacia() -> bool:
	return lista.is_empty()
