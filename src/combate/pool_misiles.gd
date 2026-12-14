class_name PoolMisiles
extends Node3D
## Pool fijo de misiles (nodos reutilizados). Un pool por bando.

signal detonado(misil: Misil, posicion: Vector3)
signal fallado(misil: Misil, motivo: StringName, posicion: Vector3)

var misiles: Array[Misil] = []
var bando: int = Capas.BANDO_JUGADOR


func configurar(cantidad: int, bando_misiles: int, mascara: int, duenia: Mision = null) -> void:
	bando = bando_misiles
	for i: int in range(cantidad):
		var misil: Misil = Misil.new()
		misil.bando = bando
		misil.mascara = mascara
		misil.mision = duenia
		misil.detonado.connect(func(m: Misil, p: Vector3) -> void: detonado.emit(m, p))
		misil.fallado.connect(func(m: Misil, mot: StringName, p: Vector3) -> void: fallado.emit(m, mot, p))
		add_child(misil)
		misiles.append(misil)


func lanzar(desde: Vector3, dir: Vector3, blanco: Node3D, datos: Dictionary, quien: Node) -> Misil:
	for misil: Misil in misiles:
		if not misil.activo:
			misil.lanzar(desde, dir, blanco, datos, quien)
			return misil
	return null


func vivos() -> int:
	var n: int = 0
	for misil: Misil in misiles:
		if misil.activo:
			n += 1
	return n


func apagar_todos() -> void:
	for misil: Misil in misiles:
		misil.apagar()
