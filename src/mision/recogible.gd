class_name Recogible
extends Node3D
## Cápsula de un recogible de misión (DatosRecogibles: sobrecarga, hiperplasma, reparación, EMP, misiles). La sueltan
## los secretos y contenedores; flota y gira, se acerca sola a la nave si pasa cerca (imán) y se recoge al tocarla.
## La misión la avanza y la comprueba cada tick (sin física).

var tipo: StringName = &"reparacion"
var recogido: bool = false
var _vida: float = 0.0
var _dibujo: MeshInstance3D = null
## Un material emisivo por tipo (color de DatosRecogibles), compartido por todas las cápsulas.
static var _materiales: Dictionary = {}


func _ready() -> void:
	var malla: BoxMesh = BoxMesh.new()
	var lado: float = float(DatosRecogibles.CAPSULA["tamano"])
	malla.size = Vector3(lado, lado, lado)
	_dibujo = MeshInstance3D.new()
	_dibujo.mesh = malla
	_dibujo.material_override = material(tipo)
	_dibujo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dibujo)


static func material(id: StringName) -> StandardMaterial3D:
	if not _materiales.has(id):
		var color: Color = DatosRecogibles.tipo(id).get("color", Color.WHITE)
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 2.5
		_materiales[id] = mat
	return _materiales[id]


func _process(delta: float) -> void:
	if _dibujo != null:
		_dibujo.rotate_y(float(DatosRecogibles.CAPSULA["giro_y"]) * delta)
		_dibujo.rotate_x(float(DatosRecogibles.CAPSULA["giro_x"]) * delta)


## Mueve la cápsula hacia la nave si está dentro del imán. Devuelve false si caducó.
func avanzar(delta: float, nave_pos: Vector3) -> bool:
	if recogido:
		return false
	_vida += delta
	var limite: float = float(DatosRecogibles.CAPSULA["vida"])
	if limite > 0.0 and _vida >= limite:
		recogido = true
		visible = false
		return false
	var hacia: Vector3 = nave_pos - global_position
	if hacia.length() <= float(DatosRecogibles.CAPSULA["iman"]) and hacia.length() > 0.01:
		global_position += hacia.normalized() * minf(hacia.length(), float(DatosRecogibles.CAPSULA["velocidad_iman"]) * delta)
	return true


## La recoge si la nave está cerca; devuelve true la primera vez.
func intentar(nave_pos: Vector3) -> bool:
	if recogido or global_position.distance_to(nave_pos) > float(DatosRecogibles.CAPSULA["radio"]):
		return false
	recogido = true
	visible = false
	return true
