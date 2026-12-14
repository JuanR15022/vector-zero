class_name EnemigoTorreta
extends Enemigo
## Torreta Centinela: fija, gira hacia el jugador; con él en alcance avisa (0,6 s) y dispara un abanico de 4 tiros;
## cada N ataques lanza un misil guiado lento (el HUD avisa del misil entrante; se esquiva con barrel roll o turbo).

var _enfriamiento: float = 1.0
var _ataques: int = 0
var _es_misil: bool = false


func al_iniciar() -> void:
	direccion = -global_basis.z
	_enfriamiento = 0.8 + Juego.rng.randf() * 1.5


func decidir() -> void:
	var j: Nave = jugador()
	if j == null:
		return
	var distancia: float = global_position.distance_to(j.global_position)
	match estado:
		&"entrar", &"atacar":
			if _enfriamiento <= 0.0 and distancia < float(datos["alcance"]):
				_ataques += 1
				_es_misil = _ataques % int(datos["misil_cada"]) == 0
				avisar_ataque(StringName(datos.get("sonido_aviso", &"aviso_anillo")))
		&"aviso":
			if tiempo_estado >= float(datos["aviso"]):
				if _es_misil:
					_lanzar_misil(j)
				else:
					_abanico(j)
				_terminar_ataque()


func _lanzar_misil(j: Nave) -> void:
	# Su misil es de las misiones de antes de la fase 10: no lo frena el tope de persecución (sí cuenta para él).
	if mision == null:
		return
	var datos_misil: Dictionary = {
		"dano": float(datos["misil_dano"]) * Juego.factor(&"dano"),
		"velocidad": float(datos["misil_velocidad"]) * Juego.factor(&"misil_vel_factor"),
		"giro": float(datos["misil_giro"]) * Juego.factor(&"misil_giro_factor"),
		"vida": float(datos["misil_vida"]), "proximidad": float(datos["misil_proximidad"]),
	}
	mision.misiles_enemigos.lanzar(global_position + direccion * 5.0, direccion, j, datos_misil, self)
	Sonido.efecto(&"misil_enemigo", global_position)


## Abanico horizontal de N tiros centrado en el punto de intercepción.
func _abanico(j: Nave) -> void:
	var cantidad: int = int(datos["abanico"])
	var apertura: float = float(datos["apertura"])
	var rapidez: float = float(datos["velocidad_bala"]) * Juego.factor(&"velocidad_bala")
	var salida: Vector3 = global_position + direccion * (float(datos["radio"]) + 1.5)
	var centro: Vector3 = (Util3D.intercepcion(salida, j.global_position, j.velocidad_mundo, rapidez) - salida).normalized()
	var eje: Vector3 = Util3D.mirando(centro).y
	for i: int in range(cantidad):
		var angulo: float = (float(i) - float(cantidad - 1) * 0.5) * apertura
		mision.pool_enemigos.disparar(salida, centro.rotated(eje, angulo) * rapidez, float(datos["dano"]) * Juego.factor(&"dano"), self)
	Sonido.efecto(&"laser_enemigo", salida)


func _terminar_ataque() -> void:
	_enfriamiento = float(datos["enfriamiento"]) / Juego.factor(&"cadencia")
	cambiar_estado(&"atacar")


func mover(delta: float) -> void:
	_enfriamiento -= delta
	var j: Nave = jugador()
	if j == null:
		return
	direccion = Util3D.girar_hacia(direccion, j.global_position - global_position, float(datos["giro"]) * delta)
	global_basis = Util3D.mirando(direccion)
