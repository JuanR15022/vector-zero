class_name Explosiones
extends Node3D
## Coordina la explosión con el pool visual de la misión, el sonido y el temblor por distancia.

const TAMANOS: Dictionary = {
	&"pequena": 3.2,
	&"mediana": 6.5,
	&"grande": 12.0,
	&"jefe": 22.0,
}

## Punto de referencia para el temblor (la nave del jugador).
var referencia: Node3D = null


func crear_tipo(posicion: Vector3, clase: StringName) -> void:
	crear(posicion, float(TAMANOS.get(clase, 6.5)))


func crear(posicion: Vector3, tamano: float) -> void:
	# v1.2: las explosiones medianas y grandes (derribos grandes, jefes) también rompen los obstáculos destructibles cercanos.
	if tamano >= DatosDestructibles.EXPLOSION_MIN and not Destructible.vivos.is_empty():
		Destructible.explosion_en(posicion, tamano * DatosDestructibles.EXPLOSION_ALCANCE, tamano * DatosDestructibles.EXPLOSION_FACTOR)
	if Efectos.es_headless():
		return
	Efectos.explosion(posicion, tamano)
	if is_instance_valid(referencia):
		var distancia: float = referencia.global_position.distance_to(posicion)
		Efectos.agregar_trauma(clampf(tamano * 6.0 / maxf(distancia, 1.0), 0.0, 0.5))
	var id_sfx: StringName = &"explosion_chica"
	if tamano >= 18.0:
		id_sfx = &"explosion_jefe"
	elif tamano >= 10.0:
		id_sfx = &"explosion_grande"
	elif tamano >= 5.0:
		id_sfx = &"explosion"
	Sonido.efecto(id_sfx, posicion)
