class_name GestorBengalas
extends Node3D
## Pool fijo de señuelos / bengalas (contramedidas Top Gun, fase 10).
## Cada bengala desprendida viaja con inercia, frena con el aire y atrae misiles del bando contrario dentro de su cono.
## En headless es no-op visual (0 nodos de render).

const MAX_SENUELOS: int = 48

var _activos: PackedByteArray = PackedByteArray()
var _bandos: PackedInt32Array = PackedInt32Array()
var _pos: PackedVector3Array = PackedVector3Array()
var _vel: PackedVector3Array = PackedVector3Array()
var _vida: PackedFloat32Array = PackedFloat32Array()
var _vida_max: PackedFloat32Array = PackedFloat32Array()
var _reloj_humo: PackedFloat32Array = PackedFloat32Array()
var _indice: int = 0
var _mm_nodo: MultiMeshInstance3D = null
var _mm: MultiMesh = null


func _ready() -> void:
	_activos.resize(MAX_SENUELOS)
	_activos.fill(0)
	_bandos.resize(MAX_SENUELOS)
	_pos.resize(MAX_SENUELOS)
	_vel.resize(MAX_SENUELOS)
	_vida.resize(MAX_SENUELOS)
	_vida_max.resize(MAX_SENUELOS)
	_reloj_humo.resize(MAX_SENUELOS)
	if Efectos.es_headless():
		return
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	# Con transparencia el alfa del color por instancia (vida restante) desvanece la bengala al apagarse.
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(2.8, 2.3, 1.3, 1.0)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = Mallas.obtener(&"octaedro")
	_mm.instance_count = MAX_SENUELOS
	_mm.visible_instance_count = 0
	_mm_nodo = MultiMeshInstance3D.new()
	_mm_nodo.name = "PoolBengalas"
	_mm_nodo.multimesh = _mm
	_mm_nodo.material_override = mat
	_mm_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mm_nodo.custom_aabb = AABB(Vector3(-20000, -20000, -20000), Vector3(40000, 40000, 40000))
	_mm_nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_mm_nodo)


## Eyecta una ráfaga de bengalas hacia atrás y los costados. Devuelve cuántas se lanzaron.
func soltar(posicion: Vector3, base: Basis, vel_nave: Vector3, bando: int, _dueno: Node = null, cantidad: int = -1) -> int:
	var n: int = cantidad if cantidad > 0 else int(DatosArmas.CONTRAMEDIDAS["rafaga"])
	var rapidez_salida: float = float(DatosArmas.CONTRAMEDIDAS["velocidad_salida"])
	var vida_s: float = float(DatosArmas.CONTRAMEDIDAS["vida_senuelo"])
	for k: int in range(n):
		var i: int = _indice
		_indice = (_indice + 1) % MAX_SENUELOS
		var lado: float = -1.0 + 2.0 * float(k) / float(maxi(1, n - 1))
		var disp_y: float = Juego.rng.randf_range(-0.55, -0.15)
		var disp_x: float = lado * Juego.rng.randf_range(0.65, 1.05)
		var dir_local: Vector3 = Vector3(disp_x, disp_y, 0.72).normalized()
		_activos[i] = 1
		_bandos[i] = bando
		_pos[i] = posicion + base * Vector3(lado * 1.1, -0.4, 1.5)
		_vel[i] = vel_nave * 0.35 + (base * dir_local) * rapidez_salida
		_vida[i] = vida_s * Juego.rng.randf_range(0.9, 1.1)
		_vida_max[i] = _vida[i]
		_reloj_humo[i] = 0.0
	Efectos.soltar_bengalas(posicion, base, bando)
	return n


## Devuelve la posición del señuelo activo más cercano del bando contrario dentro de radio y cono, o Vector3.INF.
func senuelo_para(pos_misil: Vector3, dir_misil: Vector3, bando_misil: int, radio_max: float, cono_max: float) -> Vector3:
	var mejor: Vector3 = Vector3.INF
	var mejor_d2: float = radio_max * radio_max
	var dir_n: Vector3 = dir_misil.normalized() if dir_misil.length_squared() > 0.0001 else Vector3.FORWARD
	for i: int in range(MAX_SENUELOS):
		if _activos[i] == 0 or _bandos[i] == bando_misil:
			continue
		var hacia: Vector3 = _pos[i] - pos_misil
		var d2: float = hacia.length_squared()
		if d2 > mejor_d2 or d2 < 0.01:
			continue
		if dir_n.angle_to(hacia) <= cono_max:
			mejor_d2 = d2
			mejor = _pos[i]
	return mejor


func activas(bando: int = -1) -> int:
	var total: int = 0
	for i: int in range(MAX_SENUELOS):
		if _activos[i] == 1 and (bando < 0 or _bandos[i] == bando):
			total += 1
	return total


func limpiar() -> void:
	_activos.fill(0)
	if _mm != null:
		_mm.visible_instance_count = 0


func _physics_process(delta: float) -> void:
	var freno: float = exp(-float(DatosArmas.CONTRAMEDIDAS["freno_aire"]) * delta)
	var visibles: int = 0
	for i: int in range(MAX_SENUELOS):
		if _activos[i] == 0:
			continue
		_vida[i] -= delta
		if _vida[i] <= 0.0:
			_activos[i] = 0
			continue
		_vel[i] *= freno
		_pos[i] += _vel[i] * delta
		if _mm != null:
			var frac: float = clampf(_vida[i] / maxf(_vida_max[i], 0.1), 0.0, 1.0)
			var tam: float = 0.65 + 0.55 * frac
			_mm.set_instance_transform(visibles, Transform3D(Basis.from_scale(Vector3.ONE * tam), _pos[i]))
			var col: Color = Color(1.0, 0.92, 0.55, frac) if _bandos[i] == Capas.BANDO_JUGADOR else Color(1.0, 0.55, 0.25, frac)
			_mm.set_instance_color(visibles, col)
			visibles += 1
			_reloj_humo[i] -= delta
			if _reloj_humo[i] <= 0.0 and is_instance_valid(Efectos.mundo):
				_reloj_humo[i] = 0.075
				Efectos.mundo.emitir_humo(_pos[i], Vector3.UP * 1.2, 0.9, 0.55, Color(0.88, 0.85, 0.78, 0.42), true)
	if _mm != null:
		_mm.visible_instance_count = visibles
