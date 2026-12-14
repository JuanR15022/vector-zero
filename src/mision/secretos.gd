class_name Secretos
extends Node3D
## Secretos de una zona abierta (GDD §7): cueva (se encuentra al entrar), túnel (al recorrerlo; puede estar cerrado por una
## compuerta destructible) y contenedor (se abre al dispararle N veces). La geometría es en gris: tubos de cajas sólidas.
## La misión llama `vigilar()` a 10 Hz con la posición de la nave.

## `recompensa` lleva además "posicion" (Vector3 global del secreto): ahí aparece la cápsula si suelta un recogible.
signal encontrado(id: StringName, recompensa: Dictionary)

const GROSOR: float = 4.0

var mision: Mision = null
var encontrados: Array[StringName] = []
## Blancos destructibles de los secretos por id (contenedores y compuertas, con el id del secreto).
var blancos: Dictionary = {}
var _zonas: Array[Dictionary] = []


## `aglobal`: Callable(Vector3 local) -> Vector3 global; `base`: orientación de la zona.
func construir(defs: Array, base: Basis, aglobal: Callable) -> void:
	for def: Dictionary in defs:
		var id: StringName = def["id"]
		var centro: Vector3 = aglobal.call(def["en"])
		var recompensa: Dictionary = def.get("recompensa", {})
		match StringName(def["tipo"]):
			&"cueva", &"tunel":
				var dir: Vector3 = base * (def.get("dir", Vector3.FORWARD) as Vector3)
				var orientado: Basis = Util3D.mirando(dir)
				var medidas: Vector3 = Vector3(float(def["ancho"]), float(def["alto"]), float(def["largo"]))
				_tubo(Transform3D(orientado, centro), medidas)
				_zonas.append({"id": id, "centro": centro, "radio": minf(medidas.x, medidas.y) * 0.45, "recompensa": recompensa})
				if def.has("compuerta"):
					var compuerta: BlancoFijo = BlancoFijo.new()
					compuerta.configurar({"id": id, "tipo": &"compuerta", "vida": float(def["compuerta"]),
						"medidas": Vector3(medidas.x - 1.0, medidas.y - 1.0, 2.0)}, mision)
					compuerta.name = "Compuerta_%s" % id
					add_child(compuerta)
					# En la boca de entrada (la cara trasera del tubo según su dirección).
					compuerta.global_transform = Transform3D(orientado, centro + orientado.z * medidas.z * 0.5)
					blancos[id] = compuerta
			&"contenedor":
				var caja: BlancoFijo = BlancoFijo.new()
				caja.configurar({"id": id, "tipo": &"contenedor", "golpes": int(def.get("golpes", 3)),
					"tamano": float(def.get("tamano", 6.0))}, mision)
				caja.name = "Contenedor_%s" % id
				add_child(caja)
				caja.global_position = centro
				caja.destruido.connect(func(_b: BlancoFijo) -> void: marcar(id, recompensa, centro); Efectos.abrir_contenedor(centro))
				blancos[id] = caja


## Zonas esféricas (x, y, z, radio) que ocupan los secretos, para que las rocas no las tapen.
static func reservas(defs: Array, aglobal: Callable) -> Array[Vector4]:
	var lista: Array[Vector4] = []
	for def: Dictionary in defs:
		var centro: Vector3 = aglobal.call(def["en"])
		var r: float = float(def.get("largo", def.get("tamano", 10.0))) * 0.5 + 45.0
		lista.append(Vector4(centro.x, centro.y, centro.z, r))
	return lista


func vigilar(posicion: Vector3) -> void:
	for zona: Dictionary in _zonas:
		if (zona["centro"] as Vector3).distance_to(posicion) <= float(zona["radio"]):
			marcar(zona["id"], zona["recompensa"], zona["centro"])


func marcar(id: StringName, recompensa: Dictionary, posicion: Vector3 = Vector3.ZERO) -> void:
	if id in encontrados:
		return
	encontrados.append(id)
	var datos: Dictionary = recompensa.duplicate()
	datos["posicion"] = posicion
	encontrado.emit(id, datos)
	Efectos.secreto(posicion)


## Tubo abierto por los extremos (4 paredes de caja) con su centro en `marco` y el largo a lo largo de -Z.
func _tubo(marco: Transform3D, medidas: Vector3) -> void:
	var cuerpo: StaticBody3D = StaticBody3D.new()
	cuerpo.collision_layer = Capas.MUNDO
	cuerpo.collision_mask = 0
	add_child(cuerpo)
	cuerpo.global_transform = marco
	var mitad: Vector3 = medidas * 0.5
	var paredes: Array[Array] = [
		[Vector3(-mitad.x - GROSOR * 0.5, 0, 0), Vector3(GROSOR, medidas.y + GROSOR * 2.0, medidas.z)],
		[Vector3(mitad.x + GROSOR * 0.5, 0, 0), Vector3(GROSOR, medidas.y + GROSOR * 2.0, medidas.z)],
		[Vector3(0, mitad.y + GROSOR * 0.5, 0), Vector3(medidas.x, GROSOR, medidas.z)],
		[Vector3(0, -mitad.y - GROSOR * 0.5, 0), Vector3(medidas.x, GROSOR, medidas.z)],
	]
	for pared: Array in paredes:
		var forma: BoxShape3D = BoxShape3D.new()
		forma.size = pared[1]
		var colision: CollisionShape3D = CollisionShape3D.new()
		colision.shape = forma
		colision.position = pared[0]
		cuerpo.add_child(colision)
		var malla: BoxMesh = BoxMesh.new()
		malla.size = pared[1]
		var dibujo: MeshInstance3D = MeshInstance3D.new()
		dibujo.mesh = malla
		dibujo.position = pared[0]
		dibujo.material_override = Materiales.obtener(&"roca")
		cuerpo.add_child(dibujo)
