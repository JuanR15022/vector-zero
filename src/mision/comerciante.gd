## Nave comerciante aliada (fase 9C): ofrece armas por rareza, suministros, mejoras temporales y pinturas a cambio de
## créditos del juego (nunca dinero real). Aparece con destello y faro, gira despacio y se va con un salto de luz.
## No tiene colisión: es un punto de encuentro; la misión abre la tienda cuando la nave llega a `radio` m.
class_name Comerciante
extends Node3D

signal interaccion(comerciante: Comerciante)

var ofertas: Array[Dictionary] = []
var cooldown: float = 0.0
var ronda_actual: int = 1
## Distancia a la que se abre la tienda.
var radio: float = DatosTienda.RADIO_INTERACCION
## Con qué se compra (la pone la misión) y si ofrece pinturas (no en el modo extra: la cartera es de la partida).
var cartera: Dictionary = {}
var con_pinturas: bool = true
var _cuerpo: Node3D = null
var _faro: MeshInstance3D = null
var _luz: OmniLight3D = null
## Luces de posición (babor roja, estribor verde) que parpadean, y anillo vertical del cartel que gira.
var _balizas: Array[MeshInstance3D] = []
var _cartel: MeshInstance3D = null
var _reloj: float = 0.0
var _yendose: bool = false


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		_crear_visual()
	if ofertas.is_empty():
		preparar(ronda_actual)
	Efectos.comerciante_aparece(global_position)
	if DisplayServer.get_name() != "headless":
		scale = Vector3.ONE * 0.05
		var tw: Tween = create_tween()
		tw.tween_property(self, "scale", Vector3.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_reloj += delta
	if _cuerpo != null:
		_cuerpo.rotate_y(0.55 * delta)
		_cuerpo.position.y = sin(_reloj * 1.3) * 0.6
	if _faro != null:
		_faro.rotate_y(-1.1 * delta)
	if _cartel != null:
		_cartel.rotate_y(1.6 * delta)
	for i: int in range(_balizas.size()):
		_balizas[i].visible = fposmod(_reloj + float(i) * 0.5, 1.0) < 0.55
	if _luz != null:
		_luz.light_energy = 2.2 + 0.8 * sin(_reloj * 3.0)


func preparar(ronda: int = 1) -> void:
	ronda_actual = maxi(1, ronda)
	var fuente: Dictionary = cartera if not cartera.is_empty() else Guardado.datos.get("progreso", {}) as Dictionary
	ofertas = DatosTienda.generar_ofertas(Juego.rng, fuente, ronda_actual, con_pinturas)
	cooldown = 0.0


func vigilar(pos_nave: Vector3, delta: float) -> bool:
	if _yendose:
		return false
	if cooldown > 0.0:
		cooldown = maxf(0.0, cooldown - delta)
		return false
	if global_position.distance_to(pos_nave) > radio:
		return false
	cooldown = DatosTienda.REAPERTURA_COOLDOWN
	interaccion.emit(self)
	return true


func reiniciar_cooldown() -> void:
	cooldown = DatosTienda.REAPERTURA_COOLDOWN


## ¿Queda algo sin comprar?
func quedan_ofertas() -> bool:
	for oferta: Dictionary in ofertas:
		if not bool(oferta.get("comprada", false)):
			return true
	return false


## Se va con un salto de luz y se libera.
func despedir() -> void:
	if _yendose:
		return
	_yendose = true
	Efectos.comerciante_aparece(global_position)
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		queue_free()
		return
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", Vector3(0.05, 0.05, 3.0), 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


## Carguero mercante low-poly hecho con primitivas: casco largo con proa en cuña, puente con cristal cian, seis
## contenedores de colores a los lados, dos toberas ámbar, luces de posición que parpadean y, encima, el faro
## (anillo ámbar giratorio) con un anillo vertical de "moneda" para leerse de lejos como tienda. Unos 32 m de eslora.
func _crear_visual() -> void:
	var casco: StandardMaterial3D = _mat(Color(0.5, 0.6, 0.7), 0.2, 0.5)
	var oscuro: StandardMaterial3D = _mat(Color(0.2, 0.23, 0.28), 0.25, 0.55)
	var cristal: StandardMaterial3D = _mat_emisivo(Color(0.3, 0.9, 1.0), 2.2)
	var ambar: StandardMaterial3D = _mat_emisivo(Color(1.0, 0.8, 0.25), 2.0)
	var tobera: StandardMaterial3D = _mat_emisivo(Color(1.0, 0.62, 0.2), 3.2)

	_cuerpo = Node3D.new()
	_cuerpo.name = "Carguero"
	_cuerpo.scale = Vector3.ONE * 0.8
	add_child(_cuerpo)
	# Casco central, quilla oscura y proa en cuña (la proa mira a -Z).
	_pieza("caja", Vector3(7.0, 3.6, 22.0), Vector3(0.0, 0.0, 1.0), Vector3.ZERO, casco)
	_pieza("caja", Vector3(5.0, 1.4, 24.0), Vector3(0.0, -2.3, 1.0), Vector3.ZERO, oscuro)
	_pieza("prisma", Vector3(7.0, 8.0, 3.6), Vector3(0.0, 0.0, -14.0), Vector3(-PI * 0.5, 0.0, 0.0), casco)
	# Puente con cristal.
	_pieza("caja", Vector3(4.2, 2.0, 5.0), Vector3(0.0, 2.8, -6.0), Vector3.ZERO, casco)
	_pieza("caja", Vector3(3.8, 0.7, 0.3), Vector3(0.0, 3.0, -8.6), Vector3.ZERO, cristal)
	# Contenedores de carga a ambos lados.
	var colores: Array[Color] = [Color(0.95, 0.55, 0.15), Color(0.15, 0.7, 0.75), Color(0.85, 0.88, 0.92)]
	for lado: float in [-1.0, 1.0]:
		for k: int in range(3):
			var mat_c: StandardMaterial3D = _mat(colores[(k + (1 if lado > 0.0 else 0)) % 3], 0.05, 0.7)
			_pieza("caja", Vector3(3.0, 3.0, 5.4), Vector3(lado * 5.2, -0.2, -4.0 + float(k) * 6.2), Vector3.ZERO, mat_c)
			# Larguero oscuro sobre el contenedor (lo sujeta al casco sin taparlo).
			_pieza("caja", Vector3(3.2, 0.3, 5.6), Vector3(lado * 5.2, 1.45, -4.0 + float(k) * 6.2), Vector3.ZERO, oscuro)
	# Franjas de navegación cian a lo largo del casco (se lee aunque el sol le dé de espaldas).
	for lado_f: float in [-1.0, 1.0]:
		_pieza("caja", Vector3(0.25, 0.35, 20.0), Vector3(lado_f * 3.55, 1.2, 1.0), Vector3.ZERO, cristal)
	# Toberas.
	for lado_t: float in [-1.8, 1.8]:
		_pieza("cilindro", Vector3(1.4, 2.4, 1.4), Vector3(lado_t, 0.0, 13.0), Vector3(PI * 0.5, 0.0, 0.0), oscuro)
		_pieza("cilindro", Vector3(1.0, 0.3, 1.0), Vector3(lado_t, 0.0, 14.3), Vector3(PI * 0.5, 0.0, 0.0), tobera)
	# Luces de posición: roja a babor, verde a estribor.
	for datos: Array in [[-3.6, Color(1.0, 0.2, 0.2)], [3.6, Color(0.2, 1.0, 0.4)]]:
		var baliza: MeshInstance3D = _pieza("esfera", Vector3(0.7, 0.7, 0.7), Vector3(float(datos[0]), 1.9, 11.0), Vector3.ZERO,
			_mat_emisivo(datos[1] as Color, 4.0))
		_balizas.append(baliza)
	# Faro: anillo ámbar giratorio sobre el puente y anillo vertical (moneda) dentro.
	_faro = MeshInstance3D.new()
	var toro: TorusMesh = TorusMesh.new()
	toro.inner_radius = 5.0
	toro.outer_radius = 5.5
	toro.rings = 48
	_faro.mesh = toro
	_faro.position = Vector3(0.0, 7.5, -2.0)
	_faro.material_override = ambar
	_faro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cuerpo.add_child(_faro)
	_cartel = MeshInstance3D.new()
	var moneda: TorusMesh = TorusMesh.new()
	moneda.inner_radius = 1.6
	moneda.outer_radius = 2.2
	moneda.rings = 32
	_cartel.mesh = moneda
	_cartel.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	_cartel.material_override = ambar
	_cartel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_faro.add_child(_cartel)

	_luz = OmniLight3D.new()
	_luz.light_color = Color(1.0, 0.82, 0.3)
	_luz.omni_range = 48.0
	_luz.position = Vector3(0.0, 8.0, -2.0)
	add_child(_luz)


func _pieza(tipo: String, medidas: Vector3, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var nodo: MeshInstance3D = MeshInstance3D.new()
	if tipo == "caja":
		var caja: BoxMesh = BoxMesh.new()
		caja.size = medidas
		nodo.mesh = caja
	elif tipo == "prisma":
		var prisma: PrismMesh = PrismMesh.new()
		prisma.size = medidas
		nodo.mesh = prisma
	elif tipo == "cilindro":
		var cil: CylinderMesh = CylinderMesh.new()
		cil.top_radius = medidas.x * 0.5
		cil.bottom_radius = medidas.z * 0.5
		cil.height = medidas.y
		cil.radial_segments = 12
		nodo.mesh = cil
	else:
		var esfera: SphereMesh = SphereMesh.new()
		esfera.radius = medidas.x * 0.5
		esfera.height = medidas.x
		esfera.radial_segments = 8
		esfera.rings = 4
		nodo.mesh = esfera
	nodo.position = pos
	nodo.rotation = rot
	nodo.material_override = mat
	_cuerpo.add_child(nodo)
	return nodo


static func _mat(color: Color, metal: float, rugosidad: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = rugosidad
	# Un poco de luz propia: se lee de lejos y a contraluz del sol (si no, los contenedores salían negros).
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 0.3
	return m


static func _mat_emisivo(color: Color, energia: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energia
	return m
