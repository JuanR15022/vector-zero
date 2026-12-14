class_name BombaEmp
extends Node3D
## Bomba de Pulso EMP (GDD §3.1): sale hacia delante a 95 m/s y estalla al recorrer su alcance, al pasar junto a un
## enemigo o cuando el piloto vuelve a pulsar (detonar()). En el radio: daño a enemigos (menos a partes de jefe),
## borra las balas enemigas y aturde torretas. Todo daño por Salud.recibir. Una por vez (la lleva la nave).

var mision: Mision = null
var origen: Node = null
var direccion: Vector3 = Vector3.FORWARD
var recorrido: float = 0.0
var activa: bool = false
var _dibujo: MeshInstance3D = null


func _ready() -> void:
	top_level = true
	_dibujo = MeshInstance3D.new()
	var malla: SphereMesh = SphereMesh.new()
	malla.radius = 1.2
	malla.height = 2.4
	_dibujo.mesh = malla
	_dibujo.material_override = Materiales.obtener(&"aviso")
	_dibujo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dibujo)
	visible = activa


func lanzar(desde: Vector3, dir: Vector3, duenia: Mision, quien: Node) -> void:
	mision = duenia
	origen = quien
	global_position = desde
	direccion = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD
	recorrido = 0.0
	activa = true
	visible = true
	# La bomba se reutiliza: que no se interpole desde donde estalló la anterior.
	reset_physics_interpolation()
	Sonido.efecto(&"emp_carga", desde)


func _physics_process(delta: float) -> void:
	if not activa:
		return
	var paso: float = float(DatosArmas.EMP["velocidad"]) * delta
	global_position += direccion * paso
	recorrido += paso
	if recorrido >= float(DatosArmas.EMP["alcance"]) or _enemigo_cerca():
		detonar()


func _enemigo_cerca() -> bool:
	if mision == null:
		return false
	var proximidad: float = float(DatosArmas.EMP["proximidad"])
	for enemigo: Enemigo in mision.enemigos:
		if is_instance_valid(enemigo) and enemigo.atacable() \
				and enemigo.global_position.distance_to(global_position) <= proximidad + float(enemigo.datos["radio"]):
			return true
	return false


## Estalla donde esté. Devuelve cuántos enemigos tocó.
func detonar() -> int:
	if not activa:
		return 0
	activa = false
	visible = false
	if mision == null:
		return 0
	var centro: Vector3 = global_position
	var radio: float = float(DatosArmas.EMP["radio"])
	mision.explosiones.crear(centro, radio * 0.35)
	Sonido.efecto(&"emp_detonacion", centro)
	Efectos.detonacion_emp(centro, radio)
	borrar_balas(mision.pool_enemigos, centro, radio)
	borrar_misiles(mision.misiles_enemigos, centro, radio)
	var tocados: int = 0
	var aturde: Array = DatosArmas.EMP["aturde"]
	for enemigo: Enemigo in mision.enemigos.duplicate():
		if not is_instance_valid(enemigo) or not enemigo.vivo():
			continue
		if enemigo.global_position.distance_to(centro) > radio + float(enemigo.datos["radio"]):
			continue
		tocados += 1
		if enemigo.tipo in aturde:
			enemigo.aturdir(float(DatosArmas.EMP["aturdir"]))
		if not enemigo.atacable():
			continue
		var dano: float = float(DatosArmas.EMP["dano_jefe"] if enemigo is ParteJefe else DatosArmas.EMP["dano"])
		var golpe: Golpe = Golpe.new(dano, Golpe.EXPLOSION, origen, centro)
		golpe.bando = Capas.BANDO_JUGADOR
		golpe.perforante = true
		enemigo.salud.recibir(golpe)
	return tocados


## Apaga los misiles guiados enemigos dentro del radio (también son proyectiles enemigos, GDD §3.1). Devuelve cuántos.
static func borrar_misiles(pool: PoolMisiles, centro: Vector3, radio: float) -> int:
	if pool == null:
		return 0
	var borrados: int = 0
	for cohete: Misil in pool.misiles:
		if cohete.activo and cohete.global_position.distance_to(centro) <= radio:
			cohete.apagar()
			borrados += 1
	return borrados


## Apaga las balas del pool que estén dentro del radio (devuelve cuántas): quedan quietas y sin vida, y el pool las
## libera en su siguiente paso sin que lleguen a tocar nada.
static func borrar_balas(pool: PoolProyectiles, centro: Vector3, radio: float) -> int:
	if pool == null:
		return 0
	var borradas: int = 0
	var radio2: float = radio * radio
	for indice: int in pool.activos:
		if pool.vidas[indice] > 0.0 and pool.posiciones[indice].distance_squared_to(centro) <= radio2:
			pool.velocidades[indice] = Vector3.ZERO
			pool.vidas[indice] = 0.0
			pool.danos[indice] = 0.0
			borradas += 1
	return borradas
