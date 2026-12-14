class_name EnemigoCaza
extends Enemigo
## Caza: persigue al jugador apuntando por delante de él; cuando lo tiene de frente avisa (destello 0,5 s),
## dispara una ráfaga y rompe hacia un lado unos segundos antes de volver a atacar. Base del Enjambre, el Interceptor
## y el Espectro (ganchos: objetivo_ataque, al_terminar_rafaga).

var fijando_jugador: float = 0.0
var _deseada: Vector3 = Vector3.FORWARD
var _enfriamiento: float = 1.0
var _disparos_restantes: int = 0
var _proximo_disparo: float = 0.0
var _huida: Vector3 = Vector3.FORWARD
var _persecucion_cd: float = 2.0
var _cola_objetivo: Vector3 = Vector3.ZERO
var _bengala_cd: float = 0.0
var _misiles_vistos: Array[int] = []
var _evasion_roll_t: float = 0.0
var _evasion_roll_dir: Vector3 = Vector3.RIGHT
## v1.1: pilotaje según su nivel (novato / medio / as) al perseguir por sitios estrechos.
var pilotaje: Pilotaje = null
var _casco: PhysicsShapeQueryParameters3D = null
## v1.2: IA de huida (Presa) cuando este caza es la presa de una cacería; null = se comporta como siempre.
var presa: Presa = null
## Bengalas soltadas en total (las pruebas y el registro de la presa).
var bengalas_soltadas: int = 0


func al_iniciar() -> void:
	direccion = -global_basis.z
	var j: Nave = jugador()
	if j != null:
		direccion = (j.global_position - global_position).normalized()
	_deseada = direccion
	_enfriamiento = 1.0 + Juego.rng.randf() * 1.2
	_persecucion_cd = 2.0 + Juego.rng.randf() * 2.5
	_cola_objetivo = global_position
	pilotaje = Pilotaje.new(tipo)
	pilotaje.iniciar(hash(String(name)))


func persiguiendo() -> bool:
	return estado == &"perseguir"


func fijacion_progreso() -> float:
	return clampf(fijando_jugador, 0.0, 1.0) if estado == &"perseguir" else 0.0


func decidir() -> void:
	if presa != null:
		presa.decidir(self, jugador())
		return
	var j: Nave = jugador()
	if j == null:
		_deseada = direccion
		fijando_jugador = 0.0
		return
	reaccionar_misiles()
	var hacia: Vector3 = j.global_position - global_position
	var distancia: float = hacia.length()
	match estado:
		&"entrar":
			_deseada = hacia
			if tiempo_estado > 1.0 or distancia < float(datos["alcance"]):
				cambiar_estado(&"atacar")
		&"atacar":
			_deseada = objetivo_ataque(j) - global_position
			if _intentar_cola_rail(j, distancia):
				pass
			elif _intentar_iniciar_persecucion(j, hacia, distancia):
				pass
			elif distancia < float(datos["distancia_romper"]):
				_romper(hacia)
			elif _enfriamiento <= 0.0 and distancia < float(datos["alcance"]) and direccion.dot(hacia.normalized()) > 0.8:
				avisar_ataque(StringName(datos.get("sonido_aviso", &"aviso_destello")))
		&"perseguir":
			_deseada = pilotaje.objetivo_persecucion(self, j, _objetivo_persecucion(j)) - global_position
			var alc_p: float = float(datos.get("persecucion_alcance", 240.0))
			var dur_p: float = float(datos.get("persecucion_duracion_max", 7.5))
			if estado != &"perseguir":
				# El novato dudó ante el paso estrecho: ya rompió y perdió la fijación (sigue su huida desde ya).
				_deseada = _huida
			elif mision == null or not mision.en_libre() or distancia > alc_p * 1.35 or tiempo_estado >= dur_p:
				_terminar_persecucion(hacia)
			elif fijando_jugador >= 1.0:
				if mision.puede_lanzar_misil_enemigo():
					_lanzar_misil_persecucion(j)
					_terminar_persecucion(hacia)
		&"cola":
			# v1.2: pegado a la cola del jugador en el raíl (lo que el jugador puede romper frenando: OVERSHOOT).
			var cola: Dictionary = DatosOvershoot.COLA_RAIL
			_deseada = _objetivo_cola_rail(j) - global_position
			if mision == null or mision.en_libre() or tiempo_estado >= float(cola["duracion_max"]) \
					or distancia > float(cola["entrada_max"]) * 1.3:
				_romper(hacia)
			elif _enfriamiento <= 0.0 and distancia <= float(cola["disparo_max"]) and direccion.dot(hacia.normalized()) > 0.85:
				avisar_ataque(StringName(datos.get("sonido_aviso", &"aviso_destello")))
		&"aviso":
			_deseada = hacia
			if tiempo_estado >= float(datos["aviso"]):
				cambiar_estado(&"rafaga")
				_disparos_restantes = int(datos["rafaga"])
				_proximo_disparo = 0.0
		&"rafaga":
			_deseada = hacia
		&"huir":
			_deseada = _huida
			if tiempo_estado >= float(datos["huida"]):
				cambiar_estado(&"atacar")
	if estado == &"perseguir":
		# Persiguiendo: sondas con el margen y el tiempo de reacción de su nivel.
		_deseada = pilotaje.evitar(self, _deseada)
	else:
		var normal: Vector3 = evasion(direccion)
		if normal != Vector3.ZERO:
			_deseada = _deseada.normalized() + normal * 1.5


func _intentar_iniciar_persecucion(j: Nave, _hacia: Vector3, distancia: float) -> bool:
	if not bool(datos.get("puede_perseguir", false)) or mision == null or not mision.en_libre():
		return false
	var ia: Dictionary = DatosEnemigos.CAZA_IA
	if _persecucion_cd > 0.0 or distancia > float(datos.get("persecucion_alcance", 240.0)) 			or distancia < float(ia["persecucion_distancia_min"]):
		return false
	var max_pers: int = int(DatosDificultad.nivel(Juego.dificultad).get("perseguidores_max", 1))
	# La pista de persecución del bot (misión "persecucion") fija su propio tope.
	max_pers = int(mision.definicion.get("perseguidores_max", max_pers))
	if mision.perseguidores_activos() >= max_pers:
		return false
	var pos_rel: Vector3 = (global_position - j.global_position).normalized()
	var detras: bool = j.frente().dot(pos_rel) < float(ia["detras_dot"])
	if not detras and (distancia > float(ia["persecucion_frente_max"]) or Juego.rng.randf() >= float(ia["persecucion_prob_frente"])):
		return false
	_cola_objetivo = j.global_position - j.frente() * float(datos.get("persecucion_distancia", 78.0))
	fijando_jugador = 0.0
	cambiar_estado(&"perseguir")
	_deseada = _cola_objetivo - global_position
	mision.anotar_pilotaje(pilotaje.nivel, &"persecuciones")
	return true


## v1.2 · Cola en el raíl: un caza que puede perseguir y quedó detrás del jugador (tras cruzarse con él) se le pega a la
## cola a DatosOvershoot.COLA_RAIL["distancia"] m, igualando la velocidad del carril, y le dispara desde atrás. Con el tope
## de perseguidores de la dificultad (cuenta los cazas que ya van en cola; en raíl no hay persecución Top Gun).
func _intentar_cola_rail(j: Nave, distancia: float) -> bool:
	if not bool(datos.get("puede_perseguir", false)) or mision == null or mision.en_libre() or j.carril == null:
		return false
	var cola: Dictionary = DatosOvershoot.COLA_RAIL
	if _persecucion_cd > 0.0 or distancia > float(cola["entrada_max"]):
		return false
	var detras: float = (global_position - j.carril.global_position).dot(j.carril.global_basis.z)
	if detras < float(cola["detras_min"]):
		return false
	var max_pers: int = int(DatosDificultad.nivel(Juego.dificultad).get("perseguidores_max", 1))
	var activos: int = 0
	for otro: Enemigo in mision.enemigos:
		if otro is EnemigoCaza and otro != self and is_instance_valid(otro) and otro.vivo() and otro.estado == &"cola":
			activos += 1
	if activos >= max_pers:
		return false
	if Juego.rng.randf() >= float(cola["prob"]):
		_persecucion_cd = float(cola["reintento"])
		return false
	_persecucion_cd = float(datos.get("persecucion_enfriamiento", 6.0)) + float(cola["duracion_max"])
	cambiar_estado(&"cola")
	mision.anotar_pilotaje(pilotaje.nivel, &"colas_rail")
	return true


## Punto de la cola en el raíl: detrás de la nave a la distancia de cola, un poco por encima.
func _objetivo_cola_rail(j: Nave) -> Vector3:
	var cola: Dictionary = DatosOvershoot.COLA_RAIL
	var atras: Vector3 = j.carril.global_basis.z if j.carril != null else -j.frente()
	return j.global_position + atras * float(cola["distancia"]) + Vector3.UP * float(cola["alto"])


## Velocidad (factor sobre la suya) para mantener la cola: la del carril más un cierre proporcional a lo que le falta.
func _factor_cola_rail() -> float:
	var j: Nave = jugador()
	if j == null or j.carril == null:
		return 1.0
	var cola: Dictionary = DatosOvershoot.COLA_RAIL
	var frente: Vector3 = -j.carril.global_basis.z
	var falta: float = (_objetivo_cola_rail(j) - global_position).dot(frente)
	var cierre: float = clampf(falta * float(cola["ganancia"]), float(cola["cierre_min"]), float(cola["cierre_max"]))
	var deseada: float = maxf(j.velocidad_mundo.dot(frente) + cierre, 5.0)
	return deseada / maxf(float(datos["velocidad"]), 1.0)


func _objetivo_persecucion(j: Nave) -> Vector3:
	var dist_cola: float = float(datos.get("persecucion_distancia", 78.0))
	var deseado_cola: Vector3 = j.global_position - j.frente() * dist_cola + Vector3.UP * 4.0
	var retraso: float = maxf(float(datos.get("persecucion_retraso", 0.30)), 0.05)
	var peso: float = clampf((1.0 / DatosEnemigos.IA_HZ) / retraso, 0.05, 1.0)
	_cola_objetivo = _cola_objetivo.lerp(deseado_cola, peso)
	# Apunta por delante de la cola según la velocidad del jugador: sin esto el caza oscila (cabeceo) alrededor
	# de un punto que se mueve a su misma velocidad y nunca termina de fijar.
	return _cola_objetivo + j.velocidad_mundo * float(datos.get("persecucion_anticipo", 1.1))


func _lanzar_misil_persecucion(j: Nave) -> void:
	if mision == null:
		return
	var factor_vel: float = Juego.factor(&"misil_vel_factor")
	var vel_salida: float = float(datos.get("misil_velocidad", 70.0)) * factor_vel
	var datos_misil: Dictionary = {
		"dano": float(datos.get("misil_dano", 10.0)) * Juego.factor(&"dano"),
		# Sale despacio (se ve venir) y acelera hasta superar con margen a la nave base (52 m/s) sin alcanzar el turbo.
		"velocidad": vel_salida,
		"aceleracion": float(datos.get("misil_aceleracion", 0.0)) * factor_vel,
		"velocidad_max": maxf(vel_salida, float(datos.get("misil_velocidad_max", 0.0)) * factor_vel),
		"giro": float(datos.get("misil_giro", 1.1)) * Juego.factor(&"misil_giro_factor"),
		"vida": float(datos.get("misil_vida", 5.8)),
		"proximidad": float(datos.get("misil_proximidad", 3.8)),
	}
	mision.misiles_enemigos.lanzar(global_position + direccion * 4.0, direccion, j, datos_misil, self)
	Sonido.efecto(&"misil_enemigo", global_position)


## v1.1: el novato no se atreve a seguir al jugador por el paso estrecho: rompe hacia arriba, pierde la fijación y tarda
## más en volver a perseguir.
func dudar(j: Nave) -> void:
	_terminar_persecucion(j.global_position - global_position)
	_persecucion_cd *= DatosPilotaje.DUDA_ENFRIAMIENTO
	_huida = (_huida + Vector3.UP * 0.9).normalized()


func _terminar_persecucion(hacia: Vector3) -> void:
	pilotaje.terminar()
	fijando_jugador = 0.0
	_persecucion_cd = float(datos.get("persecucion_enfriamiento", 6.0))
	_romper(hacia)


## v1.2 · OVERSHOOT: si se pasa por delante pierde la fijación, deja la persecución o la ráfaga y, al acabar la pasada,
## sigue huyendo hacia delante antes de volver a atacar.
func al_sobrepaso(pasa: bool) -> void:
	if not pasa:
		return
	fijando_jugador = 0.0
	_disparos_restantes = 0
	if estado == &"perseguir":
		pilotaje.terminar()
		_persecucion_cd = float(datos.get("persecucion_enfriamiento", 6.0))
	_huida = direccion
	_deseada = direccion
	cambiar_estado(&"huir")


## v1.4 · SIGILO: la presa de una cacería huye, no busca (no pierde el rastro).
func rastro_firme() -> bool:
	return presa != null or super()


## Persiguiendo va pegado a la cola: aguanta más sin verla antes de perderla (meterse por un paso estrecho sigue siendo la
## forma de que se estrelle; para despistarlo hay que cortar la línea más rato).
func puede_perder_rastro() -> bool:
	if estado == &"perseguir" and sin_ver < DatosSigilo.PERDER_PERSIGUIENDO:
		return false
	return super()


## Al perder el rastro suelta la fijación y la persecución; al recuperarlo tarda un momento en volver a atacar.
func al_perder_rastro() -> void:
	fijando_jugador = 0.0
	_disparos_restantes = 0
	if estado == &"perseguir":
		pilotaje.terminar()
		_persecucion_cd = float(datos.get("persecucion_enfriamiento", 6.0))
	if estado != &"entrar":
		cambiar_estado(&"atacar")


func al_recuperar_rastro() -> void:
	_enfriamiento = maxf(_enfriamiento, DatosSigilo.REACCION)
	_deseada = direccion


## Rumbo deseado (lo fija la IA de presa; el movimiento y la evitación de paredes siguen siendo los del caza).
func fijar_rumbo(deseada: Vector3) -> void:
	_deseada = deseada


## Reacciona a los misiles del jugador que apuntan a este caza (bengalas o quiebre evasivo). `prob_forzada` >= 0 sustituye
## la probabilidad por dificultad (la presa usa la de su nivel).
func reaccionar_misiles(prob_forzada: float = -1.0) -> void:
	if not bool(datos.get("usa_bengalas", false)) or mision == null or mision.misiles_jugador == null:
		return
	if _misiles_vistos.size() > 16:
		_misiles_vistos = _misiles_vistos.slice(_misiles_vistos.size() - 8)
	var alcance_b: float = float(datos.get("bengala_alcance", 140.0))
	var prob: float = Juego.factor(&"bengala_enemiga_prob") if prob_forzada < 0.0 else prob_forzada
	for cohete: Misil in mision.misiles_jugador.misiles:
		if not cohete.activo or cohete.perdido or cohete.objetivo != self:
			continue
		if cohete.global_position.distance_to(global_position) > alcance_b:
			continue
		# id del lanzamiento, no del nodo: los misiles del pool se reutilizan.
		var iid: int = cohete.id_lanzamiento
		if iid in _misiles_vistos:
			continue
		_misiles_vistos.append(iid)
		if Juego.rng.randf() <= prob:
			if _bengala_cd <= 0.0:
				soltar_bengalas()
			else:
				_iniciar_evasion_misil()
			return


func soltar_bengalas() -> bool:
	if mision == null or mision.bengalas == null or not vivo() or _bengala_cd > 0.0:
		return false
	_bengala_cd = float(datos.get("bengala_recarga", 8.0))
	bengalas_soltadas += 1
	mision.bengalas.soltar(global_position, global_basis, velocidad_mundo, Capas.BANDO_ENEMIGO, self,
		int(DatosEnemigos.CAZA_IA["bengalas_salva"]))
	return true


func _iniciar_evasion_misil() -> void:
	if self is EnemigoEspectro:
		(self as EnemigoEspectro).barrel_roll()
		return
	_evasion_roll_t = float(DatosEnemigos.CAZA_IA["evasion_duracion"])
	if salud != null:
		salud.esquiva = maxf(salud.esquiva, float(DatosEnemigos.CAZA_IA["evasion_esquiva"]))
	var lado: Vector3 = direccion.cross(Vector3.UP)
	if lado.length_squared() < 0.01:
		lado = Vector3.RIGHT
	_evasion_roll_dir = lado.normalized() * (1.0 if Juego.rng.randf() < 0.5 else -1.0)
	Sonido.efecto(&"esquiva_enemigo", global_position)


func _romper(hacia: Vector3) -> void:
	fijando_jugador = 0.0
	var lado: Vector3 = hacia.cross(Vector3.UP)
	if lado.length_squared() < 0.01:
		lado = Vector3.RIGHT
	var signo: float = 1.0 if Juego.rng.randf() < 0.5 else -1.0
	_huida = (-hacia.normalized() * 0.4 + lado.normalized() * signo + Vector3.UP * Juego.rng.randf_range(-0.4, 0.4)).normalized()
	cambiar_estado(&"huir")


func mover(delta: float) -> void:
	_enfriamiento -= delta
	_persecucion_cd = maxf(0.0, _persecucion_cd - delta)
	_bengala_cd = maxf(0.0, _bengala_cd - delta)
	var j: Nave = jugador()
	pilotaje.avanzar(delta, estado == &"perseguir")
	if estado == &"perseguir":
		if j != null:
			var desde_j: Vector3 = (global_position - j.global_position).normalized()
			var hacia_j: Vector3 = (j.global_position - global_position).normalized()
			var dist_j: float = global_position.distance_to(j.global_position)
			var cono_cos: float = cos(float(datos.get("persecucion_cono", 0.65)))
			var en_cola: bool = j.frente().dot(desde_j) < float(DatosEnemigos.CAZA_IA["detras_dot"]) and direccion.dot(hacia_j) >= cono_cos and dist_j <= float(datos.get("persecucion_alcance", 240.0))
			if en_cola and pilotaje.puede_fijar():
				var t_fijar: float = maxf(float(datos.get("persecucion_tiempo_fijar", 2.2)) * Juego.factor(&"fijacion_enemiga_factor"), 0.2)
				fijando_jugador = minf(1.0, fijando_jugador + delta / t_fijar)
			else:
				fijando_jugador = maxf(0.0, fijando_jugador - delta * float(datos.get("persecucion_perdida_fijar", 0.25)))
		else:
			fijando_jugador = 0.0
	else:
		fijando_jugador = 0.0
	if _evasion_roll_t > 0.0:
		_evasion_roll_t = maxf(0.0, _evasion_roll_t - delta)
		if presa != null:
			_avanzar(_evasion_roll_dir * float(DatosEnemigos.CAZA_IA["evasion_velocidad"]) * delta)
		else:
			global_position += _evasion_roll_dir * float(DatosEnemigos.CAZA_IA["evasion_velocidad"]) * delta
		if not (self is EnemigoEspectro) and modelo != null:
			var dur_roll: float = float(DatosEnemigos.CAZA_IA["evasion_duracion"])
			var ang_roll: float = (1.0 - _evasion_roll_t / dur_roll) * TAU if _evasion_roll_t > 0.0 else 0.0
			modelo.basis = Basis(Vector3.FORWARD, ang_roll)
	if estado == &"rafaga":
		_proximo_disparo -= delta
		if _proximo_disparo <= 0.0 and _disparos_restantes > 0 and j != null:
			disparar_a(j, float(datos["velocidad_bala"]), float(datos["dano"]), float(datos["dispersion"]))
			_disparos_restantes -= 1
			_proximo_disparo = float(datos["intervalo_rafaga"])
		if _disparos_restantes <= 0 or j == null:
			if j != null:
				al_terminar_rafaga(j)
			_enfriamiento = float(datos["enfriamiento"]) / Juego.factor(&"cadencia")
			_romper(j.global_position - global_position if j != null else direccion)
	var tasa_giro: float = float(datos.get("persecucion_giro", datos["giro"])) if estado == &"perseguir" or estado == &"cola" \
		else float(datos["giro"])
	var factor_presa: float = 1.0
	if estado == &"cola":
		factor_presa = _factor_cola_rail()
	if presa != null:
		tasa_giro *= presa.factor_giro()
		factor_presa = presa.factor_velocidad()
	direccion = Util3D.girar_hacia(direccion, _deseada, tasa_giro * delta)
	_avanzar(direccion * float(datos["velocidad"]) * pilotaje.factor_velocidad() * factor_presa * delta)
	if _muerto:
		return
	global_basis = Util3D.mirando(direccion)


## v1.1: avanza sin atravesar geometría (solo en vuelo libre: en el raíl los enemigos siguen como siempre). Persiguiendo
## se comprueba el casco entero (esfera); si no, un rayo por delante. Al tocar: se estrella (según su nivel) o roza, se
## desvía y pierde parte de la fijación.
func _avanzar(paso: Vector3) -> void:
	if mision == null or not mision.en_libre() or not is_inside_tree() or paso.length_squared() < 0.000001:
		global_position += paso
		return
	var espacio: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var radio_casco: float = float(datos["radio"]) * DatosPilotaje.CASCO
	var punto: Vector3 = Vector3.INF
	var normal: Vector3 = Vector3.ZERO
	if pilotaje.en_caza():
		if _casco == null:
			_casco = PhysicsShapeQueryParameters3D.new()
			var esfera: SphereShape3D = SphereShape3D.new()
			esfera.radius = radio_casco
			_casco.shape = esfera
			# v1.5 (revisión Codex): también el casco de los jefes (antes la esfera solo veía el mundo y un caza podía
			# meter el ala por el borde del jefe aunque su línea central pasara por fuera).
			_casco.collision_mask = Capas.OBSTACULOS
		_casco.transform = Transform3D(Basis.IDENTITY, global_position + paso)
		var info: Dictionary = espacio.get_rest_info(_casco)
		if not info.is_empty():
			punto = info["point"]
			normal = info["normal"]
	if punto == Vector3.INF:
		_consulta.from = global_position
		_consulta.to = global_position + paso + paso.normalized() * radio_casco
		var choque: Dictionary = espacio.intersect_ray(_consulta)
		if not choque.is_empty():
			punto = choque["position"]
			normal = choque["normal"]
	if punto == Vector3.INF:
		global_position += paso
		return
	if pilotaje.se_estrella(self):
		estrellarse(punto, normal)
		return
	pilotaje.rozar(self, punto, normal)
	fijando_jugador = maxf(0.0, fijando_jugador - float(DatosPilotaje.ROCE["perdida_fijar"]))
	var desviada: Vector3 = direccion.slide(normal) + normal * float(DatosPilotaje.ROCE["rebote"])
	if desviada.length_squared() > 0.0001:
		direccion = desviada.normalized()
		_deseada = direccion
	global_position += paso.slide(normal) + normal * 0.5


## Punto al que apunta mientras ataca (por defecto, por delante del jugador).
func objetivo_ataque(j: Nave) -> Vector3:
	return j.global_position + j.velocidad_mundo * 0.6


## Gancho al acabar la ráfaga (el Espectro suelta su misil).
func al_terminar_rafaga(_j: Nave) -> void:
	pass
