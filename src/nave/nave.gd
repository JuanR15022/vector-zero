class_name Nave
extends CharacterBody3D
## Caza del jugador. Lee SOLO un ControlFuente; la física arcade vive en Vuelo (pura) y aquí se aplica con
## move_and_collide (barrido: no atraviesa paredes aunque vaya a 135 m/s). Choques = raspado + rebote, nunca muerte
## instantánea. Cada 0,2 s se vigila que no esté dentro de geometría ni fuera del volumen (eventos que deben ser 0).

const VIGILANCIA: float = 0.2
## En raíl, distancia máxima entre la nave y su punto del corredor antes de reubicarla.
const RAIL_DESFASE_MAX: float = 60.0

var datos: Dictionary
var vuelo: Vuelo
var control: ControlFuente
var salud: Salud
var armas: ArmasNave = ArmasNave.new()
## Láser temporal (base/ref/hiper) y Bomba EMP: lo lee el HUD (equipo.clave_laser(), equipo.emp, equipo.laser_restante).
var equipo: EquipoNave = null
var bomba: BombaEmp = null
var fijacion: Fijacion = Fijacion.new()
## v1.2: foco (cámara lenta al fijar misiles). Hijo de la nave; lee su ControlFuente.
var foco: Foco = null
var mision: Mision = null
var carril: Node3D = null
var limites: Limites = null
var modelo: Node3D
var velocidad_mundo: Vector3 = Vector3.ZERO
var ultimo_seguro: Vector3 = Vector3.ZERO
var activa: bool = true
var estela: EstelaMotor = null
## v1.2: paneles de freno articulados (src/arte/fx/aerofrenos.gd), hijos del modelo.
var aerofrenos: Aerofrenos = null
var choques: int = 0
## Empuje externo de este tick (m/s; ondas gravitatorias de jefe). Se suma al vuelo libre y se pone a cero cada tick.
var empuje_externo: Vector3 = Vector3.ZERO
## Cargador de misiles (GDD: 6 en la Albatros, recarga 1,6 s por misil) y salva en curso (0,06 s entre misiles).
var misiles: int = 0
var piloto_id: StringName = &"mateo"
var arma_secundaria: StringName = &"misil_estandar"
var habilidad_cd: float = 0.0
var habilidad_activa_t: float = 0.0
var bono_dano_temp: float = 1.0
var bono_motor_temp: float = 1.0
var _recarga_misil: float = 0.0
## Misil del jugador con las mejoras (daño) y su recarga.
var _datos_misil: Dictionary = {}
var _recarga_misil_total: float = 1.6
var _salva: Array[Enemigo] = []
var _salva_espera: float = 0.0
var _raspado: float = 0.0
## v1.3 daño localizado: estado por zonas (alas, motor, cabina). Se repara al reaparecer, con la Célula de Reparación, a
## medias entre tramos y siempre entre misiones (cada misión crea una nave nueva).
var danos: DanosZonas = DanosZonas.new()
## v1.3 colisiones: segundos de aturdimiento que quedan (controles reducidos), espera entre golpes frontales, tiempo de
## contacto continuo (atasco), veces que se liberó sola y datos del último choque (clase, cos, vn, dano, aturdir).
var aturdido: float = 0.0
var liberaciones: int = 0
var ultimo_choque: Dictionary = {}
## Segundos que quedan de atasco del cañón (cabina dañada); lo lee el FX.
var fallo_arma_t: float = 0.0
## v1.3 M: empuje (m/s, mundo) que deja un golpe frontal o medio en vuelo libre; se apaga solo (REBOTE_FRENADA).
var rebote_vel: Vector3 = Vector3.ZERO
var _frontal_espera: float = 0.0
var _contacto_t: float = 0.0
var _vigilancia: float = 0.0
## v1.4 · SIGILO: detector de línea de visión de los enemigos (src/enemigos/sigilo.gd). Lo leen el HUD y el bot.
var sigilo: Sigilo = null
## v1.4 · motor que tose (zona de motor dañada): segundos que quedan de la tos en curso y toses en total (pruebas).
var tos_t: float = 0.0
var toses: int = 0
var _tos_espera: float = -1.0
var _hover_prev: bool = false
var _frenos_calientes: bool = false
var _consulta: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	# Nave elegida con las mejoras del hangar y la dificultad (Juego.datos_nave).
	datos = Juego.datos_nave()
	vuelo = Vuelo.new(datos)
	collision_layer = Capas.JUGADOR
	# v1.5: la nave choca también con los jefes (casco y partes); antes los atravesaba.
	collision_mask = Capas.SOLIDO_NAVE
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var forma: SphereShape3D = SphereShape3D.new()
	forma.radius = float(datos["radio_colision"])
	var colision: CollisionShape3D = CollisionShape3D.new()
	colision.shape = forma
	add_child(colision)
	var sonda: SphereShape3D = SphereShape3D.new()
	sonda.radius = float(datos["radio_colision"]) * 0.7
	_consulta.shape = sonda
	_consulta.collision_mask = Capas.OBSTACULOS
	salud = Salud.new()
	salud.name = "Salud"
	add_child(salud)
	salud.configurar(float(datos["vida"]), float(datos["escudo"]), float(datos["escudo_espera"]), float(datos["escudo_recarga"]))
	salud.muerte.connect(_al_morir)
	salud.golpeado.connect(_al_golpe)
	salud.reparto.connect(_al_reparto)
	salud.casco_golpeado.connect(_al_casco_golpeado)
	Eventos.tramo_iniciado.connect(_al_tramo)
	salud.desvio_factor = float(datos["desvio_dano"])
	salud.salvaguarda = bool(datos.get("salvaguarda", false))
	armas.configurar(datos)
	fijacion.intervalo_factor = float(datos.get("fijacion_factor", 1.0))
	var prog: Dictionary = Guardado.datos.get("progreso", {}) as Dictionary
	if Juego.modo != &"arcade" and Juego.modo != &"relevo":
		piloto_id = Juego.piloto_elegido if DatosPilotos.existe(Juego.piloto_elegido) else Progreso.piloto_equipado(prog)
		var prim: StringName = Progreso.arma_equipada(prog, &"primaria")
		var sec: StringName = Progreso.arma_equipada(prog, &"secundaria")
		if Juego.arma_primaria != &"laser_estandar" and DatosRareza.existe(Juego.arma_primaria):
			prim = Juego.arma_primaria
		if Juego.arma_secundaria != &"misil_estandar" and DatosRareza.existe(Juego.arma_secundaria):
			sec = Juego.arma_secundaria
		equipar_arma(prim)
		equipar_arma(sec)
	else:
		piloto_id = &"mateo"
		equipar_arma(&"laser_estandar")
		equipar_arma(&"misil_estandar")
	_actualizar_datos_misil()
	misiles = int(datos["misiles_cargador"])
	equipo = EquipoNave.new(datos)
	bomba = BombaEmp.new()
	bomba.name = "BombaEmp"
	add_child(bomba)
	Modelos.precargar()
	modelo = Modelos.visual_nave(Juego.nave_elegida)
	add_child(modelo)
	if DisplayServer.get_name() != "headless":
		estela = EstelaMotor.new()
		estela.name = "Estela"
		estela.position = modelo.get_meta(&"cola", Vector3(0, 0, 2.0)) as Vector3
		modelo.add_child(estela)
	aerofrenos = Aerofrenos.crear(modelo)
	ultimo_seguro = global_position
	foco = Foco.new()
	foco.nave = self
	add_child(foco)
	sigilo = Sigilo.new(self)
	danos.estado_cambiado.connect(_al_estado_zona)
	danos.reparado.connect(func() -> void: Eventos.zonas_reparadas.emit())
	Efectos.registrar_nave(self)


func entrar_rail(nuevo_carril: Node3D) -> void:
	carril = nuevo_carril
	limites = null
	vuelo.reiniciar(Basis.IDENTITY, Vuelo.RAIL)
	global_transform = carril.global_transform
	ultimo_seguro = global_position


func entrar_libre(orientacion: Basis, zona: Limites) -> void:
	carril = null
	limites = zona
	var rapidez: float = vuelo.velocidad
	var barra: float = vuelo.turbo_barra
	vuelo.reiniciar(orientacion, Vuelo.LIBRE)
	rebote_vel = Vector3.ZERO
	vuelo.velocidad = rapidez
	vuelo.turbo_barra = barra
	ultimo_seguro = global_position


## Orientación de vuelo en el mundo (sin el alabeo visual): de aquí salen los disparos.
func basis_vuelo() -> Basis:
	if vuelo.modo == Vuelo.RAIL and carril != null:
		return carril.global_basis * vuelo.basis_rail()
	return vuelo.orientacion


func frente() -> Vector3:
	return -basis_vuelo().z.normalized()


func revivir(donde: Transform3D) -> void:
	activa = true
	visible = true
	collision_layer = Capas.JUGADOR
	global_transform = donde
	salud.configurar(float(datos["vida"]), float(datos["escudo"]), float(datos["escudo_espera"]), float(datos["escudo_recarga"]))
	salud.iframes = float(datos["revivir_iframes"])
	# v1.3: el punto de control repara todas las zonas y quita el aturdimiento.
	danos.reparar_todo()
	aturdido = 0.0
	fallo_arma_t = 0.0
	tos_t = 0.0
	_tos_espera = -1.0
	vuelo.tos = 1.0
	_contacto_t = 0.0
	rebote_vel = Vector3.ZERO
	fijacion.blancos.clear()
	_salva.clear()
	misiles = int(datos["misiles_cargador"])
	equipo.al_revivir()
	bomba.activa = false
	bomba.visible = false
	ultimo_seguro = global_position


func _physics_process(delta: float) -> void:
	if not activa or control == null:
		return
	control.actualizar(delta, self)
	var ejes: Vector2 = control.ejes
	var pide_turbo: bool = control.turbo
	var pide_barrel: int = control.barrel
	# v1.3: aturdido tras un golpe fuerte (controles al 30 %, sin turbo ni barrel; disparar sí se puede).
	if aturdido > 0.0:
		aturdido = maxf(0.0, aturdido - delta)
		ejes *= DatosColisiones.ATURDIDO_CONTROL
		pide_turbo = false
		pide_barrel = 0
	# v1.3: consecuencias del daño por zonas (tirón lateral, empuje y turbo del motor).
	vuelo.sesgo = danos.sesgo()
	vuelo.factor_empuje = danos.factor_empuje()
	vuelo.factor_gasto_turbo = danos.factor_gasto_turbo()
	# v1.4: el daño se siente (giro y alabeo asimétricos, aceleración y tope del turbo, tos del motor, cadencia del láser).
	vuelo.factor_giro_izq = danos.factor_giro(false)
	vuelo.factor_giro_der = danos.factor_giro(true)
	vuelo.factor_aceleracion = danos.factor_aceleracion()
	vuelo.factor_turbo = danos.factor_turbo()
	vuelo.alabeo_sesgo = danos.alabeo_sesgo()
	armas.factor_cadencia_zona = danos.factor_cadencia()
	_actualizar_tos(delta)
	# v1.4: freno analógico (a fondo y sostenido = sobrevuelo) y desplazamiento lento en sobrevuelo.
	vuelo.freno_presion = control.freno_presion
	vuelo.deriva = control.deriva
	if limites != null and vuelo.modo == Vuelo.LIBRE:
		var peso: float = limites.peso_asistencia(global_position)
		if peso > 0.0:
			ejes = ejes.lerp(limites.ejes_regreso(global_position, vuelo.orientacion), peso)
	var rodaba: bool = vuelo.esquivando()
	# v1.3 M: tras un golpe con rebote, mientras dura el aturdimiento el motor no recupera toda la velocidad.
	if aturdido > 0.0 and rebote_vel != Vector3.ZERO:
		vuelo.velocidad = minf(vuelo.velocidad, float(datos["velocidad_base"]) * DatosColisiones.ATURDIDO_VELOCIDAD)
	vuelo.paso(delta, ejes, control.alabeo, pide_turbo, control.freno, pide_barrel, control.vuelta)
	# v1.4 · CORREDOR: fuera del radio útil del tubo, la tormenta del borde empuja la nave de vuelta al eje.
	if limites != null and limites.curva != null and vuelo.modo == Vuelo.LIBRE:
		var hacia_eje: Vector3 = limites.empuje_corredor(global_position)
		if hacia_eje != Vector3.ZERO:
			empuje_externo += hacia_eje
	_avisar_manejo()
	_frontal_espera = maxf(0.0, _frontal_espera - delta)
	_actualizar_fallo_arma(delta)
	if control.especial:
		_especial()
	if control.bengalas:
		_soltar_bengalas()
	if control.habilidad and mision != null and not activar_habilidad_piloto():
		Sonido.efecto(&"ui_error")
	control.consumir()
	if not rodaba and vuelo.esquivando():
		onda_barrel()
		Efectos.barrel_roll(self, vuelo.barrel_dir)
	equipo.avanzar(delta)
	armas.nivel = equipo.nivel_laser()
	salud.esquiva = maxf(salud.esquiva, vuelo.iframes_proyectiles())
	salud.desvio = vuelo.desvio_restante()
	var antes: Vector3 = global_position
	if vuelo.modo == Vuelo.RAIL and carril != null:
		_mover_rail(delta)
	else:
		_mover_libre(delta)
	empuje_externo = Vector3.ZERO
	velocidad_mundo = (global_position - antes) / maxf(delta, 0.0001)
	modelo.basis = Basis(Vector3.UP, vuelo.derrape) * Basis(Vector3.FORWARD, vuelo.alabeo_visual())
	if estela != null:
		estela.intensidad(vuelo.fraccion_velocidad(), vuelo.turbo_activo, vuelo.freno_activo, delta)
	if aerofrenos != null:
		aerofrenos.ventana = mision != null and mision.overshoot.ventana_abierta()
		aerofrenos.actualizar(vuelo.freno_activo, delta, self)
	_raspado = maxf(0.0, _raspado - delta)
	_combate(delta)
	sigilo.avanzar(delta)
	_vigilancia -= delta
	if _vigilancia <= 0.0:
		_vigilancia = VIGILANCIA
		_vigilar()


func _combate(delta: float) -> void:
	if mision == null:
		return
	armas.combo_actual = mision.marcador.combo
	_actualizar_habilidad(delta)
	var tiros: int = armas.actualizar(delta, control.disparo and fallo_arma_t <= 0.0, Transform3D(basis_vuelo(), global_position),
		velocidad_mundo, mision.enemigos, mision.pool_jugador, self)
	if tiros > 0:
		# v1.4 · SIGILO: disparar delata.
		sigilo.revelar()
	var cargador: int = int(datos["misiles_cargador"])
	if misiles < cargador:
		_recarga_misil -= delta
		if _recarga_misil <= 0.0:
			misiles += 1
			_recarga_misil = _recarga_misil_total
	else:
		_recarga_misil = _recarga_misil_total
	fijacion.maximo = mini(int(datos["blancos_max"]), misiles - _salva.size())
	var lanzados: Array[Enemigo] = fijacion.actualizar(delta, control.misil, global_position, frente(), mision.enemigos)
	# Sin blancos no sale nada: el tiro cargado (rayo perforante) llega en una fase posterior.
	_salva.append_array(lanzados)
	_salva_espera -= delta
	if _salva.is_empty() or _salva_espera > 0.0:
		return
	_salva_espera = float(DatosArmas.MISIL["salida_entre"])
	var siguiente: Variant = _salva.pop_front()
	if misiles <= 0 or not is_instance_valid(siguiente):
		return
	var blanco: Enemigo = siguiente
	misiles -= 1
	var sec_def: Dictionary = DatosRareza.arma(arma_secundaria)
	var cantidad_p: int = int(sec_def.get("proyectiles_por_blanco", 1))
	var base: Basis = basis_vuelo()
	for sub: int in range(cantidad_p):
		var lado: float = 1.0 if (misiles + sub) % 2 == 0 else -1.0
		var abanico: Vector3 = base * Vector3(lado * (0.5 + 0.25 * float(sub)), 0.3 + 0.15 * float(sub), -1.0)
		mision.misiles_jugador.lanzar(global_position + base * Vector3(lado * 0.8, -0.6, -2.0), abanico, blanco, _datos_misil, self)
	Efectos.lanzar_misil(global_position + base * Vector3(0.0, -0.6, -2.0), base)
	sigilo.revelar()


func equipar_arma(id: StringName) -> void:
	if not DatosRareza.existe(id):
		return
	var def: Dictionary = DatosRareza.arma(id)
	if StringName(def.get("ranura", &"primaria")) == &"secundaria":
		arma_secundaria = id
		_actualizar_datos_misil()
	else:
		armas.equipar(id)
	var rareza_id: StringName = StringName(def.get("rareza", &"comun"))
	if rareza_id != &"comun":
		Efectos.destello_rareza(global_position, rareza_id)


func _actualizar_datos_misil() -> void:
	var sec: Dictionary = DatosRareza.arma(arma_secundaria)
	_datos_misil = DatosArmas.MISIL.duplicate()
	var factor_dano: float = float(datos.get("misil_factor", 1.0)) * float(sec.get("dano_factor", 1.0)) * bono_dano_temp
	_datos_misil["dano"] = float(DatosArmas.MISIL["dano"]) * factor_dano
	_datos_misil["dano_area"] = float(DatosArmas.MISIL["dano_area"]) * factor_dano
	_datos_misil["giro"] = float(DatosArmas.MISIL["giro"]) * float(sec.get("giro_factor", 1.0))
	_datos_misil["velocidad"] = float(DatosArmas.MISIL["velocidad"]) * float(sec.get("vel_factor", 1.0))
	_datos_misil["velocidad_max"] = float(DatosArmas.MISIL["velocidad_max"]) * float(sec.get("vel_factor", 1.0))
	_datos_misil["radio_explosion"] = float(sec.get("radio_explosion", DatosArmas.MISIL["radio_explosion"]))
	_datos_misil["tipo_secundaria"] = arma_secundaria
	_datos_misil["perforante"] = bool(sec.get("perforante", false))
	_recarga_misil_total = float(DatosArmas.MISIL["recarga"]) * float(datos.get("misil_recarga_factor", 1.0))


func aplicar_mejora_temporal(id: StringName) -> void:
	var def: Dictionary = DatosTienda.suministro(id)
	if def.has("dano_temp"):
		bono_dano_temp *= float(def["dano_temp"])
		armas.bono_dano_temp = bono_dano_temp
		_actualizar_datos_misil()
	if def.has("motor_temp"):
		var factor_m: float = float(def["motor_temp"])
		bono_motor_temp *= factor_m
		# B-035: el bono va a la ficha de la nave (no solo a la copia del vuelo): el freno analógico de ControlJugador
		# vuelve a `datos` al soltar el gatillo y mezcla desde ella, y borraba el bono. Si el vuelo lleva su copia del
		# freno parcial, se escala también.
		var compartida: bool = is_same(vuelo.datos, datos)
		datos = datos.duplicate()
		if compartida:
			vuelo.datos = datos
		for clave: String in ["velocidad_base", "velocidad_turbo"]:
			datos[clave] = float(datos[clave]) * factor_m
			if not compartida:
				vuelo.datos[clave] = float(vuelo.datos[clave]) * factor_m


## Habilidad activa del piloto (DatosPilotos "activa" + "efecto"). Devuelve false si está en enfriamiento.
func activar_habilidad_piloto() -> bool:
	if habilidad_cd > 0.0 or not activa:
		return false
	var ficha: Dictionary = DatosPilotos.ficha(piloto_id)
	var efecto: Dictionary = ficha.get("efecto", {}) as Dictionary
	habilidad_cd = float(ficha.get("enfriamiento", 20.0))
	habilidad_activa_t = float(ficha.get("duracion", 5.0))
	armas.bono_cadencia_piloto = float(efecto.get("cadencia", 1.0))
	if int(efecto.get("laser_sube", 0)) > 0 and equipo.laser < EquipoNave.laser_max():
		equipo.poner_laser(mini(EquipoNave.laser_max(), equipo.laser + int(efecto["laser_sube"])))
	if efecto.has("casco"):
		salud.curar(salud.vida_max * float(efecto["casco"]))
		danos.reparar_fraccion(DatosDanoZonas.REPARA_HABILIDAD)
	if efecto.has("escudo") and salud.viva():
		salud.escudo = minf(salud.escudo_max, salud.escudo + salud.escudo_max * float(efecto["escudo"]))
		salud.cambio.emit(salud.vida, salud.escudo)
	if efecto.has("turbo"):
		vuelo.turbo_barra = maxf(vuelo.turbo_barra, float(efecto["turbo"]))
	if efecto.has("radio_barrido") and mision != null:
		mision.limpiar_proyectiles_cercanos(global_position, float(efecto["radio_barrido"]))
		Efectos.detonacion_emp(global_position, float(efecto["radio_barrido"]) * 0.25)
		if mision.amenaza_misil() < float(efecto.get("bengalas_misil", 0.0)):
			_soltar_bengalas()
	Efectos.habilidad_piloto(global_position, ficha.get("color", Paleta.CIAN_PULSO) as Color)
	Sonido.efecto(&"rescate_ok", global_position)
	return true


func _actualizar_habilidad(delta: float) -> void:
	if habilidad_cd > 0.0:
		habilidad_cd = maxf(0.0, habilidad_cd - delta)
	if habilidad_activa_t > 0.0:
		habilidad_activa_t = maxf(0.0, habilidad_activa_t - delta)
		if habilidad_activa_t <= 0.0:
			armas.bono_cadencia_piloto = 1.0
	# Con el bot (y fuentes sin botón) se dispara sola en el momento justo (DatosPilotos.AUTO); el jugador usa su
	# botón (ControlFuente.habilidad, leído en _physics_process).
	var auto_ok: bool = control == null or control.habilidad_auto
	if auto_ok and habilidad_cd <= 0.0 and mision != null and not mision.enemigos.is_empty():
		var auto: Dictionary = DatosPilotos.AUTO
		var activa_id: StringName = StringName(DatosPilotos.ficha(piloto_id).get("activa", &"sobrecarga"))
		if activa_id == &"reparacion" and salud.vida < salud.vida_max * float(auto["casco_reparacion"]):
			activar_habilidad_piloto()
		elif activa_id == &"barrido" and (salud.escudo <= 0.0 or mision.amenaza_misil() < float(auto["misil_barrido"])):
			activar_habilidad_piloto()
		elif (activa_id == &"sobrecarga" or activa_id == &"frenesi") and mision.marcador.combo >= int(auto["combo"]):
			activar_habilidad_piloto()


## Botón especial: lanza una Bomba EMP o, si ya hay una en vuelo, la detona (GDD §2.1).
func _especial() -> void:
	if mision == null:
		return
	if bomba.activa:
		bomba.detonar()
	elif equipo.usar_emp():
		bomba.lanzar(global_position + frente() * 4.0, frente(), mision, self)


## Contramedidas (fase 10): suelta ráfaga de bengalas para desviar misiles entrantes.
func _soltar_bengalas() -> bool:
	if mision == null or mision.bengalas == null:
		return false
	if not equipo.usar_bengalas():
		return false
	mision.bengalas.soltar(global_position, basis_vuelo(), velocidad_mundo, Capas.BANDO_JUGADOR, self)
	return true


## Onda corta al empezar el barrel roll (rasgo de la Bastión, GDD §4): daña a los enemigos a menos de onda_radio m.
## Devuelve cuántos tocó (0 si la nave no tiene onda).
func onda_barrel() -> int:
	var radio: float = float(datos.get("onda_radio", 0.0))
	var dano: float = float(datos.get("onda_dano", 0.0))
	if radio <= 0.0 or dano <= 0.0 or mision == null:
		return 0
	var tocados: int = 0
	for enemigo: Enemigo in mision.enemigos.duplicate():
		if not is_instance_valid(enemigo) or not enemigo.atacable():
			continue
		if enemigo.global_position.distance_to(global_position) > radio + float(enemigo.datos["radio"]):
			continue
		var golpe: Golpe = Golpe.new(dano, Golpe.EXPLOSION, self, global_position)
		golpe.bando = Capas.BANDO_JUGADOR
		enemigo.salud.recibir(golpe)
		tocados += 1
	return tocados


## Estado del equipo para el HUD: {"laser": 0..2, "laser_clave": tr del indicador, "laser_restante": s (0 = sin
## límite), "laser_duracion": s del escalón, "emp": cargas, "emp_max", "emp_enfriamiento": s, "emp_en_vuelo": bool,
## "misiles", "misiles_max", bengalas...}. Fase 9C: arma_primaria/arma_secundaria (+ _nombre: clave tr, _rareza,
## _color), piloto (id interno de la habilidad), piloto_nombre y piloto_retrato (Mateo), piloto_color (de la habilidad),
## habilidad_nombre (clave tr), habilidad_lista, habilidad_fraccion 0..1,
## habilidad_enfriamiento s, habilidad_activa, habilidad_restante s, bono_dano_temp y bono_motor_temp (factores).
func estado_equipo() -> Dictionary:
	var enfriamiento_tot: float = maxf(float(DatosPilotos.ficha(piloto_id).get("enfriamiento", 20.0)), 0.1)
	return {
		"laser": equipo.laser,
		"laser_clave": equipo.clave_laser(),
		"laser_restante": equipo.laser_restante,
		"laser_duracion": float(equipo.nivel_laser()["duracion"]),
		"arma_primaria": armas.arma_id,
		"arma_primaria_nombre": String(DatosRareza.arma(armas.arma_id)["nombre"]),
		"arma_primaria_rareza": StringName(DatosRareza.arma(armas.arma_id).get("rareza", &"comun")),
		"arma_primaria_color": DatosRareza.color_de_arma(armas.arma_id),
		"arma_secundaria": arma_secundaria,
		"arma_secundaria_nombre": String(DatosRareza.arma(arma_secundaria)["nombre"]),
		"arma_secundaria_rareza": StringName(DatosRareza.arma(arma_secundaria).get("rareza", &"comun")),
		"arma_secundaria_color": DatosRareza.color_de_arma(arma_secundaria),
		"piloto": piloto_id,
		"piloto_nombre": DatosPilotos.NOMBRE_PILOTO,
		"piloto_retrato": DatosPilotos.RETRATO_PILOTO,
		"piloto_color": DatosPilotos.ficha(piloto_id).get("color", Color.WHITE) as Color,
		"habilidad_nombre": String(DatosPilotos.ficha(piloto_id)["habilidad"]),
		"habilidad_lista": habilidad_cd <= 0.0,
		"habilidad_fraccion": clampf(1.0 - habilidad_cd / enfriamiento_tot, 0.0, 1.0),
		"habilidad_enfriamiento": habilidad_cd,
		"habilidad_activa": habilidad_activa_t > 0.0,
		"habilidad_restante": habilidad_activa_t,
		"bono_dano_temp": bono_dano_temp,
		"bono_motor_temp": bono_motor_temp,
		"emp": equipo.emp,
		"emp_max": equipo.emp_max,
		"emp_enfriamiento": equipo.emp_enfriamiento,
		"emp_en_vuelo": bomba != null and bomba.activa,
		"misiles": misiles,
		"misiles_max": int(datos["misiles_cargador"]),
		"bengalas": equipo.bengalas,
		"bengalas_max": equipo.bengalas_max,
		"bengala_recarga": equipo.fraccion_recarga_bengala(),
	}


## Aplica un recogible (DatosRecogibles): láser, EMP, reparación, misiles y puntos si ya estaba lleno.
func recoger(id: StringName) -> Dictionary:
	var efecto: Dictionary = equipo.aplicar(id)
	salud.curar(float(efecto["casco"]))
	# v1.3: la Célula de Reparación (DatosRecogibles "zonas") arregla también las zonas dañadas.
	var zonas_rep: float = float(DatosRecogibles.tipo(id).get("zonas", 0.0))
	if zonas_rep > 0.0 and danos.hay_dano():
		danos.reparar_fraccion(zonas_rep)
		Efectos.reparacion_nave(self)
	var escudo_extra: float = float(efecto["escudo"]) + salud.escudo_max * float(efecto["escudo_fraccion"])
	if escudo_extra > 0.0 and salud.viva():
		salud.escudo = minf(salud.escudo_max, salud.escudo + escudo_extra)
		salud.cambio.emit(salud.vida, salud.escudo)
	var cargador: int = int(datos["misiles_cargador"])
	if int(efecto["misiles"]) < 0:
		misiles = cargador
	elif int(efecto["misiles"]) > 0:
		misiles = mini(cargador, misiles + int(efecto["misiles"]))
	if int(efecto["puntos"]) > 0 and mision != null:
		mision.marcador.bono(int(efecto["puntos"]))
	return efecto


func _mover_libre(delta: float) -> void:
	global_basis = vuelo.orientacion
	var avance: Vector3 = vuelo.desplazamiento + (empuje_externo + rebote_vel) * delta
	rebote_vel *= exp(-DatosColisiones.REBOTE_FRENADA * delta)
	if rebote_vel.length_squared() < 0.04:
		rebote_vel = Vector3.ZERO
	var choque: KinematicCollision3D = move_and_collide(avance)
	if choque == null:
		_contacto_t = maxf(0.0, _contacto_t - delta * 3.0)
		return
	var normal: Vector3 = choque.get_normal()
	var res: Dictionary = Vuelo.evaluar_choque(avance / maxf(delta, 0.0001), normal, datos, DatosDificultad.nivel(Juego.dificultad))
	var frente_actual: Vector3 = -vuelo.orientacion.z
	if frente_actual.dot(normal) < 0.0:
		# Respuesta según el ángulo: el roce solo desvía a lo largo de la pared; el golpe medio y el frontal desvían el morro
		# un ángulo limitado (v1.3 M: antes giraba hasta 180° en un solo tick) y empujan la nave hacia fuera de la pared.
		var reflejado: Vector3 = (frente_actual - normal * frente_actual.dot(normal) * (1.0 + float(res["rebote"]))).normalized()
		var clase: StringName = res["clase"]
		var giro_max: float = PI
		if clase == &"frontal":
			giro_max = DatosColisiones.GIRO_MAX_FRONTAL
		elif clase == &"medio":
			giro_max = DatosColisiones.GIRO_MAX_MEDIO
		var nuevo: Vector3 = Nave.girar_hacia(frente_actual, reflejado, giro_max, vuelo.orientacion.y)
		vuelo.orientacion = Util3D.mirando(nuevo, vuelo.orientacion.y)
		vuelo.vel_angular = Vector2.ZERO
		vuelo.velocidad *= float(res["velocidad"])
		if clase != &"roce":
			rebote_vel = normal * float(res["vn"]) * DatosColisiones.REBOTE_EMPUJE
	global_basis = vuelo.orientacion
	move_and_collide(choque.get_remainder().slide(normal))
	# Se aparta un poco de la pared (con barrido: no la atraviesa) para no quedar pegada.
	move_and_collide(normal * DatosColisiones.SEPARACION)
	_contacto_t += delta
	_aplicar_choque(res, choque.get_position(), normal)
	if _contacto_t >= DatosColisiones.TRABADO_T:
		_liberar(normal)


func _mover_rail(delta: float) -> void:
	var marco: Transform3D = carril.global_transform
	global_basis = marco.basis * vuelo.basis_rail()
	var objetivo: Vector3 = marco * Vector3(vuelo.pos_rail.x, vuelo.pos_rail.y, vuelo.z_rail)
	var avance: Vector3 = objetivo - global_position
	var choque: KinematicCollision3D = move_and_collide(avance)
	if choque == null:
		_contacto_t = maxf(0.0, _contacto_t - delta * 3.0)
		return
	var normal: Vector3 = choque.get_normal()
	var res: Dictionary = Vuelo.evaluar_choque(avance / maxf(delta, 0.0001), normal, datos, DatosDificultad.nivel(Juego.dificultad))
	if res["clase"] == &"frontal":
		res["dano"] = float(res["dano"]) * DatosColisiones.RAIL_DANO_FACTOR
	move_and_collide(choque.get_remainder().slide(normal))
	# Empuje lateral para salir de la roca por el lado más corto.
	var lejos: Vector3 = marco.basis.inverse() * (global_position - choque.get_position())
	var empuje: Vector2 = Vector2(lejos.x, lejos.y)
	if empuje.length_squared() < 0.0001:
		empuje = Vector2.RIGHT if vuelo.pos_rail.x <= 0.0 else Vector2.LEFT
	var factor_empuje: float = 1.5 if res["clase"] == &"frontal" else 1.0
	vuelo.vel_rail += empuje.normalized() * float(datos["choque_empuje_rail"]) * factor_empuje
	if res["clase"] == &"frontal":
		vuelo.z_rail += DatosColisiones.RAIL_RETROCESO
	var real: Vector3 = marco.affine_inverse() * global_position
	var limite: Vector2 = Vector2(float(datos["rail_ancho"]), float(datos["rail_alto"]))
	vuelo.pos_rail = Vector2(real.x, real.y).clamp(-limite, limite)
	_contacto_t += delta
	_aplicar_choque(res, choque.get_position(), normal)
	if _contacto_t >= DatosColisiones.TRABADO_T:
		# Atasco en raíl: vuelve al centro del corredor (el carril sigue avanzando, no se queda clavada).
		_contacto_t = 0.0
		liberaciones += 1
		vuelo.pos_rail = vuelo.pos_rail * 0.5
		vuelo.vel_rail = empuje.normalized() * float(datos["choque_empuje_rail"])
		Efectos.liberar_nave(self, normal)


## v1.5 · Un jefe (su casco o una parte) se le echó encima: la nave se aparta `salida` m (barriendo solo contra el mundo:
## no la mete en una roca ni la frena el propio jefe) y recibe el choque según la velocidad relativa, como contra una pared.
func empuje_de_jefe(salida: Vector3, normal: Vector3, vel_jefe: Vector3, punto: Vector3) -> void:
	if not activa or vuelo.modo != Vuelo.LIBRE:
		return
	var mascara: int = collision_mask
	collision_mask = Capas.MUNDO
	move_and_collide(salida)
	collision_mask = mascara
	var relativa: Vector3 = velocidad_mundo - vel_jefe
	if relativa.dot(normal) >= 0.0:
		return
	var res: Dictionary = Vuelo.evaluar_choque(relativa, normal, datos, DatosDificultad.nivel(Juego.dificultad))
	if res["clase"] != &"roce":
		rebote_vel = normal * float(res["vn"]) * DatosColisiones.REBOTE_EMPUJE
	_aplicar_choque(res, punto, normal)


## Gira 'desde' hacia 'hacia' como mucho 'maximo' rad (ambos unitarios). Si son casi opuestos, gira sobre 'eje_reserva'.
static func girar_hacia(desde: Vector3, hacia: Vector3, maximo: float, eje_reserva: Vector3) -> Vector3:
	var angulo: float = desde.angle_to(hacia)
	if angulo <= maximo:
		return hacia
	var eje: Vector3 = desde.cross(hacia)
	if eje.length_squared() < 0.0001:
		eje = eje_reserva - desde * eje_reserva.dot(desde)
		if eje.length_squared() < 0.0001:
			eje = desde.cross(Vector3.UP if absf(desde.y) < 0.9 else Vector3.RIGHT)
		eje = eje.cross(desde)
	return desde.rotated(eje.normalized(), maximo).normalized()


## Aplica un choque ya clasificado (Vuelo.evaluar_choque): daño por Salud.recibir, aturdimiento, sacudida y chispas.
## El roce y el golpe medio respetan la espera de raspado; el frontal tiene la suya y puede aturdir.
func _aplicar_choque(res: Dictionary, punto: Vector3, normal: Vector3) -> void:
	choques += 1
	var clase: StringName = res["clase"]
	if clase == &"frontal":
		if _frontal_espera > 0.0:
			return
		_frontal_espera = DatosColisiones.FRONTAL_ESPERA
		aturdido = maxf(aturdido, float(res["aturdir"]))
	elif _raspado > 0.0:
		return
	_raspado = float(datos["raspado_espera"])
	var dano: float = float(res["dano"])
	var nivel: Dictionary = DatosDificultad.nivel(Juego.dificultad)
	var total_max: float = salud.vida_max + salud.escudo_max
	var actual: float = salud.vida + salud.escudo
	# Un golpe no mata de un solo toque a una nave sana, salvo en dificultades con `choque_letal` (el caso extremo).
	if not bool(nivel.get("choque_letal", false)) and actual > DatosColisiones.SANA * total_max:
		dano = minf(dano, maxf(0.0, actual - 1.0))
	ultimo_choque = {"clase": clase, "cos": float(res["cos"]), "vn": float(res["vn"]), "dano": dano, "aturdir": float(res["aturdir"])}
	salud.recibir(Golpe.new(dano, Golpe.CHOQUE, null, punto))
	Efectos.choque_nave(self, clase, punto, normal, float(res["trauma"]), int(res["chispas"]))


## Atasco (contacto continuo de TRABADO_T s): sale sola, se aparta de la pared mirando hacia fuera, con algo de velocidad y
## un aturdimiento corto. Cada movimiento barre colisiones: no atraviesa nada.
func _liberar(normal: Vector3) -> void:
	_contacto_t = 0.0
	liberaciones += 1
	move_and_collide(normal * float(datos["radio_colision"]) * DatosColisiones.LIBERAR_DISTANCIA)
	var frente_actual: Vector3 = -vuelo.orientacion.z
	var tangente: Vector3 = frente_actual - normal * frente_actual.dot(normal)
	var nuevo: Vector3 = (normal * 0.6 + tangente.normalized() * 0.4).normalized() if tangente.length_squared() > 0.0001 else normal
	vuelo.orientacion = Util3D.mirando(nuevo, vuelo.orientacion.y)
	vuelo.vel_angular = Vector2.ZERO
	vuelo.velocidad = maxf(vuelo.velocidad, float(datos["velocidad_base"]) * DatosColisiones.LIBERAR_VELOCIDAD)
	aturdido = maxf(aturdido, DatosColisiones.LIBERAR_ATURDIR)
	global_basis = vuelo.orientacion
	Efectos.liberar_nave(self, normal)


## v1.4: el motor tocado tose: cada cierto tiempo (más seguido cuanto peor está) el empuje cae un instante, con su sonido.
func _actualizar_tos(delta: float) -> void:
	var cada: float = danos.tos_cada()
	if cada == INF:
		tos_t = 0.0
		_tos_espera = -1.0
		vuelo.tos = 1.0
		return
	if tos_t > 0.0:
		tos_t = maxf(0.0, tos_t - delta)
		vuelo.tos = float(DatosDanoZonas.EFECTOS["motor_tos_empuje"]) if tos_t > 0.0 else 1.0
		return
	if _tos_espera < 0.0:
		# Ritmo irregular sin azar de juego (no consume Juego.rng: el daño no altera la semilla del resto de la partida).
		_tos_espera = cada * (0.6 + 0.5 * EstaticaHud.ruido(float(toses) + 0.37))
	_tos_espera -= delta
	if _tos_espera <= 0.0:
		_tos_espera = -1.0
		tos_t = float(DatosDanoZonas.EFECTOS["motor_tos_duracion"])
		toses += 1
		vuelo.tos = float(DatosDanoZonas.EFECTOS["motor_tos_empuje"])
		Efectos.tos_motor(self)


## v1.4: señales de manejo para el HUD y la voz (entrar / salir del sobrevuelo, frenos al rojo o ya fríos).
func _avisar_manejo() -> void:
	if vuelo.hover != _hover_prev:
		_hover_prev = vuelo.hover
		Eventos.hover_cambio.emit(vuelo.hover)
	var calientes: bool = vuelo.calor_freno >= DatosFreno.CALOR_AVISO if not _frenos_calientes else vuelo.calor_freno > DatosFreno.CALOR_AVISO * 0.5
	if calientes != _frenos_calientes:
		_frenos_calientes = calientes
		Eventos.frenos_calientes.emit(calientes)


## v1.4: una zona cambió de estado: señal para la voz y, al empezar a notarse (o empeorar), aviso en el HUD con lo que le pasa
## a la nave ("ALA IZQUIERDA: LA NAVE TIRA A LA IZQUIERDA").
func _al_estado_zona(zona: StringName, estado: int) -> void:
	Eventos.zona_danada.emit(zona, danos.valor(zona))
	if estado < 1 or mision == null or mision.hud == null:
		return
	mision.hud.alertas().avisar(StringName("zona_%s" % zona), AlertasHud.PRIO_ESCUDO - 2, tr(String(DatosDanoZonas.SINTOMAS[zona])),
		DatosDanoZonas.color_estado(estado), &"aviso", 2.8)


## v1.3: el cañón se atasca de vez en cuando con la cabina dañada (probabilidad por segundo según la severidad).
func _actualizar_fallo_arma(delta: float) -> void:
	if fallo_arma_t > 0.0:
		fallo_arma_t = maxf(0.0, fallo_arma_t - delta)
		return
	var prob: float = danos.prob_fallo()
	if prob > 0.0 and control != null and control.disparo and Juego.rng.randf() < prob * delta:
		fallo_arma_t = danos.duracion_fallo()
		Efectos.fallo_arma(self)


func _al_casco_golpeado(golpe: Golpe, al_casco: float) -> void:
	# Una nave inmortal (bot --inmortal, pruebas) nunca reaparece, así que nunca repararía sus zonas: no las ensucia.
	if salud.inmortal:
		return
	var local: Vector3 = global_basis.inverse() * (golpe.posicion - global_position)
	if golpe.posicion == Vector3.ZERO:
		local = Vector3.ZERO
	danos.registrar(local, al_casco, salud.vida_max, Juego.factor(&"dano_zonas"))


## Entre tramos se arregla parte del daño de zonas (DatosDificultad `reparacion_tramo`).
func _al_tramo(_indice: int) -> void:
	danos.reparar_fraccion(Juego.factor(&"reparacion_tramo"))


## Para el HUD y el hangar: {zona: {"dano": 0..1, "estado": 0..3, "nombre": clave tr, "texto": clave tr}} y la fracción de
## escudo. Las zonas se reparan solas al empezar cada misión, así que el hangar siempre ve la nave entera.
func estado_danos() -> Dictionary:
	var resumen: Dictionary = danos.resumen()
	resumen["escudo"] = {"dano": 1.0 - (salud.escudo / salud.escudo_max if salud.escudo_max > 0.0 else 0.0),
		"estado": 0, "nombre": "ZONA_ESCUDO", "texto": "ESTADO_ZONA_0"}
	return resumen


## Estrés 0..1 para la sacudida continua de la cámara (turbo, casco bajo, motor tocado, aturdimiento).
func estres() -> float:
	if not activa:
		return 0.0
	var r: Dictionary = DatosColisiones.REALISMO
	var valor: float = 0.0
	if vuelo != null and vuelo.turbo_activo:
		valor = float(r["estres_turbo"])
	if salud != null and salud.vida_max > 0.0 and salud.vida <= salud.vida_max * float(r["estres_casco_umbral"]):
		valor = maxf(valor, float(r["estres_casco"]))
	valor = maxf(valor, danos.estres() * float(r["estres_motor"]))
	if aturdido > 0.0:
		valor = maxf(valor, float(r["estres_aturdido"]))
	# v1.2: los aerofrenos abiertos hacen vibrar la cámara un poco (la cámara aplica la sacudida de Accesibilidad).
	if aerofrenos != null:
		valor = maxf(valor, clampf(aerofrenos.apertura, 0.0, 1.0) * DatosAerofrenos.VIBRACION)
	return valor


func _vigilar() -> void:
	if not is_inside_tree():
		return
	_consulta.transform = Transform3D(Basis.IDENTITY, global_position)
	var dentro: bool = not get_world_3d().direct_space_state.intersect_shape(_consulta, 1).is_empty()
	if dentro:
		_reubicar(&"dentro_geometria")
		return
	if vuelo.modo == Vuelo.RAIL and carril != null:
		var marco: Transform3D = carril.global_transform
		var objetivo: Vector3 = marco * Vector3(vuelo.pos_rail.x, vuelo.pos_rail.y, vuelo.z_rail)
		if global_position.distance_to(objetivo) > RAIL_DESFASE_MAX:
			_reubicar(&"fuera_volumen")
			return
	elif limites != null and limites.fuera_duro(global_position):
		_reubicar(&"fuera_volumen")
		return
	if limites == null or not limites.en_aviso(global_position):
		ultimo_seguro = global_position


func _reubicar(evento: StringName) -> void:
	rebote_vel = Vector3.ZERO
	if mision != null:
		mision.registrar_evento(evento, global_position)
	if vuelo.modo == Vuelo.RAIL and carril != null:
		vuelo.pos_rail = Vector2.ZERO
		vuelo.vel_rail = Vector2.ZERO
		global_position = carril.global_position
	else:
		global_position = ultimo_seguro
		if limites != null:
			vuelo.orientacion = Util3D.mirando(limites.punto_regreso(global_position) - global_position)
			global_basis = vuelo.orientacion


func _al_reparto(al_escudo: float, al_casco: float) -> void:
	Efectos.reparto_nave(self, al_escudo, al_casco)
	if mision == null:
		return
	if al_casco > 0.0:
		equipo.golpe_casco()
		mision.marcador.golpe_casco()
	elif al_escudo > 0.0:
		mision.marcador.golpe_escudo()


func _al_golpe(golpe: Golpe, dano: float) -> void:
	Eventos.jugador_golpeado.emit(golpe, dano)
	Efectos.agregar_trauma(clampf(dano / 40.0, 0.1, 0.6))
	Efectos.golpe_nave(self, golpe, dano)


func _al_morir(golpe: Golpe) -> void:
	activa = false
	visible = false
	collision_layer = 0
	fijacion.blancos.clear()
	Eventos.jugador_muerto.emit()
	Efectos.muerte_nave(self)
	if mision != null:
		mision.jugador_derribado(golpe)
