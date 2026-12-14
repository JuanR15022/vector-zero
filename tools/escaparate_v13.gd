extends Node
## v1.3 · Paquete M · ESCAPARATE DE ACCIÓN con VENTANA: provoca por código cada momento clave de la v1.2/v1.3 en el juego
## real (src/main.tscn dentro de un SubViewport del tamaño exacto pedido, como tools/escaparate_ui.gd) y guarda capturas
## numeradas; o graba un clip con el modo de película de Godot. Nunca toca el guardado (progreso de muestra en memoria,
## Guardado.persistir = false; tools/capturas_v13.sh además aísla APPDATA). La ventana se abre, captura y se cierra sola.
##
## Uso (mejor con tools/capturas_v13.sh, que pone APPDATA aislado y arma la línea de Godot):
##   godot --path . --windowed --resolution 960x540 --position 0,0 tools/escaparate_v13.tscn -- \
##       --salida=<carpeta absoluta> --res=1920x1080 [--solo=choque,zonas,...] [--jpg] [--lado]
##   Clip de video (la ventana ES el cuadro: --resolution 1280x720):
##   godot --path . --windowed --resolution 1280x720 --fixed-fps 60 --write-movie <archivo.avi> tools/escaparate_v13.tscn -- \
##       --video=choque --res=1280x720
## Grupos (en orden): menu, choque, zonas, enemigos, destructible, freno, foco, caceria, codigo, combate, subtitulos,
##   pausa, diario, accesibilidad, selector, hangar, records, logros, cine.
## --lado: en los choques, además de la cámara de persecución, una cámara fija de lado (para juzgar si atraviesa o rebota raro).
## --video=<grupo>: graba solo ese grupo, sin capturas, con el tiempo de juego (cada fotograma = 1/60 s) y con sonido.
##   Clips de la pasada v1.3: choque, danos (zonas + enemigos), destructible, freno, combate, codigo.

const BASE_ALTO: float = 1080.0

var _salida: String = "res://logs/capturas/v13"
var _solo: PackedStringArray = []
var _res: Vector2i = Vector2i(1920, 1080)
var _jpg: bool = false
var _lado: bool = false
var _video: String = ""
var _vista: SubViewport = null
var _flujo: Flujo = null
var _ctl: ControlGuion = null
var _cam_lado: Camera3D = null
var _num: int = 0
var _limpiador: Limpiador = null


## Fuente de control con guion: el escaparate rellena los campos y la nave los lee como si fuera el jugador.
class ControlGuion extends ControlFuente:
	var apuntar_a: Vector3 = Vector3.INF

	func _init() -> void:
		habilidad_auto = false

	func actualizar(_delta: float, nave: Nave) -> void:
		if apuntar_a == Vector3.INF or nave == null:
			return
		# Gira hacia el punto con el stick (como lo haría un piloto), sin tocar la física.
		var local: Vector3 = nave.basis_vuelo().inverse() * (apuntar_a - nave.global_position)
		ejes = Vector2(clampf(local.x / maxf(-local.z, 8.0) * 3.0, -1.0, 1.0), clampf(local.y / maxf(-local.z, 8.0) * 3.0, -1.0, 1.0))


## Hace avanzar una cacería creada por el escaparate.
class Avanzador extends Node:
	var caceria: Caceria = null

	func _physics_process(delta: float) -> void:
		if caceria != null:
			caceria.avanzar(delta)


## Retira cada tick los enemigos que no puso el escaparate (las oleadas de la zona ensucian las escenas de laboratorio).
class Limpiador extends Node:
	var mision: Mision = null
	var propios: Array[Enemigo] = []

	func _physics_process(_delta: float) -> void:
		if mision == null or not is_instance_valid(mision):
			return
		for e: Enemigo in mision.enemigos.duplicate():
			if is_instance_valid(e) and not e in propios and e.vivo():
				e.retirar()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_correr")


func _correr() -> void:
	for argumento: String in OS.get_cmdline_user_args():
		if argumento.begins_with("--salida="):
			_salida = argumento.get_slice("=", 1)
		elif argumento.begins_with("--solo="):
			_solo = argumento.get_slice("=", 1).split(",")
		elif argumento.begins_with("--res="):
			var partes: PackedStringArray = argumento.get_slice("=", 1).split("x")
			_res = Vector2i(partes[0].to_int(), partes[1].to_int())
		elif argumento == "--jpg":
			_jpg = true
		elif argumento == "--lado":
			_lado = true
		elif argumento.begins_with("--video="):
			_video = argumento.get_slice("=", 1)
			# "danos" = daño por zonas + enemigos que humean y caen en espiral (un solo clip).
			_solo = PackedStringArray(["zonas", "enemigos"]) if _video == "danos" else PackedStringArray([_video])
	if _video.is_empty():
		DirAccess.make_dir_recursive_absolute(_salida)
		AudioServer.set_bus_mute(0, true)
	Guardado.persistir = false
	Guardado.datos["progreso"] = _progreso_muestra()
	Guardado.datos["tutoriales"] = {}
	Juego.modo = &"campana"
	Juego.dificultad = &"normal"
	Juego.nave_elegida = &"vector"
	Dispositivos._cambiar(Dispositivos.TECLADO, 0)
	var contenedor: SubViewportContainer = SubViewportContainer.new()
	contenedor.stretch = false
	contenedor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(contenedor)
	_vista = SubViewport.new()
	_vista.size = _res
	if not _video.is_empty():
		# Película: la ventana graba lo que muestra; la vista llena la ventana (lienzo base 1920x1080 escalado al cuadro).
		contenedor.stretch = true
	_vista.size_2d_override = Vector2i(roundi(BASE_ALTO * float(_res.x) / float(_res.y)), int(BASE_ALTO))
	_vista.size_2d_override_stretch = true
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vista.audio_listener_enable_3d = true
	contenedor.add_child(_vista)
	var principal: Node = (load("res://src/main.tscn") as PackedScene).instantiate()
	_vista.add_child(principal)
	await get_tree().process_frame
	_flujo = principal.get_node("Flujo") as Flujo
	await _esperar(1.6)
	if _toca("menu"):
		await _grupo_menu()
	for grupo: String in ["choque", "zonas", "enemigos", "destructible", "freno", "foco"]:
		if _toca(grupo):
			await _grupo_libre(grupo)
	if _toca("caceria"):
		await _grupo_caceria()
	if _toca("codigo"):
		await _grupo_codigo()
	if _toca("combate"):
		await _grupo_combate()
	if _toca("subtitulos"):
		await _grupo_subtitulos()
	if _toca("pausa") or _toca("diario"):
		await _grupo_pausa()
	if _toca("accesibilidad"):
		_flujo._abrir_opciones()
		await _esperar(1.0)
		_flujo._opciones._mostrar_tab(&"accesibilidad")
		await _esperar(0.6)
		await _capturar("accesibilidad")
	if _toca("selector"):
		_flujo._abrir_selector(&"campana")
		await _esperar(1.4)
		await _capturar("selector_campana")
	if _toca("hangar"):
		await _grupo_hangar()
	if _toca("records"):
		Guardado.datos["caceria"] = {"cobradas": [], "records": {"m1": {"tiempo": 61.2}, "m2": {"tiempo": 83.4}}}
		_flujo._abrir_records()
		await _esperar(1.0)
		_flujo._records.elegir_tabla(&"caceria")
		await _esperar(0.5)
		await _capturar("records_caceria")
	if _toca("logros"):
		_flujo._abrir_menu()
		await _esperar(0.8)
		_flujo._menu._abrir_logros()
		await _esperar(1.2)
		await _capturar("logros")
		_flujo._menu._cerrar_logros()
	if _toca("cine"):
		await _grupo_cine()
	get_tree().quit(0)


# --- Menú ----------------------------------------------------------------------------------------------------------

func _grupo_menu() -> void:
	_flujo._abrir_menu()
	await _esperar(2.5)
	await _capturar("menu")
	await _esperar(3.0)
	await _capturar("menu_b")


# --- Escenas de vuelo libre en M1 (zona abierta, sin enemigos propios) ---------------------------------------------

func _mision() -> Mision:
	return _flujo._mision


func _lanzar_libre(id: StringName = &"m1") -> Mision:
	if _flujo._mision != null:
		_flujo._quitar_mision()
		await _esperar(0.3)
	_flujo._abrir_menu()
	await _esperar(0.3)
	Juego.modo = &"vuelo_libre"
	_flujo._lanzar(id)
	await _esperar_mision()
	var mision: Mision = _mision()
	_tomar_control(mision)
	Juego.modo = &"campana"
	await _esperar(1.0)
	return mision


func _tomar_control(mision: Mision) -> void:
	_ctl = ControlGuion.new()
	_ctl.name = "ControlGuion"
	mision.add_child(_ctl)
	mision.nave.control = _ctl
	mision.overshoot.sin_tutorial = false
	_limpiador = Limpiador.new()
	_limpiador.name = "Limpiador"
	_limpiador.mision = mision
	mision.add_child(_limpiador)


func _grupo_libre(grupo: String) -> void:
	var mision: Mision = await _lanzar_libre()
	if mision == null:
		push_error("escaparate_v13: la misión no arrancó")
		return
	match grupo:
		"choque":
			await _escena_choques(mision)
		"zonas":
			await _escena_zonas(mision)
		"enemigos":
			await _escena_enemigos(mision)
		"destructible":
			await _escena_destructible(mision)
		"freno":
			await _escena_freno(mision)
		"foco":
			await _escena_foco(mision)


## Coloca la nave en 'donde' mirando a 'mira' a la velocidad de crucero; la cámara se recoloca detrás.
func _colocar(mision: Mision, donde: Vector3, mira: Vector3, rapidez: float = -1.0) -> void:
	var nave: Nave = mision.nave
	mision.campo.activar_cerca(donde)
	nave.global_position = donde
	nave.vuelo.orientacion = Util3D.mirando(mira - donde)
	nave.vuelo.vel_angular = Vector2.ZERO
	nave.vuelo.velocidad = float(nave.datos["velocidad_base"]) if rapidez < 0.0 else rapidez
	nave.global_basis = nave.vuelo.orientacion
	nave.ultimo_seguro = donde
	nave.aturdido = 0.0
	nave.reset_physics_interpolation()
	mision.camara.ajustar_a_nave()
	_ctl.ejes = Vector2.ZERO
	_ctl.apuntar_a = Vector3.INF
	_ctl.disparo = false
	_ctl.freno = false
	_ctl.misil = false
	_ctl.turbo = false


func _sanar(mision: Mision) -> void:
	var nave: Nave = mision.nave
	nave.salud.configurar(float(nave.datos["vida"]), float(nave.datos["escudo"]), float(nave.datos["escudo_espera"]),
		float(nave.datos["escudo_recarga"]))
	nave.danos.reparar_todo()


## Roca normal (no destructible) de radio razonable, dentro de la zona, con hueco libre delante para llegar.
func _buscar_roca(mision: Mision, radio_min: float, radio_max: float, aproximacion: float) -> Dictionary:
	var nave: Nave = mision.nave
	var mejor: Dictionary = {}
	var mejor_d: float = INF
	var campo: CampoAsteroides = mision.campo
	for i: int in range(campo.rocas.size()):
		if campo._roca_destructible.size() > i and campo._roca_destructible[i] == 1:
			continue
		var roca: Vector4 = campo.rocas[i]
		if roca.w < radio_min or roca.w > radio_max:
			continue
		var centro: Vector3 = Vector3(roca.x, roca.y, roca.z)
		var d: float = centro.distance_to(nave.global_position)
		if d > 1400.0 or d >= mejor_d:
			continue
		if nave.limites != null and nave.limites.en_aviso(centro):
			continue
		# Hueco libre en la dirección de llegada (desde la nave hacia la roca).
		var dir: Vector3 = (nave.global_position - centro).normalized()
		var inicio: Vector3 = centro + dir * (roca.w * 1.8 + aproximacion)
		if campo.ocupado(inicio, 25.0) or campo.ocupado(centro + dir * (roca.w * 1.8 + aproximacion * 0.5), 18.0):
			continue
		mejor = {"centro": centro, "radio": roca.w, "dir": dir, "inicio": inicio, "i": i}
		mejor_d = d
	return mejor


func _escena_choques(mision: Mision) -> void:
	var roca: Dictionary = _buscar_roca(mision, 10.0, 34.0, 70.0)
	if roca.is_empty():
		push_error("escaparate_v13: no hay roca para el choque")
		return
	var centro: Vector3 = roca["centro"]
	var dir: Vector3 = roca["dir"]
	var radio: float = roca["radio"]
	print("roca para choques: radio %.1f en %s" % [radio, centro])
	for camara_lado: bool in ([false, true] if _lado else [false]):
		# 1. Golpe frontal a velocidad de crucero.
		_sanar(mision)
		_colocar(mision, roca["inicio"], centro)
		await _secuencia("choque_frontal" + ("_lado" if camara_lado else ""), mision, 2.6, 0.1, camara_lado, centro)
		# 2. Roce rasante a ~12°: apunta a un punto del borde de la roca.
		_sanar(mision)
		var lateral: Vector3 = dir.cross(Vector3.UP).normalized()
		if lateral.length_squared() < 0.1:
			lateral = dir.cross(Vector3.RIGHT).normalized()
		var borde: Vector3 = centro + lateral * radio * 1.05
		var rumbo: Vector3 = (-dir * cos(deg_to_rad(12.0)) - lateral * sin(deg_to_rad(12.0))).normalized()
		var inicio_roce: Vector3 = borde - rumbo * 90.0
		_colocar(mision, inicio_roce, inicio_roce + rumbo * 100.0)
		await _secuencia("choque_roce" + ("_lado" if camara_lado else ""), mision, 2.6, 0.1, camara_lado, borde)
		# 3. Atasco: el piloto insiste contra la roca (el morro vuelve a apuntarle cada tick) hasta que se libera sola.
		_sanar(mision)
		_colocar(mision, centro + dir * (radio * 1.8 + 30.0), centro)
		_ctl.apuntar_a = centro
		await _secuencia("choque_atasco" + ("_lado" if camara_lado else ""), mision, 3.2, 0.2, camara_lado, centro)
		_ctl.apuntar_a = Vector3.INF
	print("choques: %d · liberaciones: %d · eventos %s" % [mision.nave.choques, mision.nave.liberaciones, str(mision.eventos)])


## Capturas cada 'paso' s durante 'duracion' s (desde la cámara de persecución o una fija de lado).
func _secuencia(nombre: String, mision: Mision, duracion: float, paso: float, de_lado: bool, hacia: Vector3 = Vector3.INF) -> void:
	if de_lado:
		_poner_camara_lado(mision, hacia)
	var t: float = 0.0
	var i: int = 0
	while t < duracion:
		if not _video.is_empty():
			await _esperar(duracion)
			break
		await _capturar("%s_%02d" % [nombre, i])
		await _esperar(paso)
		t += paso
		i += 1
	if de_lado:
		_quitar_camara_lado(mision)


## Cámara fija de lado que encuadra la nave y el punto 'hacia' (la roca), perpendicular a la trayectoria.
func _poner_camara_lado(mision: Mision, hacia: Vector3) -> void:
	var nave: Nave = mision.nave
	var frente: Vector3 = nave.frente()
	var lado: Vector3 = frente.cross(Vector3.UP).normalized()
	var destino: Vector3 = hacia if hacia != Vector3.INF else nave.global_position + frente * 90.0
	var foco: Vector3 = nave.global_position.lerp(destino, 0.62)
	var tramo_visto: float = nave.global_position.distance_to(destino)
	_cam_lado = Camera3D.new()
	_cam_lado.fov = 50.0
	_cam_lado.far = 4000.0
	mision.add_child(_cam_lado)
	_cam_lado.global_position = foco + lado * maxf(60.0, tramo_visto * 0.9) + Vector3.UP * 10.0
	_cam_lado.look_at(foco, Vector3.UP)
	_cam_lado.current = true


func _quitar_camara_lado(mision: Mision) -> void:
	if _cam_lado != null:
		_cam_lado.queue_free()
		_cam_lado = null
	mision.camara.current = true


## Daño en cada zona: golpes al casco desde cada lado hasta humo, fuego y una zona destruida (pieza que se desprende).
func _escena_zonas(mision: Mision) -> void:
	var nave: Nave = mision.nave
	_sanar(mision)
	_colocar(mision, nave.global_position, nave.global_position + nave.frente() * 100.0, 30.0)
	nave.salud.salvaguarda = false
	var vida_max: float = nave.salud.vida_max
	var orden: Array[StringName] = [DatosDanoZonas.ALA_IZQ, DatosDanoZonas.MOTOR, DatosDanoZonas.ALA_DER, DatosDanoZonas.CABINA]
	var objetivo: Dictionary = {DatosDanoZonas.ALA_IZQ: 1.05, DatosDanoZonas.MOTOR: 0.75, DatosDanoZonas.ALA_DER: 0.4, DatosDanoZonas.CABINA: 0.2}
	for zona: StringName in orden:
		var local: Vector3 = (DatosDanoZonas.PUNTOS[zona] as Vector3) * 2.0
		var intentos: int = 0
		while nave.danos.valor(zona) < float(objetivo[zona]) and intentos < 60:
			intentos += 1
			nave.salud.escudo = 0.0
			nave.salud.iframes = 0.0
			nave.salud.vida = maxf(nave.salud.vida, vida_max * 0.6)
			var golpe: Golpe = Golpe.new(vida_max * 0.06, Golpe.LASER, null, nave.global_transform * local)
			golpe.bando = Capas.BANDO_ENEMIGO
			nave.salud.recibir(golpe)
			await _esperar(0.12)
		print("zona %s: %.2f (estado %d)" % [zona, nave.danos.valor(zona), nave.danos.estado(zona)])
		if zona == DatosDanoZonas.ALA_IZQ:
			await _esperar(0.25)
			await _capturar("zonas_ala_destruida_pieza")
	nave.salud.vida = vida_max * 0.35
	await _esperar(1.2)
	await _capturar("zonas_humo_fuego")
	await _esperar(1.0)
	await _poner_camara_cerca(mision, Vector3(-1.0, 0.35, 0.6), 16.0)
	await _esperar(0.5)
	await _capturar("zonas_cerca")
	_quitar_camara_lado(mision)
	await _esperar(0.2)
	nave.salud.salvaguarda = bool(nave.datos.get("salvaguarda", false))
	# Reparación (recogible): cartel y zonas que se limpian.
	mision.soltar_recogible(&"reparacion", nave.global_position + nave.frente() * 14.0)
	await _esperar(0.6)
	await _capturar("zonas_reparacion")
	_sanar(mision)


## Cámara fija cerca de la nave (dirección local 'desde', a 'distancia' m), mirándola.
func _poner_camara_cerca(mision: Mision, desde: Vector3, distancia: float) -> void:
	var nave: Nave = mision.nave
	_cam_lado = Camera3D.new()
	_cam_lado.fov = 50.0
	_cam_lado.far = 4000.0
	nave.add_child(_cam_lado)
	_cam_lado.position = desde.normalized() * distancia
	_cam_lado.look_at(nave.global_position, nave.global_basis.y)
	_cam_lado.current = true
	await get_tree().process_frame


func _crear_enemigo(mision: Mision, tipo: StringName, donde: Vector3, mira: Vector3) -> Enemigo:
	var e: Enemigo = mision.crear_enemigo(tipo, Transform3D(Util3D.mirando(mira - donde), donde), mision.tramo)
	if _limpiador != null and e != null:
		_limpiador.propios.append(e)
	return e


func _danar_enemigo(e: Enemigo, fraccion_restante: float) -> void:
	if e == null or not is_instance_valid(e) or not e.vivo():
		return
	var objetivo: float = e.salud.vida_max * fraccion_restante
	var golpe: Golpe = Golpe.new(maxf(0.0, e.salud.vida - objetivo) + e.salud.escudo, Golpe.LASER, null, e.global_position)
	golpe.bando = Capas.BANDO_JUGADOR
	e.salud.recibir(golpe)


## Caza que humea (vida baja), pierde una pieza y, al derribarlo, cae en espiral con humo y revienta. El caza queda quieto
## (sin IA) para poder mirarlo de cerca con una cámara fija; después, un derribo visto desde la cámara de persecución.
func _escena_enemigos(mision: Mision) -> void:
	var nave: Nave = mision.nave
	nave.salud.inmortal = true
	_colocar(mision, nave.global_position, nave.global_position + nave.frente() * 100.0, 4.0)
	var frente: Vector3 = nave.frente()
	var lado: Vector3 = nave.basis_vuelo().x
	var donde: Vector3 = nave.global_position + frente * 60.0 + lado * 8.0 + Vector3.UP * 4.0
	var caza: Enemigo = _crear_enemigo(mision, &"caza", donde, donde + lado * 50.0)
	await _esperar(0.3)
	caza.set_physics_process(false)
	_danar_enemigo(caza, 0.42)
	await _esperar(0.4)
	_danar_enemigo(caza, 0.3)
	_cam_lado = Camera3D.new()
	_cam_lado.fov = 50.0
	_cam_lado.far = 4000.0
	mision.add_child(_cam_lado)
	_cam_lado.global_position = caza.global_position - lado * 4.0 + frente * 18.0 + Vector3.UP * 6.0
	_cam_lado.look_at(caza.global_position, Vector3.UP)
	_cam_lado.current = true
	await _esperar(1.2)
	await _capturar("enemigos_humo_pieza")
	_cam_lado.global_position = caza.global_position - frente * 26.0 + lado * 30.0 + Vector3.UP * 8.0
	_cam_lado.look_at(caza.global_position + Vector3.DOWN * 8.0, Vector3.UP)
	caza.set_physics_process(true)
	_danar_enemigo(caza, 0.0)
	for i: int in range(8):
		await _esperar(0.13)
		await _capturar("enemigos_espiral_%02d" % i)
	_quitar_camara_lado(mision)
	# Derribo visto por el jugador.
	_colocar(mision, nave.global_position, nave.global_position + nave.frente() * 100.0, 20.0)
	var otro_pos: Vector3 = nave.global_position + nave.frente() * 75.0 + Vector3.UP * 5.0
	var otro: Enemigo = _crear_enemigo(mision, &"caza", otro_pos, otro_pos + nave.basis_vuelo().x * 60.0)
	await _esperar(0.4)
	_danar_enemigo(otro, 0.0)
	for i: int in range(4):
		await _esperar(0.2)
		await _capturar("enemigos_derribo_%02d" % i)
	nave.salud.inmortal = false


func _escena_destructible(mision: Mision) -> void:
	var nave: Nave = mision.nave
	var mejor: Destructible = null
	var mejor_d: float = INF
	for d: Destructible in mision.campo.destructibles:
		if not d.entero() or d.radio < 6.0:
			continue
		var dist: float = d.global_position.distance_to(nave.global_position)
		if dist < mejor_d and (nave.limites == null or not nave.limites.en_aviso(d.global_position)):
			mejor = d
			mejor_d = dist
	if mejor == null:
		push_error("escaparate_v13: no hay destructible")
		return
	var dir: Vector3 = (nave.global_position - mejor.global_position).normalized()
	var inicio: Vector3 = mejor.global_position + dir * (mejor.radio * 2.0 + 75.0)
	_colocar(mision, inicio, mejor.global_position, 4.0)
	print("destructible %s radio %.1f vida %.0f" % [mejor.tipo, mejor.radio, mejor.salud.vida_max])
	await _esperar(0.8)
	await _capturar("destructible_entero")
	var golpe: Golpe = Golpe.new(mejor.salud.vida_max * 0.55, Golpe.LASER, nave, mejor.global_position + dir * mejor.radio)
	mejor.salud.recibir(golpe)
	await _esperar(0.5)
	await _capturar("destructible_agrietado")
	_ctl.disparo = true
	_ctl.apuntar_a = mejor.global_position
	var limite: float = 6.0
	while mejor.entero() and limite > 0.0:
		await _esperar(0.1)
		limite -= 0.1
	_ctl.disparo = false
	for i: int in range(6):
		await _capturar("destructible_rotura_%02d" % i)
		await _esperar(0.18)
	await _esperar(0.8)
	await _capturar("destructible_polvo")


## Aerofrenos con un perseguidor en la ventana: indicador del HUD, "¡FRENA!", el caza que se pasa y el número flotante.
func _escena_freno(mision: Mision) -> void:
	var nave: Nave = mision.nave
	nave.salud.inmortal = true
	# 1. Aerofrenos de cerca (abiertos del todo) y desde la cámara de persecución.
	_colocar(mision, nave.global_position, nave.global_position + nave.frente() * 100.0)
	_ctl.freno = true
	await _esperar(0.9)
	await _capturar("freno_persecucion")
	await _poner_camara_cerca(mision, Vector3(-0.8, 0.45, 1.0), 13.0)
	await _esperar(0.3)
	await _capturar("freno_cerca_atras")
	_quitar_camara_lado(mision)
	await _poner_camara_cerca(mision, Vector3(1.0, 0.25, -0.15), 12.0)
	await _esperar(0.3)
	await _capturar("freno_cerca_lado")
	_quitar_camara_lado(mision)
	_ctl.freno = false
	await _esperar(1.0)
	# 2. Overshoot: un caza a la cola, la ventana se abre (aviso ¡FRENA!) y al frenar se pasa por delante.
	mision.overshoot.prob_forzada = 1.0
	var frente: Vector3 = nave.frente()
	var donde: Vector3 = nave.global_position - frente * 70.0 + Vector3.UP * 3.0
	var caza: Enemigo = _crear_enemigo(mision, &"caza", donde, nave.global_position)
	var espera: float = 0.0
	while not mision.overshoot.ventana_abierta() and espera < 4.0:
		await _esperar(0.05)
		espera += 0.05
	print("ventana abierta: %s tras %.2f s (dist %.1f)" % [mision.overshoot.ventana_abierta(), espera, mision.overshoot.distancia])
	await _esperar(0.25)
	await _capturar("overshoot_ventana_frena")
	_ctl.freno = true
	await _esperar(0.25)
	if caza != null and is_instance_valid(caza) and caza.sobrepaso == null and mision.overshoot.intentos == 0:
		print("el perseguidor no reaccionó solo: se fuerza el sobrepaso")
		mision.overshoot.resolver(caza, true)
	for i: int in range(6):
		await _capturar("overshoot_pasada_%02d" % i)
		await _esperar(0.15)
	_ctl.freno = false
	await _esperar(0.6)
	await _capturar("overshoot_despues")
	if not _video.is_empty():
		# Segunda pasada para el clip (otro perseguidor, frenazo perfecto) y unos segundos de vuelo.
		await _esperar(1.5)
		var otro_pos: Vector3 = nave.global_position - nave.frente() * 45.0 + Vector3.UP * 2.0
		var otro: Enemigo = _crear_enemigo(mision, &"caza", otro_pos, nave.global_position)
		await _esperar(0.6)
		_ctl.freno = true
		await _esperar(0.3)
		if otro != null and is_instance_valid(otro) and otro.sobrepaso == null:
			mision.overshoot.resolver(otro, true)
		await _esperar(1.6)
		_ctl.freno = false
		_ctl.disparo = true
		await _esperar(2.5)
		_ctl.disparo = false
		await _esperar(1.0)
	print("overshoots: %d intentos %d" % [mision.overshoot.overshoots, mision.overshoot.intentos])
	nave.salud.inmortal = false


## Cámara lenta al fijar: blancos delante, misil mantenido.
func _escena_foco(mision: Mision) -> void:
	var nave: Nave = mision.nave
	nave.salud.inmortal = true
	_colocar(mision, nave.global_position, nave.global_position + nave.frente() * 100.0, 30.0)
	var frente: Vector3 = nave.frente()
	var lado: Vector3 = nave.basis_vuelo().x
	for k: int in range(3):
		var donde: Vector3 = nave.global_position + frente * (140.0 + 20.0 * float(k)) + lado * (float(k) - 1.0) * 30.0
		_crear_enemigo(mision, &"caza", donde, donde + lado * 60.0)
	await _esperar(0.5)
	_ctl.misil = true
	await _esperar(1.2)
	await _capturar("foco_camara_lenta")
	await _esperar(0.8)
	await _capturar("foco_camara_lenta_b")
	_ctl.misil = false
	await _esperar(1.5)
	await _capturar("foco_misiles")
	nave.salud.inmortal = false


func _grupo_caceria() -> void:
	# Cacería en la zona abierta de M1 (como el desafío de vuelo libre): una presa novata que huye hacia su salida.
	var mision: Mision = await _lanzar_libre()
	if mision == null:
		return
	var zona: TramoArena = mision.tramo_actual as TramoArena
	if zona == null:
		print("cacería: el tramo actual no es una zona abierta")
		return
	var caceria: Caceria = Caceria.new()
	caceria.configurar(mision, zona, &"novato", {})
	var avanzador: Avanzador = Avanzador.new()
	avanzador.caceria = caceria
	mision.add_child(avanzador)
	var presa: EnemigoCaza = caceria.lanzar()
	print("cacería lanzada: ", presa != null)
	if presa != null:
		_ctl.apuntar_a = presa.global_position
	for i: int in range(3):
		await _esperar(1.5)
		if presa != null and is_instance_valid(presa):
			_ctl.apuntar_a = presa.global_position
		await _capturar("caceria_presa_%02d" % i)
	_ctl.apuntar_a = Vector3.INF
	avanzador.queue_free()


func _lanzar_campana(id: StringName) -> Mision:
	if _flujo._mision != null:
		_flujo._quitar_mision()
		await _esperar(0.3)
	_flujo._abrir_menu()
	await _esperar(0.3)
	Juego.modo = &"campana"
	_flujo._lanzar(id)
	await _esperar_mision()
	return _mision()


func _grupo_codigo() -> void:
	var mision: Mision = await _lanzar_campana(&"m1")
	if mision == null:
		return
	await _esperar(4.0)
	_flujo._alternar_pausa()
	await _esperar(0.6)
	_flujo._pausa._abrir_codigo()
	await _esperar(0.5)
	for letra: String in "juanjose":
		_flujo._pausa._codigo.escribir(letra)
	await _esperar(0.3)
	await _capturar("codigo_teclado")
	_flujo._pausa._codigo.confirmar()
	var tiempos: Array[float] = [0.5, 1.3, 2.2, 3.0, 3.75, 4.3, 5.0]
	var antes: float = 0.0
	for i: int in range(tiempos.size()):
		await _esperar(tiempos[i] - antes)
		antes = tiempos[i]
		await _capturar("codigo_anim_%02d" % i)
	await _esperar(1.0)
	await _capturar("codigo_pausa_activo")
	_flujo._alternar_pausa()
	await _esperar(1.5)
	await _capturar("codigo_hud_modo_prueba")
	ModoPrueba.desactivar(mision)


## Combate normal de M1 (campaña, raíl) con radio y subtítulos: el bot pilota para que haya acción de verdad.
func _grupo_combate() -> void:
	var mision: Mision = await _lanzar_campana(&"m1")
	if mision == null:
		return
	var bot: ControlBot = ControlBot.new()
	bot.name = "BotEscaparate"
	mision.add_child(bot)
	mision.nave.control = bot
	mision.nave.salud.inmortal = true
	if not _video.is_empty():
		await _esperar(24.0)
		return
	for i: int in range(6):
		await _esperar(3.0)
		await _capturar("combate_m1_%02d" % i)


func _grupo_subtitulos() -> void:
	var mision: Mision = await _lanzar_campana(&"m1")
	if mision == null:
		return
	await _esperar(5.0)
	for combo: Array in [[100, false], [130, false], [150, false], [150, true]]:
		Ajustes.valores["subtitulos_tamano"] = combo[0]
		Ajustes.valores["subtitulos_fondo"] = combo[1]
		Radio.vaciar()
		Radio.decir(&"clara", "RADIO_M1_002", 4.0)
		await _esperar(0.8)
		await _capturar("subtitulos_%d%s" % [combo[0], "_fondo" if combo[1] else ""])
	Ajustes.valores["subtitulos_tamano"] = 100
	Ajustes.valores["subtitulos_fondo"] = false


func _grupo_pausa() -> void:
	var mision: Mision = await _lanzar_campana(&"m1")
	if mision == null:
		return
	await _esperar(5.0)
	_flujo._alternar_pausa()
	await _esperar(0.8)
	await _capturar("pausa_mapa")
	_flujo._pausa._abrir_diario()
	await _esperar(0.9)
	await _capturar("diario_pausa")
	_flujo._pausa._cerrar_diario()
	_flujo._alternar_pausa()
	await _esperar(0.4)
	_flujo._quitar_mision()
	_flujo._abrir_diario()
	await _esperar(1.0)
	await _capturar("diario_menu")


func _grupo_hangar() -> void:
	_flujo._abrir_hangar()
	await _esperar(1.4)
	_flujo._hangar._mostrar_tab(&"naves")
	await _esperar(1.0)
	await _capturar("hangar_naves")
	await _pulsar(&"ui_down", 1)
	await _esperar(0.6)
	await _capturar("hangar_naves_b")


func _grupo_cine() -> void:
	for id: StringName in [&"brief_m1", &"cierre_m1", &"hangar_m1"]:
		_flujo._reproducir_cinematica(id, func() -> void: pass, true)
		await _esperar(3.0)
		await _capturar("cine_%s" % id)
		_flujo._cinematica.ir_a_tiempo(DatosCinematicas.duracion_total(id) * 0.6)
		await _esperar(1.5)
		await _capturar("cine_%s_b" % id)
		_flujo._quitar_cinematica()
		await _esperar(0.3)


# --- Utilidades ----------------------------------------------------------------------------------------------------

func _progreso_muestra() -> Dictionary:
	var p: Dictionary = Progreso.nuevo()
	p["creditos"] = 12400
	p["armas"] = ["laser_estandar", "misil_estandar", "canon_rafaga", "pulso_rebote", "canon_nova", "misil_enjambre"]
	p["pilotos"] = ["mateo", "clara"]
	p["pinturas"] = ["estandar", "ambar", "artico"]
	return p


func _esperar_mision() -> void:
	var limite: int = Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < limite and (_flujo._mision == null or not _flujo._mision.construccion_lista or _flujo._cargando):
		await get_tree().process_frame
	await _esperar(0.2)
	while Time.get_ticks_msec() < limite and Precalentado.ocupado():
		await get_tree().process_frame
	await _esperar(0.5)


func _toca(grupo: String) -> bool:
	return _solo.is_empty() or grupo in _solo


## Espera 'segundos' de juego SIN escalar (la cámara lenta no la alarga): con película, cada fotograma es 1/60 s.
func _esperar(segundos: float) -> void:
	var pelicula: bool = not _video.is_empty()
	var fin: int = Time.get_ticks_msec() + int(segundos * 1000.0)
	var cuadros: int = int(ceil(segundos * 60.0))
	while (cuadros > 0) if pelicula else (Time.get_ticks_msec() < fin):
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		await get_tree().process_frame
		cuadros -= 1


func _pulsar(accion: StringName, veces: int = 1) -> void:
	for _i: int in range(veces):
		var evento: InputEventAction = InputEventAction.new()
		evento.action = accion
		evento.pressed = true
		_vista.push_input(evento)
		await get_tree().process_frame
		var suelta: InputEventAction = InputEventAction.new()
		suelta.action = accion
		suelta.pressed = false
		_vista.push_input(suelta)
		await _esperar(0.12)


## Guarda la vista con un número de orden delante. En modo video no captura nada.
func _capturar(nombre: String) -> void:
	if not _video.is_empty():
		return
	await RenderingServer.frame_post_draw
	var imagen: Image = _vista.get_texture().get_image()
	_num += 1
	var ruta: String = _salida.path_join("%03d_%s%s" % [_num, nombre, ".jpg" if _jpg else ".png"])
	if _jpg:
		imagen.save_jpg(ruta, 0.9)
	else:
		imagen.save_png(ruta)
	print("captura ", ruta)
