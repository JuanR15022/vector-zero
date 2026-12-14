class_name Tramo
extends Node3D
## Base de un tramo de misión (ARQUITECTURA §6). Cada tramo empieza en `ancla` (donde terminó el anterior: transición
## continua) y su geometría se describe en coordenadas locales a ella. Ciclo: preparar() (geometría pura) →
## generar_rocas() → poblar() (ya en el árbol) → iniciar() al llegar → avanzar() cada tick → `completado`.
## El checkpoint es el inicio del tramo: revivir() deja la nave ahí y reinicia lo que haga falta.

signal completado(tramo: Tramo)

var mision: Mision = null
var datos: Dictionary = {}
var indice: int = 0
var ancla: Transform3D = Transform3D.IDENTITY
var activo: bool = false
var hecho: bool = false
var tiempo: float = 0.0
## Enemigos que salieron de las oleadas de este tramo (para "despejada" y el fin por oleadas).
var de_oleada: Array[Enemigo] = []
var oleadas: Oleadas = Oleadas.new()


func preparar(duenia: Mision, definicion: Dictionary, numero: int, entrada: Transform3D) -> void:
	mision = duenia
	datos = definicion
	indice = numero
	ancla = entrada
	name = "Tramo%d" % numero


## Modo de vuelo del tramo (Mision.RAIL o Mision.ARENA).
func modo() -> int:
	return Mision.RAIL


## Transformación de salida: donde empieza el tramo siguiente (-Z = avance).
func salida() -> Transform3D:
	return ancla


## Añade a `rocas` (x, y, z, radio) las rocas del tramo. `libre`: Callable(Vector3, float) -> bool que dice si un punto
## está lejos de los corredores y zonas de los OTROS tramos.
func generar_rocas(_rocas: Array[Vector4], _libre: Callable) -> void:
	pass


## ¿El punto (con margen) cae en el corredor o la zona de este tramo?
func ocupa(_punto: Vector3, _margen: float) -> bool:
	return false


## Crea los objetos del tramo (ya está en el árbol).
func poblar() -> void:
	pass


func iniciar(_desde_checkpoint: bool) -> void:
	activo = true
	tiempo = 0.0
	de_oleada.clear()


func avanzar(delta: float) -> void:
	tiempo += delta


## A 10 Hz con la posición de la nave (secretos, portales...).
func vigilar(_posicion: Vector3) -> void:
	pass


## Reaparición en el checkpoint de este tramo.
func revivir() -> void:
	pass


func terminar() -> void:
	if hecho:
		return
	hecho = true
	activo = false
	completado.emit(self)


func nombre_hud() -> String:
	return tr(String(datos.get("nombre", "")))


## Línea de objetivo/aviso para el HUD (vacía si no hay nada que decir).
func texto_hud() -> String:
	return ""


## Waypoints del bot (posiciones globales y blancos) según la ruta (&"normal" | &"explorar").
func ruta_bot(_ruta: StringName) -> Array[Dictionary]:
	return []


func vivos_de_oleada() -> int:
	var n: int = 0
	for enemigo: Enemigo in de_oleada:
		if is_instance_valid(enemigo) and enemigo.vivo():
			n += 1
	return n


func registrar_oleada(enemigo: Enemigo) -> void:
	de_oleada.append(enemigo)
	oleadas.anotar(enemigo)
	# Se purgan los muertos de vez en cuando para que la lista no crezca.
	if de_oleada.size() > 64:
		var vivos: Array[Enemigo] = []
		for e: Enemigo in de_oleada:
			if is_instance_valid(e) and e.vivo():
				vivos.append(e)
		de_oleada = vivos
