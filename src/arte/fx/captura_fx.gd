extends Node3D
## Banco de capturas de efectos con VENTANA (pulido visual de explosiones, humo, láseres y viñeta). Se lanza aparte:
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1280x720 res://src/arte/fx/captura_fx.tscn
##       -- --carpeta=<ruta absoluta> [--preset=medio]
## Guarda hojas de contacto (3 x 2 viñetas) de una explosión mediana (enemigo "caza", tamaño 6,4) y una grande (12) en
## varios instantes de su vida, láseres/rayo enemigos de cerca, la viñeta de daño y el cielo de la escena de prueba
## mirando al sol (para el velo blanco). En headless sale sin hacer nada.

const INSTANTES: Array[float] = [0.03, 0.1, 0.22, 0.42, 0.75, 1.3]
const TAM_VINETA: Vector2i = Vector2i(640, 360)

var _carpeta: String = ""
var _camara: Camera3D = null
var _mundo: EfectosMundo = null
var _ambiente: Environment = null


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		get_tree().quit(0)
		return
	for argumento: String in OS.get_cmdline_user_args():
		if argumento.begins_with("--carpeta="):
			_carpeta = argumento.get_slice("=", 1)
	if _carpeta.is_empty():
		_carpeta = ProjectSettings.globalize_path("res://logs/capturas/fx")
	DirAccess.make_dir_recursive_absolute(_carpeta)
	Engine.max_fps = 60
	var entorno: WorldEnvironment = Entorno.crear(self, DatosMisionPrueba.DEFINICION["entorno"] as Dictionary)
	_ambiente = entorno.environment
	_camara = Camera3D.new()
	_camara.fov = 60.0
	_camara.far = 4000.0
	add_child(_camara)
	_camara.current = true
	_mundo = EfectosMundo.new()
	_mundo.name = "EfectosMundo"
	_mundo.configurar(Efectos.limites_preset())
	add_child(_mundo)
	Efectos.mundo = _mundo
	await _esperar(0.6)
	if OS.get_cmdline_user_args().has("--solo_vineta"):
		await _vineta()
		get_tree().quit(0)
		return
	await _secuencia_explosion("explosion_mediana", 6.4, Vector3(0.0, 0.0, 0.0), Vector3(0.0, 2.0, 26.0))
	await _secuencia_explosion("explosion_grande", 12.0, Vector3(0.0, 0.0, 0.0), Vector3(0.0, 3.0, 42.0))
	await _secuencia_explosion("explosion_lejos", 6.4, Vector3(0.0, 0.0, 0.0), Vector3(0.0, 4.0, 95.0))
	await _laseres()
	await _vineta()
	await _sol()
	print("Capturas de efectos en ", _carpeta)
	get_tree().quit(0)


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


func _foto() -> Image:
	await RenderingServer.frame_post_draw
	var imagen: Image = get_viewport().get_texture().get_image()
	imagen.resize(TAM_VINETA.x, TAM_VINETA.y, Image.INTERPOLATE_BILINEAR)
	return imagen


func _hoja(nombre: String, fotos: Array[Image]) -> void:
	var hoja: Image = Image.create(TAM_VINETA.x * 3, TAM_VINETA.y * ceili(fotos.size() / 3.0), false, Image.FORMAT_RGBA8)
	for k: int in range(fotos.size()):
		var foto: Image = fotos[k]
		foto.convert(Image.FORMAT_RGBA8)
		hoja.blit_rect(foto, Rect2i(Vector2i.ZERO, TAM_VINETA), Vector2i((k % 3) * TAM_VINETA.x, (k / 3) * TAM_VINETA.y))
	hoja.save_png(_carpeta.path_join(nombre + ".png"))


func _modelo(id: StringName, donde: Vector3) -> Node3D:
	var visual: Node3D = Modelos.visual(id)
	add_child(visual)
	visual.global_position = donde
	visual.rotation_degrees = Vector3(0.0, 35.0, 0.0)
	return visual


## Explosión de `tam` con un caza de referencia al lado; foto en cada instante de INSTANTES.
func _secuencia_explosion(nombre: String, tam: float, centro: Vector3, desde: Vector3) -> void:
	_camara.global_position = centro + desde
	_camara.look_at(centro, Vector3.UP)
	var referencia: Node3D = _modelo(&"caza", centro + Vector3(-tam * 1.3, 0.0, 0.0))
	await _esperar(0.4)
	_mundo.explosion(centro, tam)
	var fotos: Array[Image] = []
	var inicio: float = 0.0
	for instante: float in INSTANTES:
		await _esperar(maxf(instante - inicio, 0.0))
		inicio = instante
		fotos.append(await _foto())
	_hoja(nombre, fotos)
	referencia.queue_free()
	await _esperar(2.0)


## Balas láser enemigas cruzando de cerca, un rayo encendido y, para comparar, balas del jugador.
func _laseres() -> void:
	_camara.global_position = Vector3(0.0, 2.0, 30.0)
	_camara.look_at(Vector3.ZERO, Vector3.UP)
	var pool: PoolProyectiles = PoolProyectiles.new()
	add_child(pool)
	pool.configurar(64, Capas.BALAS_ENEMIGAS, Capas.BANDO_ENEMIGO, &"laser_enemigo", 3.0)
	BrilloLaser.aplicar(pool, &"bala")
	var jugador: PoolProyectiles = PoolProyectiles.new()
	add_child(jugador)
	jugador.configurar(32, Capas.BALAS_JUGADOR, Capas.BANDO_JUGADOR, &"laser_jugador", 3.0)
	var emisor: Node3D = Node3D.new()
	add_child(emisor)
	emisor.global_position = Vector3(-30.0, -6.0, -10.0)
	var rayo: Rayo = Rayo.new()
	rayo.configurar(null, {"guia": 0.4, "duracion": 3.0, "dps": 0.0, "alcance": 80.0, "ancho": 2.0, "modo": Rayo.FIJO},
		Vector3(1.0, 0.15, 0.1))
	emisor.add_child(rayo)
	BrilloLaser.aplicar(rayo, &"rayo")
	for k: int in range(10):
		pool.disparar(Vector3(-25.0 + float(k) * 2.5, 4.0 - float(k) * 0.9, -float(k) * 2.0), Vector3(30.0, 3.0, 8.0), 0.0)
		jugador.disparar(Vector3(-20.0 + float(k) * 3.0, 9.0, -6.0), Vector3(26.0, 0.0, -10.0), 0.0)
	await _esperar(0.55)
	var fotos: Array[Image] = [await _foto()]
	await _esperar(0.15)
	fotos.append(await _foto())
	_hoja("laseres", fotos)
	pool.queue_free()
	jugador.queue_free()
	emisor.queue_free()
	await _esperar(0.2)


## Viñeta de daño: fuerte (golpe recién recibido), a media caída y con destello rojo encima.
func _vineta() -> void:
	_camara.global_position = Vector3(0.0, 2.0, 30.0)
	_camara.look_at(Vector3.ZERO, Vector3.UP)
	var hud: Hud = Hud.new()
	add_child(hud)
	var fotos: Array[Image] = []
	Efectos.pulso_vineta(1.0)
	Efectos.destello_pantalla(Paleta.ROJO_AMENAZA, 0.1, 0.12)
	await get_tree().process_frame
	var v: Control = hud.get_node_or_null(^"VinetaDano") as Control
	print("DEPURA vineta ", v != null, " ", v.visible if v else false, " ", v.size if v else Vector2.ZERO, " ", Efectos.vineta_dano, " ", v.material if v else null)
	fotos.append(await _foto())
	await _esperar(0.3)
	fotos.append(await _foto())
	Efectos.destello_pantalla(Color.WHITE, 0.55, 0.35)
	await get_tree().process_frame
	fotos.append(await _foto())
	_hoja("vineta", fotos)
	hud.queue_free()
	await _esperar(0.7)


## Cielo de la escena de prueba mirando al sol: tal cual, sin niebla volumétrica y sin dispersión solar de la niebla.
func _sol() -> void:
	var luz: DirectionalLight3D = get_node_or_null(^"LuzPrincipal") as DirectionalLight3D
	if luz == null:
		return
	var hacia_sol: Vector3 = luz.global_basis.z.normalized()
	_camara.global_position = Vector3.ZERO
	_camara.look_at(hacia_sol * 100.0 + Vector3(0.0, 0.0, 0.0), Vector3.UP)
	_camara.rotate_object_local(Vector3.UP, deg_to_rad(20.0))
	var fotos: Array[Image] = []
	await _esperar(0.3)
	fotos.append(await _foto())
	var volumetrica: bool = _ambiente.volumetric_fog_enabled
	_ambiente.volumetric_fog_enabled = false
	await _esperar(0.3)
	fotos.append(await _foto())
	_ambiente.volumetric_fog_enabled = volumetrica
	var dispersion: float = _ambiente.fog_sun_scatter
	_ambiente.fog_sun_scatter = 0.0
	await _esperar(0.3)
	fotos.append(await _foto())
	_ambiente.fog_sun_scatter = dispersion
	_hoja("sol", fotos)
