class_name EnemigoKamikaze
extends Enemigo
## Kamikaze: se acerca, al entrar en distancia de carga avisa (parpadeo 0,6 s frenando) y embiste a gran velocidad.
## Explota por proximidad (daño de explosión en radio) o al acabarse la carga / chocar con una roca.

var _deseada: Vector3 = Vector3.FORWARD


func al_iniciar() -> void:
	direccion = -global_basis.z
	var j: Nave = jugador()
	if j != null:
		direccion = (j.global_position - global_position).normalized()
	_deseada = direccion
	cambiar_estado(&"acercar")


func decidir() -> void:
	var j: Nave = jugador()
	if j == null:
		return
	var hacia: Vector3 = j.global_position - global_position
	match estado:
		&"acercar":
			_deseada = hacia
			if hacia.length() < float(datos["distancia_carga"]):
				avisar_ataque(&"aviso_sirena")
			var normal: Vector3 = evasion(direccion)
			if normal != Vector3.ZERO:
				_deseada = _deseada.normalized() + normal * 1.5
		&"aviso":
			_deseada = j.global_position + j.velocidad_mundo * 0.5 - global_position
			if tiempo_estado >= float(datos["aviso"]):
				cambiar_estado(&"carga")
		&"carga":
			_deseada = Util3D.intercepcion(global_position, j.global_position, j.velocidad_mundo, float(datos["velocidad_carga"])) - global_position


func mover(delta: float) -> void:
	var rapidez: float = float(datos["velocidad"])
	var giro: float = float(datos["giro"]) * 1.6
	if estado == &"aviso":
		rapidez *= 0.5
		giro *= 2.0
	elif estado == &"carga":
		rapidez = float(datos["velocidad_carga"])
		giro = float(datos["giro"])
	direccion = Util3D.girar_hacia(direccion, _deseada, giro * delta)
	var paso: Vector3 = direccion * rapidez * delta
	if estado == &"carga":
		var j: Nave = jugador()
		if j != null and global_position.distance_to(j.global_position) < float(datos["radio_explosion"]) * 0.6:
			_explotar()
			return
		if tiempo_estado >= float(datos["vida_carga"]):
			_explotar()
			return
		if _roca_cerca(paso):
			# v1.1: en vuelo libre, embestir contra una roca o una pared es mérito de la maniobra del jugador: derribo con
			# bono MANIOBRA (la onda aún daña si el jugador está pegado). En el raíl sigue como en la v1: explota sin puntaje.
			if mision != null and mision.en_libre():
				_danar_cercanos()
				estrellarse(global_position + paso, -direccion)
			else:
				_explotar()
			return
	global_position += paso
	global_basis = Util3D.mirando(direccion)


func _roca_cerca(paso: Vector3) -> bool:
	# B-007: reutiliza la consulta de rayo de Enemigo (máscara mundo) en vez de crear una por tick.
	_consulta.from = global_position
	_consulta.to = global_position + paso * 2.0
	return not get_world_3d().direct_space_state.intersect_ray(_consulta).is_empty()


func _explotar() -> void:
	_danar_cercanos()
	explotar_sin_puntaje()


func _danar_cercanos() -> void:
	var j: Nave = jugador()
	if j != null and global_position.distance_to(j.global_position) <= float(datos["radio_explosion"]):
		var golpe: Golpe = Golpe.new(float(datos["dano"]) * Juego.factor(&"dano"), Golpe.EXPLOSION, self, global_position)
		golpe.bando = Capas.BANDO_ENEMIGO
		j.salud.recibir(golpe)
