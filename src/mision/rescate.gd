class_name Rescate
extends Node3D
## Rescate de una nave aliada (GDD §7): el aliado está encerrado en una jaula vigilada por escoltas. La jaula es
## invulnerable mientras quede alguna escolta; al destruirla el aliado queda libre (recompensa: escudo lleno + créditos).

signal completado(id: StringName)

var id: StringName = &""
var mision: Mision = null
var datos: Dictionary = {}
var jaula: BlancoFijo = null
var escoltas: Array[Enemigo] = []
var hecho: bool = false
var centro: Vector3 = Vector3.ZERO
var tramo_indice: int = 0


func construir(def: Dictionary, duenia: Mision, posicion: Vector3, indice: int) -> void:
	datos = def
	id = def["id"]
	mision = duenia
	centro = posicion
	tramo_indice = indice
	var aliado: MeshInstance3D = MeshInstance3D.new()
	var casco: BoxMesh = BoxMesh.new()
	casco.size = Vector3(5.0, 3.0, 12.0)
	aliado.mesh = casco
	aliado.material_override = Materiales.obtener(&"casco")
	add_child(aliado)
	aliado.global_position = centro
	jaula = BlancoFijo.new()
	jaula.configurar({"id": id, "tipo": &"jaula", "vida": float(def.get("vida_jaula", 80.0)),
		"medidas": Vector3(9.0, 7.0, 16.0)}, mision)
	jaula.name = "Jaula"
	add_child(jaula)
	jaula.global_position = centro + Vector3(0, 6.0, 0)
	jaula.proteger(true)
	jaula.destruido.connect(_liberado)


## Hace aparecer (o reaparecer tras un checkpoint) las escoltas.
func activar() -> void:
	if hecho:
		return
	escoltas.clear()
	var rng: RandomNumberGenerator = Juego.rng
	var dispersion: float = float(datos.get("dispersion", 35.0))
	for grupo: Dictionary in datos.get("guardias", []):
		for k: int in range(int(grupo["cantidad"])):
			var angulo: float = TAU * float(k) / float(maxi(1, int(grupo["cantidad"]))) + rng.randf_range(-0.3, 0.3)
			var punto: Vector3 = centro + Vector3(cos(angulo) * dispersion, rng.randf_range(-8.0, 12.0), sin(angulo) * dispersion)
			escoltas.append(mision.crear_enemigo(grupo["tipo"], Transform3D(Basis.IDENTITY, punto), tramo_indice))
	if is_instance_valid(jaula):
		jaula.proteger(true)


func avanzar() -> void:
	if hecho or not is_instance_valid(jaula) or jaula.salud.iframes <= 0.0:
		return
	for escolta: Enemigo in escoltas:
		if is_instance_valid(escolta) and escolta.vivo():
			return
	jaula.proteger(false)


func _liberado(_b: BlancoFijo) -> void:
	if hecho:
		return
	hecho = true
	completado.emit(id)
	Efectos.rescate_aliado(centro)
