class_name Onda
extends Node3D
## Anillo de energía que se expande desde un punto (jefes: anillos expansivos, pulsos concéntricos, ondas
## gravitatorias). Golpea UNA vez al jugador si cruza el borde (|distancia en el plano − radio| < grosor y altura
## < alto; alto 0 = cáscara esférica). Golpe LASER: el barrel roll lo esquiva (GDD §7). Con `tiron` > 0 arrastra a la
## nave hacia el centro mientras crece (el turbo lo contrarresta); con `tiron` < 0 la empuja hacia fuera.
## Hija de quien la lanza; registrada en `mision.ondas`.

var mision: Mision = null
var radio: float = 4.0
var velocidad: float = 60.0
var radio_max: float = 300.0
var dano: float = 16.0
var grosor: float = 4.0
var alto: float = 8.0
var tiron: float = 0.0
var eje: Vector3 = Vector3.UP
var golpeo: bool = false
var _dibujo: MeshInstance3D = null


func configurar(duenia: Mision, def: Dictionary, normal: Vector3) -> void:
	mision = duenia
	velocidad = float(def.get("velocidad", 60.0)) * Juego.factor(&"velocidad_bala")
	radio_max = float(def.get("radio_max", 300.0))
	radio = float(def.get("radio_inicial", 4.0))
	dano = float(def.get("dano", 16.0)) * Juego.factor(&"dano")
	grosor = float(def.get("grosor", 4.0))
	alto = float(def.get("alto", 8.0))
	tiron = float(def.get("tiron", 0.0))
	eje = normal.normalized() if normal.length_squared() > 0.0001 else Vector3.UP


func _ready() -> void:
	top_level = true
	_dibujo = MeshInstance3D.new()
	_dibujo.mesh = Mallas.obtener(&"onda")
	_dibujo.material_override = Materiales.obtener(&"laser_enemigo")
	_dibujo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dibujo)
	if mision != null:
		mision.ondas.append(self)
	Sonido.efecto(&"onda", global_position)
	_escalar()


func _exit_tree() -> void:
	if mision != null:
		mision.ondas.erase(self)


## Distancia (con signo) de un punto al borde del anillo: < 0 dentro, > 0 fuera.
func distancia_borde(punto: Vector3) -> float:
	var relativo: Vector3 = punto - global_position
	if alto <= 0.0:
		return relativo.length() - radio
	var altura: float = relativo.dot(eje)
	return (relativo - eje * altura).length() - radio


func _physics_process(delta: float) -> void:
	radio += velocidad * delta
	if radio >= radio_max:
		queue_free()
		return
	_escalar()
	if mision == null or mision.nave == null or not mision.nave.activa:
		return
	var nave: Nave = mision.nave
	var relativo: Vector3 = nave.global_position - global_position
	if tiron != 0.0 and relativo.length_squared() > 1.0:
		nave.empuje_externo -= relativo.normalized() * tiron
	if golpeo:
		return
	var dentro_banda: bool = alto <= 0.0 or absf(relativo.dot(eje)) <= alto
	if dentro_banda and absf(distancia_borde(nave.global_position)) <= grosor + float(nave.datos["radio_colision"]):
		golpeo = true
		var golpe: Golpe = Golpe.new(dano, Golpe.LASER, get_parent(), nave.global_position)
		golpe.bando = Capas.BANDO_ENEMIGO
		nave.salud.recibir(golpe)


func _escalar() -> void:
	# El toro de Mallas está en el plano XZ: su eje Y se alinea con `eje`.
	var base: Basis = Util3D.mirando(eje.cross(Vector3.RIGHT) if absf(eje.dot(Vector3.RIGHT)) < 0.9 else eje.cross(Vector3.FORWARD), eje)
	_dibujo.transform = Transform3D(base.scaled_local(Vector3(radio, maxf(grosor, 1.0), radio)), Vector3.ZERO)
