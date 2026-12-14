class_name Coleccionable
extends Node3D
## Núcleo de Datos (5 por misión): flota y gira; se recoge al pasar a menos de `RADIO` m (la misión lo comprueba a 10 Hz).

const RADIO: float = 8.0
const GIRO: float = 1.6

var indice: int = 1
var recogido: bool = false
var _dibujo: MeshInstance3D


func _ready() -> void:
	var malla: PrismMesh = PrismMesh.new()
	malla.size = Vector3(2.2, 2.8, 2.2)
	_dibujo = MeshInstance3D.new()
	_dibujo.mesh = malla
	_dibujo.material_override = Materiales.obtener(&"aviso")
	_dibujo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dibujo)


func _process(delta: float) -> void:
	_dibujo.rotate_y(GIRO * delta)


## Lo recoge si la nave está cerca; devuelve true la primera vez.
func intentar(posicion: Vector3) -> bool:
	if recogido or global_position.distance_to(posicion) > RADIO:
		return false
	recogido = true
	visible = false
	return true
