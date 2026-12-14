class_name EnemigoEspectro
extends EnemigoCaza
## Caza Espectro (GDD §6, élite M4–M6): escudo propio, persigue en PAREJAS (el compañero ataca desde el otro costado)
## y hace barrel roll defensivo al recibir fuego o al verse apuntado (invulnerable a proyectiles durante el giro).
## Doble destello carmesí 0,55 s → 2 haces + 1 misil guiado al acabar la ráfaga.

var pareja: EnemigoEspectro = null
var _lado: float = 1.0
var _roll: float = 0.0
var _roll_enfriamiento: float = 0.0
var _roll_dir: Vector3 = Vector3.ZERO


func al_iniciar() -> void:
	super.al_iniciar()
	_roll_enfriamiento = float(datos["roll_enfriamiento"]) * 0.5
	_buscar_pareja()
	salud.golpeado.connect(func(_g: Golpe, _d: float) -> void: barrel_roll())


func _buscar_pareja() -> void:
	if mision == null:
		return
	for otro: Enemigo in mision.enemigos:
		var espectro: EnemigoEspectro = otro as EnemigoEspectro
		if espectro != null and espectro != self and espectro.vivo() and espectro.pareja == null:
			pareja = espectro
			espectro.pareja = self
			_lado = -espectro._lado
			return


func objetivo_ataque(j: Nave) -> Vector3:
	var punto: Vector3 = super.objetivo_ataque(j)
	if pareja != null and is_instance_valid(pareja) and pareja.vivo():
		punto += Util3D.mirando(j.frente()).x * float(datos["separacion_pareja"]) * _lado
	return punto


func decidir() -> void:
	super.decidir()
	var j: Nave = jugador()
	if j == null or _roll_enfriamiento > 0.0:
		return
	var hacia: Vector3 = global_position - j.global_position
	if hacia.length() < float(datos["alcance"]) and j.frente().angle_to(hacia) < float(datos["roll_cono"]):
		barrel_roll()


## Barrel roll defensivo: giro visual, salto lateral y esquiva de proyectiles mientras dura.
func barrel_roll() -> void:
	if _roll_enfriamiento > 0.0 or not vivo():
		return
	_roll = float(datos["roll_duracion"])
	_roll_enfriamiento = float(datos["roll_enfriamiento"])
	salud.esquiva = _roll
	var lado: Vector3 = direccion.cross(Vector3.UP)
	if lado.length_squared() < 0.01:
		lado = Vector3.RIGHT
	_roll_dir = lado.normalized() * (1.0 if Juego.rng.randf() < 0.5 else -1.0)
	Sonido.efecto(&"barrel_roll", global_position)


func girando() -> bool:
	return _roll > 0.0


func al_terminar_rafaga(j: Nave) -> void:
	# Su misil es de las misiones de antes de la fase 10: no lo frena el tope de persecución (sí cuenta para él).
	if mision == null:
		return
	var datos_misil: Dictionary = {
		"dano": float(datos["misil_dano"]) * Juego.factor(&"dano"),
		"velocidad": float(datos["misil_velocidad"]) * Juego.factor(&"misil_vel_factor"),
		"giro": float(datos["misil_giro"]) * Juego.factor(&"misil_giro_factor"),
		"vida": float(datos["misil_vida"]), "proximidad": float(datos["misil_proximidad"]),
	}
	mision.misiles_enemigos.lanzar(global_position + direccion * 4.0, direccion, j, datos_misil, self)
	Sonido.efecto(&"misil_enemigo", global_position)


func mover(delta: float) -> void:
	_roll_enfriamiento -= delta
	if _roll > 0.0:
		_roll -= delta
		if presa != null:
			_avanzar(_roll_dir * float(datos["roll_lateral"]) * delta)
		else:
			global_position += _roll_dir * float(datos["roll_lateral"]) * delta
	super.mover(delta)
	var angulo: float = 0.0
	if _roll > 0.0:
		angulo = (1.0 - _roll / float(datos["roll_duracion"])) * TAU
	modelo.basis = Basis(Vector3.FORWARD, angulo)
