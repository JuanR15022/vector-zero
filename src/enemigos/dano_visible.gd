class_name DanoVisible
extends Node
## Daño visible de los enemigos (v1.3). Hijo del enemigo (solo los tipos de DatosDanoZonas.ENEMIGO_DANO_VISIBLE):
##   - a media vida (ENEMIGO_HUMO) empieza a humear; solo entonces corre su _process (sano = coste cero);
##   - a ENEMIGO_PIEZA suelta una pieza (chispas + restos que persisten unos segundos);
##   - al ser derribado, un caza (ENEMIGO_ESPIRAL) NO desaparece de golpe: su casco (el mismo nodo del modelo, sin copias)
##     pasa a una Ruina que cae en espiral con humo ~1 s y revienta al final. Es solo visual: el derribo, el puntaje y la
##     explosión de siempre ocurren en el mismo instante. Máximo DatosDanoZonas.ESPIRAL["maximas"] ruinas a la vez.

var enemigo: Enemigo = null
var humea: bool = false
var pieza_soltada: bool = false
var _humo_t: float = 0.0
## Ruinas vivas ahora mismo (tope por rendimiento).
static var ruinas_vivas: int = 0


## Crea el vigilante si el tipo muestra daño. Devuelve null si no aplica.
static func vigilar(e: Enemigo) -> DanoVisible:
	if e == null or not e.tipo in DatosDanoZonas.ENEMIGO_DANO_VISIBLE:
		return null
	var d: DanoVisible = DanoVisible.new()
	d.name = "DanoVisible"
	d.enemigo = e
	e.add_child(d)
	return d


func _ready() -> void:
	set_process(false)
	if enemigo != null and enemigo.salud != null:
		enemigo.salud.cambio.connect(_al_cambio)


func _al_cambio(vida: float, _escudo: float) -> void:
	if enemigo == null or enemigo.salud == null or vida <= 0.0:
		return
	var fraccion: float = vida / maxf(enemigo.salud.vida_max, 1.0)
	if not humea and fraccion <= DatosDanoZonas.ENEMIGO_HUMO:
		humea = true
		set_process(true)
	if not pieza_soltada and fraccion <= DatosDanoZonas.ENEMIGO_PIEZA:
		pieza_soltada = true
		_soltar_pieza()


func _process(delta: float) -> void:
	if enemigo == null or not is_instance_valid(enemigo) or enemigo.salud == null or not enemigo.salud.viva():
		set_process(false)
		return
	_humo_t -= delta
	if _humo_t > 0.0:
		return
	_humo_t = 0.13
	var radio: float = float(enemigo.datos.get("radio", 3.0))
	Efectos.humo_dano(enemigo.global_position - enemigo.direccion * radio * 0.5, enemigo.velocidad_mundo * 0.2 + Vector3.UP * 2.0,
		clampf(radio * 0.4, 0.9, 2.6), false)


func _soltar_pieza() -> void:
	var radio: float = float(enemigo.datos.get("radio", 3.0))
	var lado: Vector3 = enemigo.global_basis.x * (1.0 if enemigo.get_instance_id() % 2 == 0 else -1.0)
	var punto: Vector3 = enemigo.global_position + lado * radio * 0.7
	Sonido.efecto(&"impacto_enemigo", punto)
	Efectos.emitir_restos(punto, lado * 6.0 + enemigo.velocidad_mundo * 0.6, 3, clampf(radio * 0.3, 0.5, 1.4), Paleta.GRAFITO_CLARO)
	if Efectos.mundo != null and is_instance_valid(Efectos.mundo):
		Efectos.mundo.chispas(punto, 12, Paleta.NARANJA_AVISO, 22.0, 0.35, 0.9)
		Efectos.mundo.escombros(punto, 3, clampf(radio * 0.18, 0.3, 0.9), Paleta.GRAFITO, 12.0, true)


## Un paso de la caída en espiral: gravedad, arrastre y el rumbo girando en torno a la vertical. Devuelve [posición, velocidad].
static func paso_espiral(pos: Vector3, vel: Vector3, delta: float) -> Array:
	var e: Dictionary = DatosDanoZonas.ESPIRAL
	var nueva: Vector3 = vel * exp(-float(e["arrastre"]) * delta)
	nueva = nueva.rotated(Vector3.UP, float(e["giro_rumbo"]) * delta)
	nueva.y -= float(e["gravedad"]) * delta
	return [pos + nueva * delta, nueva]


## Convierte el casco de un caza derribado en una ruina que cae en espiral. Llamar justo antes de liberar al enemigo.
## Devuelve la ruina (o null si no aplica o ya hay demasiadas).
static func derribado(e: Enemigo) -> Ruina:
	if e == null or not e.tipo in DatosDanoZonas.ENEMIGO_ESPIRAL or e.mision == null or not e.is_inside_tree():
		return null
	if e.modelo == null or not is_instance_valid(e.modelo) or ruinas_vivas >= int(DatosDanoZonas.ESPIRAL["maximas"]):
		return null
	var ruina: Ruina = Ruina.new()
	ruina.name = "RuinaCaza"
	ruina.radio = float(e.datos.get("radio", 3.0))
	ruina.vel = e.velocidad_mundo
	if ruina.vel.length() < 10.0:
		ruina.vel = e.direccion.normalized() * 20.0
	e.mision.add_child(ruina)
	ruina.global_transform = e.global_transform
	e.modelo.reparent(ruina, true)
	ruinas_vivas += 1
	ruina.tree_exited.connect(func() -> void: ruinas_vivas = maxi(0, ruinas_vivas - 1))
	return ruina


## Casco en caída: gira en alabeo cada vez más rápido, deja humo y estalla al final.
class Ruina extends Node3D:
	var vel: Vector3 = Vector3.ZERO
	var radio: float = 3.0
	var edad: float = 0.0
	var _humo_t: float = 0.0
	var _alabeo: float = 0.0

	func _process(delta: float) -> void:
		var e: Dictionary = DatosDanoZonas.ESPIRAL
		edad += delta
		var paso: Array = DanoVisible.paso_espiral(global_position, vel, delta)
		global_position = paso[0] as Vector3
		vel = paso[1] as Vector3
		_alabeo += (float(e["giro_alabeo"]) + float(e["alabeo_extra"]) * edad) * delta
		if vel.length_squared() > 1.0:
			global_basis = Util3D.mirando(vel)
		rotate_object_local(Vector3.FORWARD, _alabeo)
		_humo_t -= delta
		if _humo_t <= 0.0:
			_humo_t = float(e["humo_cada"])
			Efectos.humo_dano(global_position, -vel * 0.05 + Vector3.UP * 2.0, clampf(radio * 0.5, 1.0, 3.0), edad > 0.5)
		if edad >= float(e["duracion"]):
			_reventar()

	func _reventar() -> void:
		set_process(false)
		Efectos.explosion(global_position, radio * 1.3)
		Efectos.emitir_restos(global_position, vel * 0.25, 4, clampf(radio * 0.3, 0.5, 1.4), Paleta.GRAFITO_CLARO)
		queue_free()
