class_name EnemigoOrbe
extends Enemigo
## Proyectil INTERCEPTABLE (orbe del Portador, misiles de la Fragata, rocas y esferas de jefe): un enemigo pequeño que
## se puede derribar (da poco puntaje), persigue al jugador girando `giro` rad/s y estalla por proximidad (golpe de
## misil: el barrel roll lo deja pasar). Se apaga solo al acabar su vida, sin puntaje.

var _vida_restante: float = 0.0
var _rapidez: float = 0.0


## v1.4 · SIGILO: es un proyectil, no un vigía.
func cuenta_sigilo() -> bool:
	return false


func al_iniciar() -> void:
	direccion = -global_basis.z
	_vida_restante = float(datos["vida_max"])
	_rapidez = float(datos["velocidad"]) * Juego.factor(&"velocidad_bala")
	cambiar_estado(&"vuelo")


func prioridad_bot() -> float:
	return 0.5


func mover(delta: float) -> void:
	_vida_restante -= delta
	if _vida_restante <= 0.0:
		explotar_sin_puntaje()
		return
	_rapidez = minf(_rapidez + float(datos.get("aceleracion", 0.0)) * delta, float(datos.get("velocidad_max", _rapidez)))
	var j: Nave = jugador()
	if j != null:
		direccion = Util3D.girar_hacia(direccion, j.global_position - global_position, float(datos["giro"]) * delta)
		var alcance: float = float(datos["proximidad"]) + float(j.datos["radio_colision"])
		if global_position.distance_to(j.global_position) <= alcance and j.salud.esquiva <= 0.0:
			_estallar(j)
			return
	global_position += direccion * _rapidez * delta
	global_basis = Util3D.mirando(direccion)


func _estallar(j: Nave) -> void:
	if global_position.distance_to(j.global_position) <= float(datos["radio_explosion"]) + float(j.datos["radio_colision"]):
		var golpe: Golpe = Golpe.new(float(datos["dano"]) * Juego.factor(&"dano"), Golpe.MISIL, self, global_position)
		golpe.bando = Capas.BANDO_ENEMIGO
		j.salud.recibir(golpe)
	explotar_sin_puntaje()
