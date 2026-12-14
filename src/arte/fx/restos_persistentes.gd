class_name RestosPersistentes
extends Node3D
## Restos que persisten unos segundos (DatosColisiones.REALISMO "restos_vida"): piezas que se desprenden de la nave o de los
## cazas derribados. Pool fijo en un único MultiMesh (sin nodos nuevos por frame); se mueven con arrastre y algo de caída,
## giran lentas, se enfrían (de naranja a gris) y se encogen al final. Solo corre _process mientras hay piezas vivas.
## La lógica de pool funciona en headless (sin malla); lo visual es no-op ahí.

var _max: int = 0
var _idx: int = 0
var _vivas: int = 0
var _pos: PackedVector3Array = PackedVector3Array()
var _vel: PackedVector3Array = PackedVector3Array()
var _rot: PackedVector3Array = PackedVector3Array()
var _vrot: PackedVector3Array = PackedVector3Array()
var _tam: PackedFloat32Array = PackedFloat32Array()
var _t: PackedFloat32Array = PackedFloat32Array()
var _dur: PackedFloat32Array = PackedFloat32Array()
var _col: PackedColorArray = PackedColorArray()
## Solo aspecto de las piezas (como el de EfectosMundo): no es azar de juego.
var _rng_fx: RandomNumberGenerator = RandomNumberGenerator.new()
var _mm: MultiMesh = null
var _nodo: MultiMeshInstance3D = null


func _init() -> void:
	_max = int(DatosColisiones.REALISMO["restos_max"])
	_pos.resize(_max)
	_vel.resize(_max)
	_rot.resize(_max)
	_vrot.resize(_max)
	_tam.resize(_max)
	_t.resize(_max)
	_dur.resize(_max)
	_col.resize(_max)
	set_process(false)


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var caja: BoxMesh = BoxMesh.new()
	caja.size = Vector3(1.0, 0.25, 1.6)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.6
	mat.metallic = 0.4
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.45, 0.1)
	mat.emission_energy_multiplier = 0.0
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = caja
	_mm.instance_count = _max
	_mm.visible_instance_count = 0
	_nodo = MultiMeshInstance3D.new()
	_nodo.name = "PoolRestos"
	_nodo.multimesh = _mm
	_nodo.material_override = mat
	_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nodo.custom_aabb = AABB(Vector3(-20000, -20000, -20000), Vector3(40000, 40000, 40000))
	_nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_nodo)


## Piezas vivas ahora mismo.
func vivas() -> int:
	return _vivas


func limpiar() -> void:
	_t.fill(0.0)
	_vivas = 0
	if _mm != null:
		_mm.visible_instance_count = 0
	set_process(false)


## Suelta `cantidad` piezas desde `pos` con la velocidad base `vel` más algo de dispersión (azar de efectos, no de juego).
func emitir(pos: Vector3, vel: Vector3, cantidad: int, tam: float, col: Color) -> void:
	if _max <= 0:
		return
	var vida: float = float(DatosColisiones.REALISMO["restos_vida"])
	for k: int in range(cantidad):
		var i: int = _idx
		_idx = (_idx + 1) % _max
		var dispersion: Vector3 = Vector3(_rng_fx.randf_range(-1.0, 1.0), _rng_fx.randf_range(-1.0, 1.0), _rng_fx.randf_range(-1.0, 1.0))
		_pos[i] = pos + dispersion * 0.6
		_vel[i] = vel + dispersion * 6.0
		_rot[i] = Vector3(float(k) * 1.3, float(k) * 2.1, float(k) * 0.7)
		_vrot[i] = dispersion * 4.0 + Vector3(1.0, 0.5, 0.8)
		_tam[i] = tam * (0.7 + 0.15 * float(k % 4))
		_t[i] = vida * (0.75 + 0.08 * float(k % 4))
		_dur[i] = _t[i]
		_col[i] = col
	_vivas = mini(_max, maxi(_vivas, 0) + cantidad)
	set_process(true)


## Avanza todas las piezas `delta` segundos (separado de _process para poder probarlo).
func avanzar(delta: float) -> void:
	var arrastre: float = exp(-float(DatosColisiones.REALISMO["restos_arrastre"]) * delta)
	var gravedad: float = float(DatosColisiones.REALISMO["restos_gravedad"])
	var vivas_ahora: int = 0
	for i: int in range(_max):
		if _t[i] <= 0.0:
			continue
		_t[i] -= delta
		if _t[i] <= 0.0:
			continue
		vivas_ahora += 1
		_vel[i] = Vector3(_vel[i].x * arrastre, _vel[i].y * arrastre - gravedad * delta, _vel[i].z * arrastre)
		_pos[i] += _vel[i] * delta
		_rot[i] += _vrot[i] * delta
	_vivas = vivas_ahora
	if _mm == null:
		return
	# Las piezas vivas se escriben juntas al principio del MultiMesh (no hay huecos).
	var n: int = 0
	for i: int in range(_max):
		if _t[i] <= 0.0:
			continue
		var f: float = clampf(_t[i] / _dur[i], 0.0, 1.0)
		var escala: float = _tam[i] * clampf(f * 4.0, 0.0, 1.0)
		var base: Basis = Basis.from_euler(_rot[i]).scaled(Vector3(escala, escala, escala))
		_mm.set_instance_transform(n, Transform3D(base, _pos[i]))
		var caliente: float = clampf((f - 0.8) * 5.0, 0.0, 1.0)
		_mm.set_instance_color(n, _col[i].lerp(Color(1.0, 0.5, 0.15), caliente))
		n += 1
	_mm.visible_instance_count = n


func _process(delta: float) -> void:
	avanzar(delta)
	if _vivas <= 0:
		set_process(false)
