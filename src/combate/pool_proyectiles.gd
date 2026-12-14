class_name PoolProyectiles
extends Node3D
## Proyectiles láser SIN cuerpos físicos: arrays de posición/velocidad, un rayo por tick con el segmento recorrido
## y dibujo con un solo MultiMeshInstance3D (un draw call). Las ranuras se reutilizan (pila de libres).

signal impacto(posicion: Vector3, golpe: Golpe, recibido: float)
signal esquivado(posicion: Vector3)
signal impacto_especial(tipo: StringName, posicion: Vector3, golpe: Golpe, colisionador: Object)

## Cono (rad) en el que una bala desviada busca a quien la disparó (GDD: ±25°).
const CONO_DESVIO: float = 0.4363323

var capacidad: int = 0
var mascara: int = Capas.BALAS_JUGADOR
var bando: int = Capas.BANDO_JUGADOR
var vida_max: float = 1.6
## Pool al que pasan las balas desviadas por un barrel roll (cambian de bando).
var reflejo: PoolProyectiles = null
## Arma de rebote (fase 9C): `func(punto: Vector3, golpeado: Object) -> Vector3` devuelve el siguiente blanco para el
## proyectil que rebota en un enemigo (Vector3.INF = ninguno: el proyectil se apaga). Lo pone la misión.
var buscador_rebote: Callable = Callable()

var posiciones: PackedVector3Array = PackedVector3Array()
var velocidades: PackedVector3Array = PackedVector3Array()
var vidas: PackedFloat32Array = PackedFloat32Array()
var danos: PackedFloat32Array = PackedFloat32Array()
var origenes: Array[Object] = []
var perforantes: PackedByteArray = PackedByteArray()
var rebotes: PackedInt32Array = PackedInt32Array()
var criticos: PackedByteArray = PackedByteArray()
var especiales: Array[StringName] = []
var radios_area: PackedFloat32Array = PackedFloat32Array()
var activos: PackedInt32Array = PackedInt32Array()
var _libres: PackedInt32Array = PackedInt32Array()
var _consulta: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
var _dibujo: MultiMeshInstance3D = null
var _multimalla: MultiMesh = null


func configurar(cantidad: int, mascara_colision: int, bando_disparo: int, material: StringName, duracion: float) -> void:
	capacidad = cantidad
	mascara = mascara_colision
	bando = bando_disparo
	vida_max = duracion
	posiciones.resize(capacidad)
	velocidades.resize(capacidad)
	vidas.resize(capacidad)
	danos.resize(capacidad)
	origenes.resize(capacidad)
	perforantes.resize(capacidad)
	perforantes.fill(0)
	rebotes.resize(capacidad)
	rebotes.fill(0)
	criticos.resize(capacidad)
	criticos.fill(0)
	especiales.resize(capacidad)
	radios_area.resize(capacidad)
	radios_area.fill(0.0)
	activos.clear()
	_libres.clear()
	for i: int in range(capacidad - 1, -1, -1):
		_libres.append(i)
		especiales[i] = &""
	_consulta.collision_mask = mascara
	_consulta.collide_with_areas = false
	_consulta.hit_back_faces = false
	_multimalla = MultiMesh.new()
	_multimalla.transform_format = MultiMesh.TRANSFORM_3D
	_multimalla.mesh = Mallas.obtener(&"laser")
	_multimalla.instance_count = capacidad
	_multimalla.visible_instance_count = 0
	_dibujo = MultiMeshInstance3D.new()
	_dibujo.multimesh = _multimalla
	_dibujo.material_override = Materiales.obtener(material)
	_dibujo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# El MultiMesh se mueve con el mundo: AABB grande para que nunca se recorte.
	_dibujo.custom_aabb = AABB(Vector3(-20000, -20000, -20000), Vector3(40000, 40000, 40000))
	# Se dibuja en _process con su propio adelanto (_dibujar): sin interpolación física del MultiMesh (si no, Godot avisa
	# "MultiMesh interpolation is being triggered from outside physics process" con ventana).
	_dibujo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_dibujo)


func cantidad_activos() -> int:
	return activos.size()


## Lanza un proyectil; devuelve la ranura o -1 si el pool está lleno.
func disparar(posicion: Vector3, velocidad: Vector3, dano: float, origen: Object = null) -> int:
	return disparar_avanzado(posicion, velocidad, dano, origen, {})


## Lanza un proyectil con propiedades especiales (perforante, rebotes, critico, especial, vida, radio_area).
func disparar_avanzado(posicion: Vector3, velocidad: Vector3, dano: float, origen: Object, extra: Dictionary) -> int:
	if _libres.is_empty():
		return -1
	var indice: int = _libres[_libres.size() - 1]
	_libres.resize(_libres.size() - 1)
	posiciones[indice] = posicion
	velocidades[indice] = velocidad
	vidas[indice] = float(extra.get("vida", vida_max))
	danos[indice] = dano
	origenes[indice] = origen
	perforantes[indice] = 1 if bool(extra.get("perforante", false)) else 0
	rebotes[indice] = int(extra.get("rebotes", 0))
	criticos[indice] = 1 if bool(extra.get("critico", false)) else 0
	especiales[indice] = StringName(extra.get("especial", &""))
	radios_area[indice] = float(extra.get("radio_area", 0.0))
	activos.append(indice)
	return indice


func limpiar() -> void:
	for indice: int in activos:
		_libres.append(indice)
		origenes[indice] = null
	activos.clear()
	if _multimalla != null:
		_multimalla.visible_instance_count = 0


func _physics_process(delta: float) -> void:
	if not is_inside_tree():
		return
	avanzar(delta, get_world_3d().direct_space_state)


func _process(_delta: float) -> void:
	_dibujar()


## Mueve todos los proyectiles y resuelve choques con un rayo por segmento recorrido.
func avanzar(delta: float, espacio: PhysicsDirectSpaceState3D) -> void:
	var k: int = activos.size() - 1
	while k >= 0:
		var indice: int = activos[k]
		var desde: Vector3 = posiciones[indice]
		var hasta: Vector3 = desde + velocidades[indice] * delta
		vidas[indice] -= delta
		var terminar: bool = vidas[indice] <= 0.0
		if espacio != null:
			_consulta.from = desde
			_consulta.to = hasta
			var choque: Dictionary = espacio.intersect_ray(_consulta)
			if not choque.is_empty():
				var seguir: bool = _resolver(indice, choque)
				if seguir:
					hasta = posiciones[indice]
				else:
					terminar = true
		posiciones[indice] = hasta
		if terminar:
			_liberar(k)
		k -= 1


## Devuelve true si el proyectil sigue volando (rebote o perforación activa).
func _resolver(indice: int, choque: Dictionary) -> bool:
	var punto: Vector3 = choque["position"]
	var colisionador: Object = choque["collider"]
	var salud: Salud = Capas.salud_de(colisionador)
	if salud == null:
		if rebotes[indice] > 0 and especiales[indice] == &"rebote":
			rebotes[indice] -= 1
			var normal: Vector3 = (choque["normal"] as Vector3).normalized()
			# Un rayo que nace dentro de la roca da normal (0,0,0): rebota hacia atrás (bounce exige normal unitaria).
			if not normal.is_normalized():
				normal = -velocidades[indice].normalized() if velocidades[indice] != Vector3.ZERO else Vector3.UP
			var vel_r: Vector3 = velocidades[indice].bounce(normal)
			velocidades[indice] = vel_r
			posiciones[indice] = punto + normal * 1.2
			return true
		impacto.emit(punto, null, 0.0)
		if especiales[indice] != &"":
			# Golpe sin aplicar (solo lleva el daño y la posición): lo usa el arma explosiva al tocar el mundo.
			var golpe_mundo: Golpe = Golpe.new(danos[indice], Golpe.LASER, origenes[indice] as Node if is_instance_valid(origenes[indice]) else null, punto)
			golpe_mundo.bando = bando
			impacto_especial.emit(especiales[indice], punto, golpe_mundo, null)
		return false
	var origen: Object = origenes[indice]
	var golpe: Golpe = Golpe.new(danos[indice], Golpe.LASER, origen as Node if is_instance_valid(origen) else null, punto)
	golpe.bando = bando
	golpe.perforante = perforantes[indice] == 1
	golpe.critico = criticos[indice] == 1
	var recibido: float = salud.recibir(golpe)
	if recibido <= 0.0 and salud.desvio > 0.0 and reflejo != null:
		# Desvío perfecto: la bala rebota hacia quien la disparó (si está en un cono de ±25° hacia atrás) y cambia de bando.
		var velocidad: Vector3 = velocidades[indice]
		var regreso: Vector3 = -velocidad.normalized()
		if is_instance_valid(origen) and origen is Node3D:
			var hacia_origen: Vector3 = ((origen as Node3D).global_position - punto).normalized()
			if hacia_origen.angle_to(regreso) <= CONO_DESVIO:
				regreso = hacia_origen
		reflejo.disparar(punto + regreso * 2.0, regreso * velocidad.length(), danos[indice] * salud.desvio_factor, colisionador)
		esquivado.emit(punto)
		return false
	impacto.emit(punto, golpe, recibido)
	if especiales[indice] != &"":
		impacto_especial.emit(especiales[indice], punto, golpe, colisionador)
	if perforantes[indice] == 1 and rebotes[indice] > 0 and recibido > 0.0:
		rebotes[indice] -= 1
		posiciones[indice] = punto + velocidades[indice].normalized() * 3.5
		return true
	# Pulso de rebote: salta al enemigo más cercano (lo elige la misión) con la misma rapidez.
	if especiales[indice] == &"rebote" and rebotes[indice] > 0 and buscador_rebote.is_valid():
		var siguiente: Vector3 = buscador_rebote.call(punto, colisionador)
		if siguiente != Vector3.INF:
			rebotes[indice] -= 1
			var rapidez: float = velocidades[indice].length()
			var dir: Vector3 = (siguiente - punto).normalized()
			velocidades[indice] = dir * rapidez
			posiciones[indice] = punto + dir * 3.0
			vidas[indice] = maxf(vidas[indice], 0.6)
			return true
	return false


## Apaga los proyectiles a menos de `radio` m de `centro` (habilidad de piloto, torpedo iónico). Devuelve cuántos.
func limpiar_radio(centro: Vector3, radio: float) -> int:
	var quitados: int = 0
	var r2: float = radio * radio
	var k: int = activos.size() - 1
	while k >= 0:
		if posiciones[activos[k]].distance_squared_to(centro) <= r2:
			_liberar(k)
			quitados += 1
		k -= 1
	return quitados


func _liberar(k: int) -> void:
	var indice: int = activos[k]
	activos[k] = activos[activos.size() - 1]
	activos.resize(activos.size() - 1)
	origenes[indice] = null
	_libres.append(indice)


func _dibujar() -> void:
	if _multimalla == null:
		return
	var n: int = activos.size()
	# Se dibuja entre ticks de física: posición extrapolada con la fracción de tick ya transcurrida.
	var adelanto: float = Engine.get_physics_interpolation_fraction() / float(Engine.physics_ticks_per_second)
	for k: int in range(n):
		var indice: int = activos[k]
		var posicion: Vector3 = posiciones[indice] + velocidades[indice] * adelanto
		_multimalla.set_instance_transform(k, Transform3D(Util3D.mirando(velocidades[indice]), posicion))
	_multimalla.visible_instance_count = n
