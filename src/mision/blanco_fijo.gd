class_name BlancoFijo
extends StaticBody3D
## Estructura destructible fija (baliza, extractor, contenedor secreto, compuerta, jaula de rescate). Es sólida (capa
## mundo: los láseres la golpean y la nave choca con ella) y expone `salud`. Con `golpes` > 0 se abre tras ese número
## de impactos en vez de por vida. `protegido` la vuelve invulnerable (jaula con escoltas vivas).

signal destruido(blanco: BlancoFijo)

var id: StringName = &""
var tipo: StringName = &""
var salud: Salud
var golpes: int = 0
var golpes_recibidos: int = 0
var tamano: float = 6.0
var vida: float = 100.0
var mision: Mision = null
## Medidas explícitas de la caja (Vector3.ZERO = según tipo y tamaño).
var caja: Vector3 = Vector3.ZERO
var _hecho: bool = false
var _protegido: bool = false


func configurar(datos: Dictionary, duenia: Mision) -> void:
	id = datos["id"]
	tipo = datos.get("tipo", &"baliza")
	vida = float(datos.get("vida", 100.0))
	golpes = int(datos.get("golpes", 0))
	tamano = float(datos.get("tamano", 6.0))
	caja = datos.get("medidas", Vector3.ZERO)
	mision = duenia


func _ready() -> void:
	collision_layer = Capas.MUNDO
	collision_mask = 0
	var forma: BoxShape3D = BoxShape3D.new()
	forma.size = medidas()
	var colision: CollisionShape3D = CollisionShape3D.new()
	colision.shape = forma
	add_child(colision)
	var malla: BoxMesh = BoxMesh.new()
	malla.size = forma.size
	var dibujo: MeshInstance3D = MeshInstance3D.new()
	dibujo.mesh = malla
	dibujo.material_override = Materiales.obtener(material())
	add_child(dibujo)
	salud = Salud.new()
	salud.name = "Salud"
	add_child(salud)
	# Con golpes, la vida no se agota: se abre al contar impactos.
	salud.configurar(vida * Juego.factor(&"vida") if golpes <= 0 else 1000000.0)
	# Solo el jugador los rompe: el fuego enemigo que los alcance no cuenta.
	salud.ignora_bando = Capas.BANDO_ENEMIGO
	salud.golpeado.connect(_al_golpe)
	salud.muerte.connect(func(_g: Golpe) -> void: destruir())
	proteger(_protegido)


func medidas() -> Vector3:
	if caja != Vector3.ZERO:
		return caja
	match tipo:
		&"extractor":
			return Vector3(tamano, tamano * 1.6, tamano)
	return Vector3.ONE * tamano


func material() -> StringName:
	match tipo:
		&"baliza", &"extractor":
			return &"acento_enemigo"
		&"contenedor":
			return &"aviso"
		&"jaula":
			return &"acento_jugador"
	return &"casco"


func activo() -> bool:
	return not _hecho and is_inside_tree()


func atacable() -> bool:
	return activo() and not _protegido


## Invulnerable mientras esté protegido (la jaula hasta que caen las escoltas).
func proteger(si: bool) -> void:
	_protegido = si
	if salud != null:
		salud.iframes = 1000000.0 if si else 0.0


func _al_golpe(_golpe: Golpe, _dano: float) -> void:
	if golpes <= 0:
		return
	golpes_recibidos += 1
	if golpes_recibidos >= golpes:
		destruir()


func destruir() -> void:
	if _hecho:
		return
	_hecho = true
	collision_layer = 0
	if mision != null:
		mision.explosiones.crear(global_position, tamano * 0.8)
	destruido.emit(self)
	queue_free()
