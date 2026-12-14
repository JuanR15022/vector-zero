class_name Golpe
extends RefCounted
## Un golpe de daño. Todo daño pasa por `Salud.recibir(golpe)`.

const LASER: StringName = &"laser"
const MISIL: StringName = &"misil"
const EXPLOSION: StringName = &"explosion"
const CHOQUE: StringName = &"choque"

var dano: float = 0.0
var tipo: StringName = LASER
var origen: Node = null
var posicion: Vector3 = Vector3.ZERO
var critico: bool = false
## Atraviesa escudos frontales (Portador Égida) y blindajes (GDD §3.1: rayo perforante cargado).
var perforante: bool = false
## Bando que lo causó (Capas.BANDO_*): sirve para contar derribos del jugador.
var bando: int = Capas.BANDO_JUGADOR


func _init(cantidad: float = 0.0, clase: StringName = LASER, fuente: Node = null, donde: Vector3 = Vector3.ZERO) -> void:
	dano = cantidad
	tipo = clase
	origen = fuente
	posicion = donde


## Los proyectiles (láser y misil) se pueden esquivar con el barrel roll; choques y explosiones no.
func es_proyectil() -> bool:
	return tipo == LASER or tipo == MISIL
