class_name Enemigo
extends CharacterBody3D
## Base de los enemigos: Salud, malla gris con acento, máquina de estados simple que decide a IA_HZ (escalonada)
## y se mueve por tick. Todo ataque pasa por un estado de AVISO visible (destello) de al menos 0,4 s.
## Se mueve de forma cinemática (no choca con el mundo; evita rocas con un rayo a 10-15 Hz).

signal destruido(enemigo: Enemigo, por_jugador: bool)

var tipo: StringName = &""
var datos: Dictionary = {}
var salud: Salud
var mision: Mision = null
## Índice del tramo de la misión que lo hizo aparecer.
var tramo: int = 0
## Estados de la IA (cerebro.gd). `estado` y `tiempo_estado` son atajos de lectura para los tipos.
var cerebro: Cerebro = Cerebro.new()
var estado: StringName:
	get:
		return cerebro.estado
var tiempo_estado: float:
	get:
		return cerebro.tiempo
var velocidad_mundo: Vector3 = Vector3.ZERO
var direccion: Vector3 = Vector3.FORWARD
var modelo: Node3D
var _reloj_ia: float = 0.0
var _consulta: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
var _muerto: bool = false
var _destello: float = 0.0
## Portador Égida que lo cubre con su escudo frontal (null = ninguno).
var protector: Enemigo = null
## Segundos que le quedan aturdido por una Bomba EMP: ni piensa ni se mueve (el aviso en curso queda congelado).
var aturdido: float = 0.0
## v1.1: se estrelló contra el terreno persiguiendo al jugador (derribo con bono MANIOBRA).
var estrellado: bool = false
## v1.2 · OVERSHOOT: guion de la pasada mientras el jugador lo hace pasarse (src/enemigos/sobrepaso.gd); null = su IA.
var sobrepaso: Sobrepaso = null
## v1.4 · SIGILO (DatosSigilo): segundos sin línea de visión con la nave, si perdió su rastro, el último punto donde la vio
## y el guion de búsqueda mientras tanto (src/enemigos/busqueda.gd); null = su IA.
var sin_ver: float = 0.0
var rastro_perdido: bool = false
var ultima_vista: Vector3 = Vector3.INF
var busqueda: Busqueda = null


func configurar(id: StringName, duenia: Mision, numero: int) -> void:
	tipo = id
	datos = DatosEnemigos.tipo(id)
	mision = duenia
	# IA escalonada: cada enemigo decide en un instante distinto del ciclo.
	_reloj_ia = fposmod(float(numero) * 0.37, 1.0) / DatosEnemigos.IA_HZ


func _ready() -> void:
	collision_layer = Capas.ENEMIGOS
	collision_mask = 0
	var forma: SphereShape3D = SphereShape3D.new()
	forma.radius = float(datos["radio"])
	var colision: CollisionShape3D = CollisionShape3D.new()
	colision.shape = forma
	add_child(colision)
	salud = Salud.new()
	salud.name = "Salud"
	add_child(salud)
	salud.configurar(float(datos["vida"]) * Juego.factor(&"vida"), float(datos.get("escudo", 0.0)) * Juego.factor(&"vida"),
		float(datos.get("escudo_espera", 3.0)), float(datos.get("escudo_recarga", 20.0)))
	salud.filtro = filtrar_golpe
	salud.muerte.connect(_al_morir)
	salud.golpeado.connect(func(g: Golpe, d: float) -> void: Efectos.golpe_enemigo(self, g, d))
	modelo = Modelos.visual(id_visual())
	add_child(modelo)
	DanoVisible.vigilar(self)
	# v1.5: también esquivan el casco de los jefes (antes lo cruzaban).
	_consulta.collision_mask = Capas.OBSTACULOS
	al_iniciar()
	Efectos.registrar_enemigo(self)


func vivo() -> bool:
	return not _muerto and salud != null and salud.viva()


## ¿Vale la pena dispararle? (las partes de jefe protegidas no).
func atacable() -> bool:
	return vivo()


func en_aviso() -> bool:
	return estado == &"aviso"


## Entra en el estado de aviso (destello visible) y pide su sonido (no-op en headless).
func avisar_ataque(id_sonido: StringName) -> void:
	cambiar_estado(&"aviso")
	Sonido.efecto(id_sonido, global_position)
	Efectos.aviso_enemigo(self)


## Id del visual en Modelos (las partes de jefe lo cambian).
func id_visual() -> StringName:
	return tipo


## Daño que pasa de un golpe (Salud.filtro). Si un Portador lo protege, su escudo frontal lo puede absorber.
func filtrar_golpe(golpe: Golpe, dano: float) -> float:
	if protector != null and is_instance_valid(protector) and protector.vivo():
		return protector.absorber(golpe, dano, self)
	return dano


## Escudo que absorbe golpes (solo el Portador lo implementa): devuelve el daño que pasa.
func absorber(_golpe: Golpe, dano: float, _protegido: Enemigo) -> float:
	return dano


## ¿Un disparo desde `desde` choca con un escudo frontal? (el bot busca otro ángulo o blanco).
func blindado_desde(desde: Vector3) -> bool:
	if protector != null and is_instance_valid(protector) and protector.vivo():
		return protector.cubre(desde, self)
	return false


func cubre(_desde: Vector3, _protegido: Enemigo) -> bool:
	return false


## Factor de preferencia del bot (menor = más urgente).
func prioridad_bot() -> float:
	return 1.0


func jugador() -> Nave:
	if mision == null or mision.nave == null or not mision.nave.activa or rastro_perdido:
		return null
	return mision.nave


## v1.4 · SIGILO: ¿este enemigo no pierde nunca el rastro? (jefes, VESPER, minas, proyectiles interceptables...).
func rastro_firme() -> bool:
	return tipo in DatosSigilo.FIRMES


## ¿Cuenta para el estado de sigilo del HUD? (los proyectiles interceptables y las minas no "detectan").
func cuenta_sigilo() -> bool:
	return true


## ¿Puede perder el rastro AHORA? No en mitad de un ataque avisado (el aviso, la carga o la ráfaga terminan como siempre).
func puede_perder_rastro() -> bool:
	return estado != &"aviso" and estado != &"carga" and estado != &"rafaga"


## El detector (Sigilo) informa de si este enemigo tiene línea de visión con la nave (`donde`), cada `dt` s.
func sigilo_revisar(ve: bool, dt: float, donde: Vector3) -> void:
	if ve:
		sin_ver = 0.0
		ultima_vista = donde
		if rastro_perdido:
			recuperar_rastro()
		return
	sin_ver += dt
	if not rastro_perdido and sin_ver >= DatosSigilo.PERDER_T and puede_perder_rastro():
		if ultima_vista == Vector3.INF:
			# Nunca la vio: va a buscar a la zona de la nave (la radio de su bando le da la posición aproximada). Es a
			# propósito: buscar desde su sitio dejaba las zonas llenas de enemigos quietos y alargaba cada zona 4-5 min.
			ultima_vista = donde
		perder_rastro()


## Pierde el rastro: deja de apuntar (`jugador()` da null) y sale a buscar por el último punto donde la vio (o vigila).
func perder_rastro() -> void:
	if rastro_perdido or _muerto:
		return
	rastro_perdido = true
	busqueda = Busqueda.new(self, ultima_vista, tipo in DatosSigilo.BUSCADORES)
	al_perder_rastro()


func recuperar_rastro() -> void:
	sin_ver = 0.0
	if not rastro_perdido:
		return
	rastro_perdido = false
	busqueda = null
	al_recuperar_rastro()


func cambiar_estado(nuevo: StringName) -> void:
	cerebro.cambiar(nuevo)


func _physics_process(delta: float) -> void:
	if _muerto:
		return
	if aturdido > 0.0:
		aturdido = maxf(0.0, aturdido - delta)
		velocidad_mundo = Vector3.ZERO
		return
	if sobrepaso != null:
		var antes_guion: Vector3 = global_position
		if sobrepaso.paso(self, delta):
			velocidad_mundo = (global_position - antes_guion) / maxf(delta, 0.0001)
			return
		sobrepaso = null
	if busqueda != null:
		# v1.4 · SIGILO: perdió el rastro de la nave: busca (o vigila) en vez de seguir su IA.
		var antes_busqueda: Vector3 = global_position
		busqueda.paso(self, delta)
		velocidad_mundo = (global_position - antes_busqueda) / maxf(delta, 0.0001)
		_destello = maxf(0.0, _destello - delta)
		Modelos.destello(modelo, _destello > 0.0)
		return
	cerebro.avanzar(delta)
	_reloj_ia -= delta
	if _reloj_ia <= 0.0:
		_reloj_ia += 1.0 / DatosEnemigos.IA_HZ
		decidir()
	var antes: Vector3 = global_position
	mover(delta)
	velocidad_mundo = (global_position - antes) / maxf(delta, 0.0001)
	# Aviso: el acento parpadea en naranja brillante; al recibir daño, destello breve.
	_destello = maxf(0.0, _destello - delta)
	var parpadeo: bool = en_aviso() and fposmod(tiempo_estado, 0.16) < 0.09
	Modelos.destello(modelo, parpadeo or _destello > 0.0)


## Bomba EMP: deja al enemigo quieto y sin atacar `segundos` s.
func aturdir(segundos: float) -> void:
	aturdido = maxf(aturdido, segundos)


## Rayo corto hacia delante: si hay roca, devuelve la normal para desviarse (o Vector3.ZERO).
func evasion(dir: Vector3) -> Vector3:
	if not is_inside_tree() or dir.length_squared() < 0.0001:
		return Vector3.ZERO
	_consulta.from = global_position
	_consulta.to = global_position + dir.normalized() * DatosEnemigos.EVASION_DISTANCIA
	var choque: Dictionary = get_world_3d().direct_space_state.intersect_ray(_consulta)
	if choque.is_empty():
		return Vector3.ZERO
	return choque["normal"]


## Sonda de `alcance` m en la dirección `dir`: normal del obstáculo o Vector3.ZERO.
func sondear(dir: Vector3, alcance: float) -> Vector3:
	if not is_inside_tree() or dir.length_squared() < 0.0001:
		return Vector3.ZERO
	_consulta.from = global_position
	_consulta.to = global_position + dir.normalized() * alcance
	var choque: Dictionary = get_world_3d().direct_space_state.intersect_ray(_consulta)
	if choque.is_empty():
		return Vector3.ZERO
	return choque["normal"]


## Nivel de pilotaje (DatosPilotaje): novato | medio | as, o &"" si este tipo no persigue.
func nivel_pilotaje() -> StringName:
	return DatosPilotaje.nivel_de(tipo)


## v1.1: se estrella contra el terreno persiguiendo al jugador. Explota con su efecto y cuenta como derribo del jugador
## (puntaje y cadena) más el bono MANIOBRA (Mision.registrar_maniobra).
func estrellarse(punto: Vector3, normal: Vector3) -> void:
	if _muerto:
		return
	_muerto = true
	estrellado = true
	# B-006: deja de bloquear disparos en el mismo tick.
	collision_layer = 0
	if mision != null:
		mision.explosiones.crear(global_position, float(datos["radio"]) * 2.6)
	Efectos.choque_terreno(self, punto, normal)
	al_morir()
	destruido.emit(self, true)
	Eventos.enemigo_destruido.emit(self, true)
	if mision != null:
		mision.registrar_maniobra(self)
	queue_free()


func disparar_a(blanco: Nave, rapidez_base: float, dano: float, dispersion: float) -> void:
	if mision == null or blanco == null:
		return
	var rapidez: float = rapidez_base * Juego.factor(&"velocidad_bala")
	var salida: Vector3 = global_position + direccion * (float(datos["radio"]) + 1.0)
	var punto: Vector3 = Util3D.intercepcion(salida, blanco.global_position, blanco.velocidad_mundo, rapidez)
	var dir: Vector3 = (punto - salida).normalized()
	var error: float = dispersion
	dir = (dir + Vector3(Juego.rng.randf_range(-error, error), Juego.rng.randf_range(-error, error), Juego.rng.randf_range(-error, error))).normalized()
	mision.pool_enemigos.disparar(salida, dir * rapidez, dano * Juego.factor(&"dano"), self)
	Sonido.efecto(&"laser_enemigo", salida)


## Retira sin puntaje (se quedó atrás en el raíl o fin de tramo).
func retirar() -> void:
	if _muerto:
		return
	_muerto = true
	# B-006: deja de bloquear disparos en el mismo tick.
	collision_layer = 0
	destruido.emit(self, false)
	queue_free()


func explotar_sin_puntaje() -> void:
	if _muerto:
		return
	_muerto = true
	# B-006: deja de bloquear disparos en el mismo tick.
	collision_layer = 0
	if mision != null:
		mision.explosiones.crear(global_position, float(datos["radio"]) * 2.0)
	destruido.emit(self, false)
	Eventos.enemigo_destruido.emit(self, false)
	queue_free()


func _al_morir(golpe: Golpe) -> void:
	if _muerto:
		return
	_muerto = true
	# B-006: deja de bloquear disparos en el mismo tick.
	collision_layer = 0
	var por_jugador: bool = golpe != null and golpe.bando == Capas.BANDO_JUGADOR
	if mision != null:
		mision.explosiones.crear(global_position, float(datos["radio"]) * 2.2)
	Efectos.muerte_enemigo(self, por_jugador)
	al_morir()
	destruido.emit(self, por_jugador)
	Eventos.enemigo_destruido.emit(self, por_jugador)
	DanoVisible.derribado(self)
	queue_free()


## Ganchos para los tipos.
func al_iniciar() -> void:
	pass


## v1.2 · OVERSHOOT: el jugador frenó con este enemigo pegado a la cola. `pasa`: se pasa por delante (si no, lo leyó y
## frena también). Los tipos que persiguen sueltan aquí la fijación y su ataque en curso.
func al_sobrepaso(_pasa: bool) -> void:
	pass


## v1.4 · SIGILO: ganchos al perder y al recuperar el rastro de la nave.
func al_perder_rastro() -> void:
	pass


func al_recuperar_rastro() -> void:
	pass


func decidir() -> void:
	pass


func mover(_delta: float) -> void:
	pass


func al_morir() -> void:
	pass
