class_name Fragmentos
extends Node3D
## v1.2 · Fragmentos de los obstáculos destructibles. SIN cuerpos físicos: arrays de posición/velocidad/giro con
## integración balística propia (arrastre y gravedad suave según el mundo) y un solo MultiMeshInstance3D (un draw call).
## Es un pool de capacidad fija por preset (DatosDestructibles.FRAGMENTOS_MAX): cuando se llena se recicla el fragmento más
## viejo, y todos se borran solos al acabar su vida (se encogen al final). También lleva la cola de los golpes de escombros:
## al romperse un destructible, quien estaba cerca recibe su golpe (Salud.recibir) cuando le llega el escombro (distancia
## / velocidad), con un tope de golpes pendientes. En headless no crea el MultiMesh pero toda la lógica funciona igual.

var mision: Mision = null
var capacidad: int = 0
var gravedad: float = 0.0

var _pos: PackedVector3Array = PackedVector3Array()
var _vel: PackedVector3Array = PackedVector3Array()
var _rot: PackedVector3Array = PackedVector3Array()
var _vrot: PackedVector3Array = PackedVector3Array()
var _tam: PackedFloat32Array = PackedFloat32Array()
var _t: PackedFloat32Array = PackedFloat32Array()
var _dur: PackedFloat32Array = PackedFloat32Array()
var _col: PackedColorArray = PackedColorArray()
var _activos: PackedInt32Array = PackedInt32Array()
var _libres: PackedInt32Array = PackedInt32Array()
## Golpes de escombros en camino: {"objetivo": Object, "t": float, "dano": float, "pos": Vector3, "jugador": bool}
var _pendientes: Array[Dictionary] = []
var _dibujo: MultiMeshInstance3D = null
var _multimalla: MultiMesh = null
var _azar: RandomNumberGenerator = RandomNumberGenerator.new()
var _material: StandardMaterial3D = null
## Cuántos golpes de escombros se han aplicado (las pruebas y el informe del bot lo leen).
var golpes_aplicados: int = 0


func configurar(cantidad: int, malla: StringName, gravedad_mundo: float) -> void:
	capacidad = maxi(cantidad, 1)
	gravedad = gravedad_mundo
	_azar.seed = 20260
	_pos.resize(capacidad)
	_vel.resize(capacidad)
	_rot.resize(capacidad)
	_vrot.resize(capacidad)
	_tam.resize(capacidad)
	_t.resize(capacidad)
	_dur.resize(capacidad)
	_col.resize(capacidad)
	_activos.clear()
	_libres.clear()
	for i: int in range(capacidad - 1, -1, -1):
		_libres.append(i)
	if Efectos.es_headless():
		return
	_multimalla = MultiMesh.new()
	_multimalla.transform_format = MultiMesh.TRANSFORM_3D
	_multimalla.use_colors = true
	_multimalla.mesh = Mallas.obtener(malla)
	_multimalla.instance_count = capacidad
	_multimalla.visible_instance_count = 0
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.9
	_material = material
	_dibujo = MultiMeshInstance3D.new()
	_dibujo.multimesh = _multimalla
	_dibujo.material_override = material
	_dibujo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Se mueven con el mundo: AABB grande para que nunca se recorten; se dibujan en _process con su adelanto.
	_dibujo.custom_aabb = AABB(Vector3(-20000, -20000, -20000), Vector3(40000, 40000, 40000))
	_dibujo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_dibujo)


## v1.3 M: los trozos brillan un poco con el color de las grietas de su mundo (se leen como parte de la roca que se rompió,
## no como cartón beis plano) — DatosDestructibles.FRAGMENTO_BRILLO.
func poner_brillo(col: Color) -> void:
	if _material == null:
		return
	_material.emission_enabled = true
	_material.emission = col
	_material.emission_energy_multiplier = DatosDestructibles.FRAGMENTO_BRILLO
	_material.rim_enabled = true
	_material.rim = 0.3
	_material.rim_tint = 0.6


func cantidad_activos() -> int:
	return _activos.size()


func cantidad_pendientes() -> int:
	return _pendientes.size()


## Lanza `cantidad` fragmentos desde `centro` (tamaño medio `tam` m, color `col`, rapidez base `rapidez` m/s) más un
## `impulso` común (hacia donde venía el disparo). Si el pool está lleno recicla los más viejos.
func lanzar(centro: Vector3, cantidad: int, tam: float, col: Color, rapidez: float, impulso: Vector3 = Vector3.ZERO) -> void:
	if capacidad <= 0:
		return
	for _k: int in range(cantidad):
		var i: int = _tomar()
		var dir: Vector3 = Vector3(_azar.randf_range(-1.0, 1.0), _azar.randf_range(-1.0, 1.0), _azar.randf_range(-1.0, 1.0))
		dir = dir.normalized() if dir.length_squared() > 0.01 else Vector3.UP
		_pos[i] = centro + dir * tam * _azar.randf_range(0.0, 1.2)
		_vel[i] = dir * rapidez * _azar.randf_range(0.45, 1.3) + impulso
		_rot[i] = Vector3(_azar.randf() * TAU, _azar.randf() * TAU, _azar.randf() * TAU)
		_vrot[i] = Vector3(_azar.randf_range(-6.0, 6.0), _azar.randf_range(-6.0, 6.0), _azar.randf_range(-6.0, 6.0))
		_tam[i] = tam * _azar.randf_range(0.6, 1.4)
		_dur[i] = DatosDestructibles.FRAGMENTOS_DURACION * _azar.randf_range(0.7, 1.1)
		_t[i] = _dur[i]
		_col[i] = col.darkened(_azar.randf_range(0.0, 0.35))


## Ranura libre o, si no queda ninguna, la del fragmento más viejo (el que menos vida le queda).
func _tomar() -> int:
	if not _libres.is_empty():
		var libre: int = _libres[_libres.size() - 1]
		_libres.resize(_libres.size() - 1)
		_activos.append(libre)
		return libre
	var mejor: int = _activos[0]
	for indice: int in _activos:
		if _t[indice] < _t[mejor]:
			mejor = indice
	return mejor


## Integra los fragmentos y los golpes de escombros pendientes `delta` segundos.
func avanzar(delta: float) -> void:
	var k: int = _activos.size() - 1
	var arrastre: float = maxf(0.0, 1.0 - DatosDestructibles.FRAGMENTOS_ARRASTRE * delta)
	while k >= 0:
		var i: int = _activos[k]
		_t[i] -= delta
		if _t[i] <= 0.0:
			_activos[k] = _activos[_activos.size() - 1]
			_activos.resize(_activos.size() - 1)
			_libres.append(i)
		else:
			_vel[i] = (_vel[i] + Vector3(0.0, -gravedad * delta, 0.0)) * arrastre
			_pos[i] += _vel[i] * delta
			_rot[i] += _vrot[i] * delta
		k -= 1
	_avanzar_golpes(delta)


func _physics_process(delta: float) -> void:
	avanzar(delta)


func _process(_delta: float) -> void:
	_dibujar()


func _dibujar() -> void:
	if _multimalla == null:
		return
	var n: int = _activos.size()
	var adelanto: float = Engine.get_physics_interpolation_fraction() / float(Engine.physics_ticks_per_second)
	for k: int in range(n):
		var i: int = _activos[k]
		# Se encogen en el último tercio de su vida y desaparecen.
		var escala: float = _tam[i] * clampf(_t[i] / (_dur[i] * 0.33), 0.0, 1.0)
		var giro: Basis = Basis.from_euler(_rot[i]).scaled(Vector3(1.0, 0.75, 1.15) * escala)
		_multimalla.set_instance_transform(k, Transform3D(giro, _pos[i] + _vel[i] * adelanto))
		_multimalla.set_instance_color(k, _col[i])
	_multimalla.visible_instance_count = n


# --- Escombros que dañan ---------------------------------------------------------------------------------------------

## Pone en camino el golpe de los escombros de algo que estalló en `centro` (radio `radio_roca`) a los enemigos vivos del
## alcance (el daño baja con la distancia) y, si `por_jugador`, al jugador si está encima. Una pasada por los enemigos
## (O(enemigos)) por cada rotura. Devuelve cuántos golpes quedaron en camino.
func escombros(centro: Vector3, radio_roca: float, por_jugador: bool) -> int:
	if mision == null or not is_instance_valid(mision):
		return 0
	var antes: int = _pendientes.size()
	var alcance: float = DatosDestructibles.ESCOMBROS_ALCANCE_BASE + radio_roca * DatosDestructibles.ESCOMBROS_ALCANCE_RADIO
	for enemigo: Enemigo in mision.enemigos:
		if _pendientes.size() >= DatosDestructibles.ESCOMBROS_MAX_PENDIENTES:
			break
		if not is_instance_valid(enemigo) or not enemigo.vivo() or enemigo is ParteJefe:
			continue
		var d: float = maxf(0.0, enemigo.global_position.distance_to(centro) - float(enemigo.datos["radio"]))
		if d > alcance:
			continue
		var dano: float = DatosDestructibles.ESCOMBROS_DANO * lerpf(1.0, DatosDestructibles.ESCOMBROS_DANO_MIN, d / alcance)
		encolar(enemigo, d / DatosDestructibles.ESCOMBROS_VELOCIDAD, dano, centro)
	var nave: Nave = mision.nave
	if por_jugador and nave != null and is_instance_valid(nave) and nave.activa and _pendientes.size() < DatosDestructibles.ESCOMBROS_MAX_PENDIENTES:
		var d_nave: float = nave.global_position.distance_to(centro)
		if d_nave <= radio_roca + DatosDestructibles.ESCOMBROS_JUGADOR_MARGEN:
			encolar(nave, d_nave / DatosDestructibles.ESCOMBROS_VELOCIDAD, DatosDestructibles.ESCOMBROS_JUGADOR_DANO, centro, true)
	return _pendientes.size() - antes


## Un golpe de escombros que llegará a `objetivo` (algo con `salud`) en `retraso` s. Respeta el tope de pendientes.
func encolar(objetivo: Object, retraso: float, dano: float, desde: Vector3, al_jugador: bool = false) -> void:
	if _pendientes.size() >= DatosDestructibles.ESCOMBROS_MAX_PENDIENTES:
		return
	_pendientes.append({"objetivo": objetivo, "t": retraso, "dano": dano, "pos": desde, "jugador": al_jugador})


func _avanzar_golpes(delta: float) -> void:
	var k: int = _pendientes.size() - 1
	while k >= 0:
		var golpe_pendiente: Dictionary = _pendientes[k]
		golpe_pendiente["t"] = float(golpe_pendiente["t"]) - delta
		if float(golpe_pendiente["t"]) <= 0.0:
			_pendientes.remove_at(k)
			_aplicar(golpe_pendiente)
		k -= 1


func _aplicar(pendiente: Dictionary) -> void:
	# v1.4: se lee como Variant: asignar a una variable tipada un enemigo ya liberado (derribado mientras los escombros
	# iban de camino) daba "Trying to assign invalid previously freed instance" antes de llegar a la comprobación.
	var destino: Variant = pendiente["objetivo"]
	if not is_instance_valid(destino):
		return
	var objetivo: Object = destino
	var salud: Salud = Capas.salud_de(objetivo)
	if salud == null or not salud.viva():
		return
	var golpe: Golpe
	if bool(pendiente["jugador"]):
		golpe = Golpe.new(float(pendiente["dano"]), Golpe.CHOQUE, null, pendiente["pos"])
		golpe.bando = Capas.BANDO_ENEMIGO
	else:
		golpe = Golpe.new(float(pendiente["dano"]), Golpe.EXPLOSION, mision.nave if mision != null else null, pendiente["pos"])
		golpe.bando = Capas.BANDO_JUGADOR
	if salud.recibir(golpe) > 0.0:
		golpes_aplicados += 1


func limpiar() -> void:
	for i: int in _activos:
		_libres.append(i)
	_activos.clear()
	_pendientes.clear()
	if _multimalla != null:
		_multimalla.visible_instance_count = 0
