class_name EnemigoVesper
extends EnemigoCaza
## VESPER (v1.2, paquete P): el as rival con nombre. Caza prototipo de La Forja (casco obsidiana, acento violeta)
## pilotado por una copia táctica de ÁBACO que ESTUDIA cómo vuela Mateo: registra hacia qué lado suele romper el jugador
## y apunta sus ráfagas y su flanco a ese lado ("lectura"). Más duro y listo que un Espectro: escudo propio, barrel roll
## defensivo al verse apuntado o al recibir fuego, bengalas, persecución de as y un misil guiado cada 3 ráfagas.
## Aviso propio: doble trino violeta (0,6 s) antes de cada ráfaga. Su nombre sale en el HUD y en la fijación.
## Reaparece: en las misiones de "retirada_en" (m2, m4) no muere: al bajar de "retirada_umbral" de vida (o pasados
## "retirada_tiempo" s) suelta bengalas y se RETIRA a toda velocidad (sin puntaje, +bono si lo obligaste). Donde no se
## retira (m5, modos extra) se le derriba de verdad. Emite Eventos.vesper_aparece / vesper_retirada / vesper_derribado.
## Contraataque: no volar predecible (cambiar el lado del quiebro), soltar bengalas a su misil, fijarlo con misiles
## cuando acaba su barrel roll (enfriamiento de 5,5 s) y la Bomba EMP.

var _roll: float = 0.0
var _roll_enfriamiento: float = 0.0
var _roll_dir: Vector3 = Vector3.ZERO
## Lado al que suele romper el jugador (-1 izquierda .. 1 derecha), media móvil de lo observado.
var habito: float = 0.0
var _rafagas: int = 0
var _anunciado: bool = false
var _en_combate: float = 0.0
var _retirada_dir: Vector3 = Vector3.UP
## true si en esta misión se retira en vez de morir.
var se_retira: bool = false
## true desde que empezó a retirarse (ya no se le puede dañar ni fijar).
var retirandose: bool = false
## true si la retirada la forzó el jugador (bajándole la vida).
var retirada_forzada: bool = false
## Segundos de duelo tras los que rompe contacto aunque en esta misión no se retire por daño (modos extra); 0 = nunca.
var retirada_tardia: float = 0.0


func al_iniciar() -> void:
	super.al_iniciar()
	_roll_enfriamiento = float(datos["roll_enfriamiento"]) * 0.5
	var lista: Array = datos.get("retirada_en", []) as Array
	se_retira = mision != null and mision.id_mision in lista
	if mision != null and mision.id_mision in (datos.get("retirada_tardia_en", []) as Array):
		retirada_tardia = float(datos.get("retirada_tardia", 0.0))
	salud.golpeado.connect(func(_g: Golpe, _d: float) -> void: barrel_roll())
	destruido.connect(_al_destruirse)


func atacable() -> bool:
	return vivo() and not retirandose


## El bot lo prefiere un poco a otros blancos a la misma distancia (es el que más daño hace).
func prioridad_bot() -> float:
	return float(datos.get("prioridad_bot", 0.8))


## No muere en las misiones de retirada: el daño que lo dejaría por debajo del umbral se recorta y se va.
func filtrar_golpe(golpe: Golpe, dano: float) -> float:
	if retirandose:
		return 0.0
	var pasa: float = super.filtrar_golpe(golpe, dano)
	if not se_retira or salud == null:
		return pasa
	var umbral: float = salud.vida_max * float(datos["retirada_umbral"])
	var margen: float = salud.escudo + salud.vida - umbral
	if pasa >= margen:
		retirarse(true)
		return maxf(0.0, margen)
	return pasa


## Empieza la retirada (una sola vez): bengalas, cartel y huida hacia arriba y lejos del jugador.
func retirarse(forzada: bool) -> void:
	if retirandose or not vivo():
		return
	retirandose = true
	# Huyendo no se le puede aturdir (aturdido se quedaba parado e invulnerable hasta que se le pasaba).
	aturdido = 0.0
	retirada_forzada = forzada
	fijando_jugador = 0.0
	var j: Nave = jugador()
	var lejos: Vector3 = (global_position - j.global_position) if j != null else direccion
	if lejos.length_squared() < 1.0:
		lejos = direccion
	_retirada_dir = (lejos.normalized() + Vector3.UP * 0.6).normalized()
	cambiar_estado(&"retirada")
	soltar_bengalas()
	Sonido.efecto(&"aviso_vesper", global_position)
	if mision != null:
		if forzada:
			var bono: int = int(datos.get("bono_retirada", 0))
			mision.marcador.bono(bono)
			Efectos.numero_flotante(global_position + Vector3(0.0, 6.0, 0.0), tr("HUD_VESPER_RETIRADA_BONO") % bono,
				Color(0.72, 0.45, 1.0), 1.3)
		mision.cartel(tr("HUD_VESPER_RETIRADA"))
	Eventos.vesper_retirada.emit(self)


func _al_destruirse(_enemigo: Enemigo, por_jugador: bool) -> void:
	if por_jugador and not retirandose:
		Eventos.vesper_derribado.emit(self)


func decidir() -> void:
	if retirandose:
		return
	var j: Nave = jugador()
	if j != null:
		_leer_piloto(j)
		if not _anunciado and global_position.distance_to(j.global_position) < float(datos["anuncio_distancia"]):
			_anunciado = true
			if mision != null:
				mision.cartel(tr("HUD_VESPER_APARECE"))
			Eventos.vesper_aparece.emit(self)
	super.decidir()
	if j == null or _roll_enfriamiento > 0.0:
		return
	var hacia: Vector3 = global_position - j.global_position
	if hacia.length() < float(datos["alcance"]) and j.frente().angle_to(hacia) < float(datos["roll_cono"]):
		barrel_roll()


## Lectura: hacia qué lado se mueve el jugador respecto a su morro (media móvil entre -1 y 1).
func _leer_piloto(j: Nave) -> void:
	var rapidez: float = j.velocidad_mundo.length()
	if rapidez < 5.0:
		return
	var derecha: Vector3 = Util3D.mirando(j.frente()).x
	var lateral: float = clampf(j.velocidad_mundo.dot(derecha) / rapidez * 3.0, -1.0, 1.0)
	var peso: float = float(datos["lectura_peso"])
	habito = clampf(lerpf(habito, lateral, peso), -1.0, 1.0)


## Apunta por delante del jugador y hacia el lado al que suele romper.
func objetivo_ataque(j: Nave) -> Vector3:
	var derecha: Vector3 = Util3D.mirando(j.frente()).x
	return super.objetivo_ataque(j) + derecha * habito * float(datos["lectura_desvio"])


func barrel_roll() -> void:
	if _roll_enfriamiento > 0.0 or not vivo() or retirandose:
		return
	_roll = float(datos["roll_duracion"])
	_roll_enfriamiento = float(datos["roll_enfriamiento"])
	salud.esquiva = _roll
	var lado: Vector3 = direccion.cross(Vector3.UP)
	if lado.length_squared() < 0.01:
		lado = Vector3.RIGHT
	# Como buen as, rompe hacia el lado contrario de su último quiebro.
	var signo: float = -signf(_roll_dir.dot(lado)) if _roll_dir != Vector3.ZERO else (1.0 if Juego.rng.randf() < 0.5 else -1.0)
	if signo == 0.0:
		signo = 1.0
	_roll_dir = lado.normalized() * signo
	Sonido.efecto(&"barrel_roll", global_position)


func girando() -> bool:
	return _roll > 0.0


## Un misil del jugador: barrel roll (si no lo tiene en enfriamiento, el de la clase base).
func _iniciar_evasion_misil() -> void:
	if _roll_enfriamiento <= 0.0:
		barrel_roll()
	else:
		super._iniciar_evasion_misil()


func al_terminar_rafaga(j: Nave) -> void:
	_rafagas += 1
	if mision == null or _rafagas % maxi(1, int(datos["misil_cada"])) != 0:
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
	if retirandose:
		_huir(delta)
		return
	_en_combate += delta
	if se_retira and _en_combate >= float(datos["retirada_tiempo"]):
		retirarse(false)
		return
	if retirada_tardia > 0.0 and _en_combate >= retirada_tardia:
		retirarse(false)
		return
	_roll_enfriamiento -= delta
	if _roll > 0.0:
		_roll -= delta
		_avanzar(_roll_dir * float(datos["roll_lateral"]) * delta)
		if _muerto:
			return
	super.mover(delta)
	if _muerto or modelo == null:
		return
	var angulo: float = 0.0
	if _roll > 0.0:
		angulo = (1.0 - _roll / float(datos["roll_duracion"])) * TAU
	modelo.basis = Basis(Vector3.FORWARD, angulo)


## Retirada: acelera hacia arriba y lejos durante "retirada_duracion" s y se va sin puntaje.
func _huir(delta: float) -> void:
	direccion = Util3D.girar_hacia(direccion, _retirada_dir, 3.0 * delta)
	global_position += direccion * float(datos["retirada_velocidad"]) * delta
	global_basis = Util3D.mirando(direccion)
	if tiempo_estado >= float(datos["retirada_duracion"]):
		retirar()
