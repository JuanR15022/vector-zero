class_name Misil
extends Node3D
## Misil guiado (pool de nodos; <= 24 vivos). Persigue a `objetivo` con giro limitado e inercia, revisa el mundo con
## un rayo por tick y explota por proximidad. Falla si se desvía a una bengala o si el blanco ejecuta una maniobra
## evasiva en la ventana de proximidad (barrel roll, giro cerrado/picado o turbo perpendicular).

signal detonado(misil: Misil, posicion: Vector3)
signal fallado(misil: Misil, motivo: StringName, posicion: Vector3)

## Contador global de lanzamientos: los nodos del pool se reutilizan, así que quien quiera distinguir dos
## lanzamientos del mismo nodo (p. ej. el caza que reacciona a tus misiles) usa `id_lanzamiento`.
static var _serie: int = 0

var mision: Mision = null
var id_lanzamiento: int = 0
var activo: bool = false
var bando: int = Capas.BANDO_JUGADOR
var objetivo: Node3D = null
var origen: Node = null
var dano: float = 0.0
## Daño de área al detonar (misiles del jugador: escala como `dano`; 0 = sin área).
var dano_area: float = 0.0
var rapidez: float = 0.0
var rapidez_max: float = 0.0
var aceleracion: float = 0.0
var giro: float = 0.0
var vida: float = 0.0
var proximidad: float = 5.0
var radio_explosion: float = 0.0
var direccion: Vector3 = Vector3.FORWARD
## Rayo contra el mundo y el bando contrario (Capas.BALAS_JUGADOR / BALAS_ENEMIGAS).
var mascara: int = Capas.MUNDO
## Lo que tocó el rayo al detonar (null si fue por proximidad o fin de vida): recibe el impacto directo.
var tocado: Object = null
## Estado de esquiva / contramedida (fase 10): si `perdido`, sigue recto o hacia el señuelo y se autodestruye.
var perdido: bool = false
var desviado_a_bengala: bool = false
var motivo_fallo: StringName = &""
var tipo_secundaria: StringName = &"misil_estandar"
var perforante: bool = false
var _punto_senuelo: Vector3 = Vector3.INF
var _dir_objetivo: Vector3 = Vector3.FORWARD
var _silbido_emitido: bool = false
var _dist_prev: float = INF
## Velocidad lateral en raíl del blanco filtrada (≈0,35 s): la esquiva en raíl exige un cambio de rumbo, no ir de lado.
var _rail_ref: Vector2 = Vector2.ZERO
var _consulta: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
## v1.4 · SIGILO: segundos seguidos sin línea con el blanco (la cobertura la corta) y tick de la revisión escalonada.
var _sin_linea: float = 0.0
var _tick_linea: int = 0


func _ready() -> void:
	var malla: MeshInstance3D = MeshInstance3D.new()
	malla.mesh = Mallas.obtener(&"misil")
	malla.material_override = Materiales.obtener(&"laser_jugador" if bando == Capas.BANDO_JUGADOR else &"misil_enemigo")
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(malla)
	visible = activo


func lanzar(desde: Vector3, dir: Vector3, blanco: Node3D, datos: Dictionary, quien: Node) -> void:
	activo = true
	visible = true
	_serie += 1
	id_lanzamiento = _serie
	global_position = desde
	direccion = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD
	objetivo = blanco
	origen = quien
	tocado = null
	perdido = false
	desviado_a_bengala = false
	motivo_fallo = &""
	_punto_senuelo = Vector3.INF
	_dir_objetivo = direccion
	_silbido_emitido = false
	_dist_prev = INF
	_sin_linea = 0.0
	_tick_linea = id_lanzamiento % DatosSigilo.MISIL_CADA
	_rail_ref = (blanco as Nave).vuelo.vel_rail if blanco is Nave else Vector2.ZERO
	dano = float(datos["dano"])
	dano_area = float(datos.get("dano_area", 0.0))
	rapidez = float(datos["velocidad"])
	rapidez_max = float(datos.get("velocidad_max", rapidez))
	aceleracion = float(datos.get("aceleracion", 0.0))
	giro = float(datos["giro"])
	vida = float(datos["vida"])
	proximidad = float(datos.get("proximidad", 5.0))
	radio_explosion = float(datos.get("radio_explosion", 0.0))
	tipo_secundaria = StringName(datos.get("tipo_secundaria", &"misil_estandar"))
	perforante = bool(datos.get("perforante", false))
	global_basis = Util3D.mirando(direccion)
	# Nodo del pool: sin esto la malla se interpolaba un frame desde donde detonó la vez anterior (con ventana).
	reset_physics_interpolation()


func apagar() -> void:
	activo = false
	visible = false
	objetivo = null
	origen = null
	tocado = null
	perdido = false
	desviado_a_bengala = false
	motivo_fallo = &""
	tipo_secundaria = &"misil_estandar"
	perforante = false
	_punto_senuelo = Vector3.INF


func blanco_valido() -> bool:
	if objetivo == null or not is_instance_valid(objetivo) or not objetivo.is_inside_tree():
		return false
	var salud: Salud = Capas.salud_de(objetivo)
	return salud != null and salud.viva()


func _physics_process(delta: float) -> void:
	if not activo:
		return
	vida -= delta
	rapidez = minf(rapidez_max, rapidez + aceleracion * delta)
	var tiene_blanco: bool = blanco_valido()
	if not perdido or desviado_a_bengala:
		_revisar_bengalas()
	if not perdido and tiene_blanco:
		_revisar_esquiva(delta)
	if not perdido and tiene_blanco:
		_revisar_cobertura(delta)
	if desviado_a_bengala and _punto_senuelo != Vector3.INF:
		direccion = Util3D.girar_hacia(direccion, _punto_senuelo - global_position, giro * 1.35 * delta)
	elif not perdido and tiene_blanco:
		var deseada: Vector3 = (objetivo.global_position - global_position).normalized()
		var k_inercia: float = 1.0 - exp(-float(DatosArmas.ESQUIVA_MISIL["inercia_giro"]) * delta)
		_dir_objetivo = _dir_objetivo.lerp(deseada, k_inercia)
		if _dir_objetivo.length_squared() > 0.0001:
			_dir_objetivo = _dir_objetivo.normalized()
		else:
			_dir_objetivo = deseada
		direccion = Util3D.girar_hacia(direccion, _dir_objetivo, giro * delta)
	var desde: Vector3 = global_position
	var hasta: Vector3 = desde + direccion * rapidez * delta
	_revisar_silbido(hasta)
	if not perdido and tiene_blanco:
		# B-001: proximidad contra todo el segmento recorrido en el tick y en el marco del blanco (se resta su
		# movimiento): un Kamikaze cargando a 243 m/s no se salta la esfera de proximidad.
		var salud: Salud = Capas.salud_de(objetivo)
		var vel_blanco: Variant = objetivo.get("velocidad_mundo")
		var relativo: Vector3 = hasta - (vel_blanco as Vector3 if vel_blanco is Vector3 else Vector3.ZERO) * delta
		var cercano: Vector3 = Geometry3D.get_closest_point_to_segment(objetivo.global_position, desde, relativo)
		if cercano.distance_to(objetivo.global_position) <= proximidad and salud.esquiva <= 0.0:
			_detonar(cercano)
			return
	_consulta.from = desde
	_consulta.to = hasta
	_consulta.collision_mask = mascara
	var choque: Dictionary = get_world_3d().direct_space_state.intersect_ray(_consulta)
	if not choque.is_empty():
		var colisionador: Object = choque["collider"]
		if not (perdido and colisionador == objetivo):
			# Un blanco que está esquivando (barrel roll) deja pasar el misil.
			var salud_tocado: Salud = Capas.salud_de(colisionador)
			if salud_tocado == null or salud_tocado.esquiva <= 0.0:
				tocado = colisionador
				_detonar(choque["position"])
				return
	global_position = hasta
	global_basis = Util3D.mirando(direccion)
	if vida <= 0.0:
		_detonar(global_position)


func _revisar_bengalas() -> void:
	if mision == null or mision.bengalas == null:
		return
	var radio_atrac: float = float(DatosArmas.CONTRAMEDIDAS["radio_atraccion"])
	var cono_atrac: float = float(DatosArmas.CONTRAMEDIDAS["cono_senuelo"])
	var punto: Vector3 = mision.bengalas.senuelo_para(global_position, direccion, bando, radio_atrac, cono_atrac)
	if punto != Vector3.INF:
		# Ya desviado: sigue al señuelo mientras cae (si se apaga, mantiene el último punto conocido).
		_punto_senuelo = punto
		if not desviado_a_bengala:
			desviado_a_bengala = true
			_perder(&"bengala")


func _revisar_esquiva(delta: float) -> void:
	# Cambio de rumbo lateral en raíl respecto a la velocidad lateral filtrada (se mide antes de actualizar el filtro).
	var cambio_rail: float = 0.0
	if objetivo is Nave:
		var vel_r: Vector2 = (objetivo as Nave).vuelo.vel_rail
		cambio_rail = (vel_r - _rail_ref).length()
		var tau: float = maxf(float(DatosArmas.ESQUIVA_MISIL["rail_cambio_tau"]), 0.01)
		_rail_ref = _rail_ref.lerp(vel_r, 1.0 - exp(-delta / tau))
	var hacia: Vector3 = objetivo.global_position - global_position
	var dist: float = hacia.length()
	if dist < 0.01:
		return
	var vel_obj_var: Variant = objetivo.get("velocidad_mundo")
	var vel_obj: Vector3 = vel_obj_var as Vector3 if vel_obj_var is Vector3 else Vector3.ZERO
	var cierre: float = maxf((direccion * rapidez - vel_obj).dot(hacia / dist), 1.0)
	var t_impacto: float = dist / cierre
	var ventana_d: float = float(DatosArmas.ESQUIVA_MISIL["ventana_distancia"])
	var ventana_t: float = float(DatosArmas.ESQUIVA_MISIL["ventana_tiempo"])
	var en_ventana: bool = dist <= ventana_d or (dist <= ventana_d * 1.4 and t_impacto <= ventana_t)
	if not en_ventana:
		return
	if objetivo is Nave:
		var nav: Nave = objetivo as Nave
		if nav.vuelo.esquivando() or nav.vuelo.en_vuelta():
			_perder(&"barrel")
		elif nav.vuelo.modo == Vuelo.LIBRE and nav.vuelo.vel_angular.length() >= float(DatosArmas.ESQUIVA_MISIL["giro_brusco_min"]) and direccion.dot(nav.frente()) < 0.85:
			_perder(&"giro")
		elif nav.vuelo.modo == Vuelo.RAIL and nav.vuelo.vel_rail.length() >= float(DatosArmas.ESQUIVA_MISIL["rail_brusco_min"]) and cambio_rail >= float(DatosArmas.ESQUIVA_MISIL["rail_cambio_min"]):
			_perder(&"giro")
		elif nav.vuelo.turbo_activo and absf(nav.frente().dot(direccion)) <= float(DatosArmas.ESQUIVA_MISIL["turbo_perp_dot_max"]):
			_perder(&"turbo")
	elif objetivo is Enemigo:
		var s_ene: Salud = Capas.salud_de(objetivo)
		if s_ene != null and s_ene.esquiva > 0.0:
			_perder(&"evasion_enemiga")


## v1.4 · SIGILO: el misil ENEMIGO pierde el blanco si la geometría del mundo le corta la línea con la nave
## MISIL_PERDER_T s seguidos (meterse detrás de una roca o en una cueva lo despista). Un rayo cada MISIL_CADA ticks, solo
## en vuelo libre.
func _revisar_cobertura(delta: float) -> void:
	if bando != Capas.BANDO_ENEMIGO or not (objetivo is Nave) or mision == null or not mision.en_libre():
		return
	_tick_linea += 1
	if _tick_linea % DatosSigilo.MISIL_CADA != 0:
		return
	_consulta.from = global_position
	_consulta.to = objetivo.global_position
	_consulta.collision_mask = Capas.MUNDO
	if get_world_3d().direct_space_state.intersect_ray(_consulta).is_empty():
		_sin_linea = 0.0
		return
	_sin_linea += delta * float(DatosSigilo.MISIL_CADA)
	if _sin_linea >= DatosSigilo.MISIL_PERDER_T:
		_perder(&"cobertura")


func _revisar_silbido(pos_siguiente: Vector3) -> void:
	if bando != Capas.BANDO_ENEMIGO or _silbido_emitido or mision == null or mision.nave == null or not mision.nave.activa:
		return
	var d_nav: float = pos_siguiente.distance_to(mision.nave.global_position)
	if d_nav <= float(DatosArmas.ESQUIVA_MISIL["distancia_silbido"]) and (perdido or d_nav > _dist_prev):
		_silbido_emitido = true
		Sonido.efecto(&"misil_silbido", pos_siguiente)
		Dispositivos.vibrar(&"misil_cerca", clampf(1.0 - d_nav / 30.0, 0.4, 1.0))
	_dist_prev = d_nav


func _perder(motivo: StringName) -> void:
	if perdido:
		return
	perdido = true
	motivo_fallo = motivo
	vida = minf(vida, float(DatosArmas.ESQUIVA_MISIL["vida_perdido"]))
	fallado.emit(self, motivo, global_position)


func _detonar(posicion: Vector3) -> void:
	global_position = posicion
	_danar_destructibles(posicion)
	detonado.emit(self, posicion)
	apagar()


## v1.2: el misil del jugador rompe obstáculos destructibles: impacto directo (`dano`) al que tocó y daño de área al resto.
func _danar_destructibles(posicion: Vector3) -> void:
	if bando != Capas.BANDO_JUGADOR or perdido or dano <= 0.0:
		return
	if tocado is Destructible and (tocado as Destructible).entero():
		var directo: Golpe = Golpe.new(dano, Golpe.MISIL, origen, posicion)
		directo.bando = Capas.BANDO_JUGADOR
		(tocado as Destructible).salud.recibir(directo)
	Destructible.explosion_en(posicion, maxf(radio_explosion, DatosDestructibles.MISIL_RADIO_MIN), maxf(dano_area, dano * 0.5), origen, tocado)
