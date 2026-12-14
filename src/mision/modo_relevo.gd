class_name ModoRelevo
extends Node
## Director en vuelo del modo Relevo (2 jugadores por turnos):
## aplica el escalado rápido de dificultad sobre la nave del jugador y los enemigos,
## gestiona los 4 tipos de misión corta (sobrevivir, destruir, llegar al punto, jefe corto)
## y cierra el turno en cuanto el jugador completa el reto, muere o se agota el tiempo.

var mision: Mision = null
var reto: Dictionary = {}
var jugador_indice: int = 0
var jugador_nombre: String = "Jugador 1"
var ronda: int = 1
var rondas_total: int = DatosRelevo.RONDAS_DEFECTO

var tipo: StringName = &"sobrevivir"
var nivel: int = 1
var restante: float = 40.0
var derribos_turno: int = 0
var meta_destruir: int = 6
var punto_objetivo: Vector3 = Vector3.ZERO
var radio_punto: float = 40.0
var baliza_nodo: MeshInstance3D = null
var jefe_actual: Jefe = null
var motivo_fin: StringName = &""

var _escalado: Dictionary = {}
var _filtro_previo: Callable = Callable()
var _jefe_vivo: bool = false
var _reloj_oleada: float = 0.0
var _terminando: bool = false


func configurar(duenia: Mision, info: Dictionary) -> void:
	mision = duenia
	if info.is_empty():
		var rng_def: RandomNumberGenerator = RandomNumberGenerator.new()
		rng_def.seed = maxi(1, duenia.semilla)
		reto = DatosRelevo.generar_mision(1, 0, rng_def)
		jugador_indice = 0
		jugador_nombre = tr("RELEVO_J1_DEFECTO")
		ronda = 1
		rondas_total = DatosRelevo.RONDAS_DEFECTO
	else:
		reto = (info.get("reto", {}) as Dictionary).duplicate(true)
		jugador_indice = clampi(int(info.get("jugador_indice", 0)), 0, 1)
		jugador_nombre = String(info.get("jugador_nombre", tr("RELEVO_J1_DEFECTO")))
		ronda = maxi(1, int(info.get("ronda", 1)))
		rondas_total = maxi(1, int(info.get("rondas_total", DatosRelevo.RONDAS_DEFECTO)))
	tipo = StringName(reto.get("tipo", &"sobrevivir"))
	nivel = maxi(1, int(reto.get("nivel", 1)))
	_escalado = (reto.get("escalado", DatosRelevo.escalado(nivel)) as Dictionary).duplicate(true)


func _ready() -> void:
	if mision == null or mision.nave == null:
		return
	_aplicar_escalado_jugador()
	if not Eventos.enemigo_destruido.is_connected(_al_enemigo_destruido):
		Eventos.enemigo_destruido.connect(_al_enemigo_destruido)
	_iniciar_reto()


func _exit_tree() -> void:
	if Eventos.enemigo_destruido.is_connected(_al_enemigo_destruido):
		Eventos.enemigo_destruido.disconnect(_al_enemigo_destruido)


func _aplicar_escalado_jugador() -> void:
	var salud: Salud = mision.nave.salud
	if salud == null:
		return
	salud.vida_max = maxf(10.0, salud.vida_max * float(_escalado["vida_jugador"]))
	salud.vida = salud.vida_max
	salud.escudo_max = maxf(0.0, salud.escudo_max * float(_escalado["escudo_jugador"]))
	salud.escudo = salud.escudo_max
	salud.escudo_espera *= float(_escalado["escudo_espera_factor"])
	_filtro_previo = salud.filtro
	salud.filtro = _filtro_dano
	salud.cambio.emit(salud.vida, salud.escudo)


func _filtro_dano(golpe: Golpe, dano: float) -> float:
	var salida: float = dano
	if _filtro_previo.is_valid():
		salida = float(_filtro_previo.call(golpe, salida))
	if golpe != null and golpe.bando == Capas.BANDO_ENEMIGO:
		return salida * float(_escalado["dano_enemigo"])
	return salida


func _iniciar_reto() -> void:
	var arena: TramoArena = mision.tramo_actual as TramoArena
	restante = float(reto.get("tiempo_limite", 45.0))
	match tipo:
		&"sobrevivir":
			_reloj_oleada = float(reto.get("intervalo_oleada", 8.0))
			_lanzar_oleada(arena)
			Sonido.efecto(&"checkpoint", mision.nave.global_position)
		&"destruir":
			meta_destruir = maxi(1, int(reto.get("meta", 6)))
			_reloj_oleada = float(reto.get("intervalo_oleada", 7.5))
			_lanzar_oleada(arena)
			Sonido.efecto(&"checkpoint", mision.nave.global_position)
		&"punto":
			radio_punto = float(reto.get("radio_meta", 40.0))
			punto_objetivo = _elegir_punto_extraccion(arena)
			_crear_baliza_punto(punto_objetivo, radio_punto)
			_lanzar_oleada(arena)
			Sonido.efecto(&"checkpoint", mision.nave.global_position)
		&"jefe":
			var jefe_id: StringName = StringName(reto.get("jefe_id", &"j1"))
			if arena != null:
				_crear_jefe_corto(arena, jefe_id)
				_lanzar_oleada(arena)
			Sonido.efecto(&"jefe_aviso", mision.nave.global_position)
	Copiloto.avisar(&"linea", {"clave": DatosCopiloto.CONTACTOS, "categoria": &"contactos"})


func _elegir_punto_extraccion(arena: TramoArena) -> Vector3:
	var origen: Vector3 = mision.nave.global_position
	var centro: Vector3 = arena.centro if arena != null else origen
	var dist: float = float(reto.get("distancia", 440.0))
	var frente: Vector3 = mision.nave.frente()
	for intento: int in range(16):
		var ang_h: float = Juego.rng.randf_range(-0.9, 0.9)
		var ang_v: float = Juego.rng.randf_range(-0.28, 0.28)
		var dir: Vector3 = frente.rotated(Vector3.UP, ang_h).rotated(mision.nave.global_basis.x, ang_v).normalized()
		var candidato: Vector3 = origen + dir * dist
		if arena != null and arena.limites != null:
			if arena.limites.fraccion(candidato) >= arena.limites.aviso:
				candidato = centro + (candidato - centro).limit_length(arena.limites.radio * 0.72)
		if mision.campo == null or not mision.campo.ocupado(candidato, radio_punto * 0.6):
			return candidato
	return centro + Vector3(0.0, 40.0, 0.0)


func _crear_baliza_punto(donde: Vector3, radio: float) -> void:
	var anillo: TorusMesh = TorusMesh.new()
	anillo.inner_radius = maxf(4.0, radio - 3.5)
	anillo.outer_radius = radio
	baliza_nodo = MeshInstance3D.new()
	baliza_nodo.name = "BalizaExtraccion"
	baliza_nodo.mesh = anillo
	baliza_nodo.material_override = Materiales.obtener(&"acento_jugador")
	baliza_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(baliza_nodo)
	var dir_nave: Vector3 = (donde - mision.nave.global_position).normalized()
	if dir_nave.length_squared() < 0.01:
		dir_nave = Vector3.FORWARD
	baliza_nodo.global_transform = Transform3D(Util3D.mirando(dir_nave) * Basis(Vector3.RIGHT, PI * 0.5), donde)
	Efectos.registrar_portal(baliza_nodo)


func _crear_jefe_corto(arena: TramoArena, jefe_id: StringName) -> void:
	jefe_actual = arena.crear_jefe_extra(jefe_id)
	_jefe_vivo = true
	var factor_j: float = float(_escalado.get("jefe_vida_factor", 0.4))
	var total_vida: float = 0.0
	for parte: ParteJefe in jefe_actual.partes:
		if not is_instance_valid(parte) or parte.salud == null:
			continue
		parte.salud.vida_max = maxf(30.0, parte.salud.vida_max * factor_j)
		parte.salud.vida = parte.salud.vida_max
		total_vida += parte.salud.vida_max
	jefe_actual.vida_max = maxf(1.0, total_vida)
	jefe_actual.derrotado.connect(func(j: Jefe) -> void:
		_jefe_vivo = false
		mision.registrar_derrotado(j.id))


func _lanzar_oleada(arena: TramoArena) -> void:
	if arena == null:
		return
	var vivos_actuales: int = mision.enemigos.size()
	if vivos_actuales >= DatosRelevo.MAX_ENEMIGOS_ACTIVOS:
		return
	var grupos: Array[Dictionary] = DatosRelevo.grupos_oleada(nivel, tipo, Juego.rng)
	if grupos.is_empty():
		return
	for enemigo: Enemigo in arena.aparecer_grupos(grupos):
		_escalar_enemigo(enemigo)


func _escalar_enemigo(enemigo: Enemigo) -> void:
	if not is_instance_valid(enemigo):
		return
	enemigo.datos = enemigo.datos.duplicate(true)
	var f_vel: float = float(_escalado.get("velocidad_enemigo", 1.0))
	var f_cad: float = float(_escalado.get("cadencia_enemigo", 1.0))
	var f_vida: float = float(_escalado.get("vida_enemigo", 1.0))
	if enemigo.datos.has("velocidad"):
		enemigo.datos["velocidad"] = float(enemigo.datos["velocidad"]) * f_vel
	if enemigo.datos.has("velocidad_carga"):
		enemigo.datos["velocidad_carga"] = float(enemigo.datos["velocidad_carga"]) * f_vel
	if enemigo.datos.has("velocidad_bala"):
		enemigo.datos["velocidad_bala"] = float(enemigo.datos["velocidad_bala"]) * clampf(1.0 + (f_vel - 1.0) * 0.5, 1.0, 1.45)
	if enemigo.datos.has("enfriamiento"):
		enemigo.datos["enfriamiento"] = maxf(0.45, float(enemigo.datos["enfriamiento"]) / f_cad)
	if enemigo.datos.has("aviso"):
		enemigo.datos["aviso"] = maxf(float(DatosRelevo.ESCALADO_LIMITES["aviso_min"]), float(enemigo.datos["aviso"]) / clampf(1.0 + (f_cad - 1.0) * 0.4, 1.0, 1.35))
	if enemigo.salud != null:
		enemigo.salud.vida_max *= f_vida
		enemigo.salud.vida = enemigo.salud.vida_max
		enemigo.salud.escudo_max *= f_vida
		enemigo.salud.escudo = enemigo.salud.escudo_max


func _al_enemigo_destruido(enemigo: Node3D, por_jugador: bool) -> void:
	if not por_jugador or mision == null or mision.finalizada or _terminando:
		return
	if enemigo is Enemigo:
		var e: Enemigo = enemigo as Enemigo
		if e.mision == mision and int(e.datos.get("puntaje", 0)) > 0:
			derribos_turno += 1


func _physics_process(delta: float) -> void:
	if mision == null or mision.finalizada or _terminando:
		return
	if mision.nave == null or not mision.nave.activa:
		return
	if baliza_nodo != null and is_instance_valid(baliza_nodo):
		baliza_nodo.rotate_object_local(Vector3.UP, delta * 1.4)

	restante = maxf(0.0, restante - delta)
	var arena: TramoArena = mision.tramo_actual as TramoArena
	var vivos: int = arena.vivos_de_oleada() if arena != null else 0

	match tipo:
		&"sobrevivir":
			if restante <= 0.0:
				_ganar_turno()
				return
			_reloj_oleada -= delta
			if _reloj_oleada <= 0.0 or vivos == 0:
				_reloj_oleada = float(reto.get("intervalo_oleada", 8.0))
				_lanzar_oleada(arena)
		&"destruir":
			if derribos_turno >= meta_destruir:
				_ganar_turno()
				return
			if restante <= 0.0:
				_perder_por_tiempo()
				return
			_reloj_oleada -= delta
			if _reloj_oleada <= 0.0 or vivos < int(reto.get("min_vivos", 3)):
				_reloj_oleada = float(reto.get("intervalo_oleada", 7.5))
				_lanzar_oleada(arena)
		&"punto":
			if mision.nave.global_position.distance_to(punto_objetivo) <= radio_punto:
				_ganar_turno()
				return
			if restante <= 0.0:
				_perder_por_tiempo()
				return
		&"jefe":
			if not _jefe_vivo:
				_ganar_turno()
				return
			if restante <= 0.0:
				_perder_por_tiempo()
				return


func _ganar_turno() -> void:
	if _terminando or mision == null or mision.finalizada:
		return
	_terminando = true
	motivo_fin = &"completada"
	Sonido.efecto(&"medalla_oro", mision.nave.global_position)
	Efectos.destello_pantalla(Paleta.VERDE_VITAL, 0.14, 0.25)
	Copiloto.avisar(&"linea", {"clave": DatosCopiloto.OBJETIVO, "categoria": &"objetivo"})
	mision._terminar(true)


func _perder_por_tiempo() -> void:
	if _terminando or mision == null or mision.finalizada:
		return
	_terminando = true
	motivo_fin = &"tiempo"
	mision._terminar(false)


func texto_hud() -> String:
	var segs: int = maxi(0, ceili(restante))
	match tipo:
		&"sobrevivir":
			return tr("RELEVO_OBJ_SOBREVIVIR") % segs
		&"destruir":
			return tr("RELEVO_OBJ_DESTRUIR") % [mini(derribos_turno, meta_destruir), meta_destruir, segs]
		&"punto":
			var dist: int = roundi(mision.nave.global_position.distance_to(punto_objetivo)) if mision != null and mision.nave != null else 0
			return tr("RELEVO_OBJ_PUNTO") % [dist, segs]
		&"jefe":
			var nombre_j: String = tr(String(jefe_actual.datos["nombre"])) if jefe_actual != null and is_instance_valid(jefe_actual) else tr("RELEVO_TIPO_JEFE")
			return tr("RELEVO_OBJ_JEFE") % [nombre_j, segs]
	return ""


func destino_hud() -> Dictionary:
	if tipo != &"punto" or _terminando:
		return {}
	return {
		"tipo": &"portal",
		"pos": punto_objetivo,
		"texto": "RELEVO_PUNTO_EXTRACCION",
	}


func resumen() -> Dictionary:
	var motivo: StringName = motivo_fin if motivo_fin != &"" else (&"derribo" if not mision.completada else &"completada")
	return {
		"relevo_nivel": nivel,
		"relevo_tipo": String(tipo),
		"relevo_motivo": String(motivo),
		"relevo_restante": snappedf(restante, 0.1),
		"relevo_jugador": jugador_indice,
		"relevo_ronda": ronda,
	}
