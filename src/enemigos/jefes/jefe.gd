class_name Jefe
extends Node3D
## Jefe genérico con partes destruibles (ARQUITECTURA §5, GDD §7), dirigido por datos/jefes.gd (j1..j6):
## - Partes (ParteJefe) pegadas al cuerpo, a un ROTOR que gira (anillos de Corona-IX, pétalos de ÁBACO-0) o que se
##   SUELTAN en una fase y vuelan solas (Alas de Acero de Krane). El núcleo es invulnerable hasta que se expone (por
##   fase, por sobrecalentamiento, por ventana de exposición o al no quedar otras partes).
## - 3 fases por % de la vida total de sus partes (o forzadas al romper N partes de un grupo).
## - Movimiento por fase: orbitar, anclado (con saltos entre puntos) o duelo (persigue al jugador como un caza).
## - Patrones de ataque por fase, TODOS con aviso (las partes que disparan parpadean + sonido; los rayos muestran su
##   línea guía; los saltos marcan el destino): abanico, radial, misiles, interceptables, invocar, rayo, onda,
##   embestida (con sobrecalentamiento) y salto.
## - Espectáculo: la parte rota explota en grande, sacude la cámara y su ataque desaparece del repertorio (el jefe
##   reacciona con el siguiente ataque antes); cada cambio de fase explota, sacude y cambia patrones y movimiento.
## Se derrota al destruir el núcleo; cada parte destruida suma 400 al puntaje de jefe (GDD §8.1).

signal derrotado(jefe: Jefe)
signal fase_cambio(fase: int)

var id: StringName = &""
var datos: Dictionary = {}
var mision: Mision = null
var centro: Vector3 = Vector3.ZERO
var base: Basis = Basis.IDENTITY
var tramo_indice: int = 0
var partes: Array[ParteJefe] = []
var fase: int = 1
var partes_destruidas: int = 0
var vencido: bool = false
var cerebro: Cerebro = Cerebro.new(&"mover")
var vida_max: float = 1.0
## Ataque en curso (clave de datos["ataques"]) o &"" entre ataques.
var ataque_actual: StringName = &""
var rotor: Node3D = null
var _modelo: Node3D = null
var _angulo: float = PI * 0.5
var _pausa: float = 2.0
var _ancla: Vector3 = Vector3.ZERO
var _punto_salto: int = -1
var _destino: Vector3 = Vector3.ZERO
var _origen_salto: Vector3 = Vector3.ZERO
## En la Madriguera el tramo enterrado no tiene casco ni partes que puedan recibir impactos.
var enterrado: bool = false
var _marcador: MeshInstance3D = null
var _salvas: int = 0
var _salva_numero: int = 0
var _salva_reloj: float = 0.0
var _carga_dir: Vector3 = Vector3.FORWARD
var _choco: bool = false
var _retirado: bool = false
var _ultimo: StringName = &""
var _invocados: Dictionary = {}
var _efectos: Array[Node] = []
var _reloj_exposicion: float = 0.0
var _esquiva_enfriamiento: float = 0.0
var _esquiva_t: float = 0.0
var _esquiva_dir: Vector3 = Vector3.ZERO
## v1.5 · Casco sólido: cuerpo estático con la envolvente convexa de cada malla grande del modelo (capa CASCO_JEFE). La
## nave choca con él al volar (barrido) y, si es el jefe el que se le echa encima, la aparta (_separar_nave).
var casco: StaticBody3D = null
var velocidad_mundo: Vector3 = Vector3.ZERO
var _radio_casco: float = 0.0
var _consulta_nave: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
var _esfera_nave: SphereShape3D = SphereShape3D.new()
var _choque_espera: float = 0.0
## Envolventes por modelo (puntos en el espacio del modelo), compartidas entre jefes del mismo tipo.
static var _envolventes: Dictionary = {}


func configurar(id_jefe: StringName, duenia: Mision, centro_arena: Vector3, base_arena: Basis, indice: int) -> void:
	id = id_jefe
	datos = DatosJefes.jefe(id_jefe)
	mision = duenia
	centro = centro_arena
	base = base_arena
	tramo_indice = indice


func _ready() -> void:
	_modelo = Modelos.visual(StringName(datos.get("visual", &"")))
	_modelo.name = "Casco"
	add_child(_modelo)
	rotor = Node3D.new()
	rotor.name = "Rotor"
	add_child(rotor)
	for radio: float in datos.get("anillos", []):
		var anillo: MeshInstance3D = MeshInstance3D.new()
		anillo.mesh = Mallas.obtener(&"onda")
		anillo.material_override = Materiales.obtener(&"acento_enemigo")
		anillo.scale = Vector3(radio, 3.0, radio)
		rotor.add_child(anillo)
	_crear_casco()
	_ancla = _mov().get("en", Vector3.ZERO)
	global_position = _punto_movimiento(null)
	global_basis = Util3D.mirando(-(base.z))
	var numero: int = 0
	for def: Dictionary in datos["partes"]:
		var parte: ParteJefe = ParteJefe.new()
		parte.preparar(self, def, numero)
		numero += 1
		(rotor if bool(def.get("rotor", false)) else self as Node3D).add_child(parte)
		parte.destruido.connect(_parte_destruida)
		mision.registrar_enemigo(parte, tramo_indice)
		partes.append(parte)
	vida_max = 0.0
	for parte: ParteJefe in partes:
		vida_max += parte.salud.vida_max
	_actualizar_proteccion()
	_pausa = float(datos["pausa"][0]) / Juego.factor(&"cadencia")


# --- Casco sólido (v1.5) ------------------------------------------------------------------------------------------

## Envolvente convexa de cada malla grande del modelo (las pequeñas —la llama del motor— no cuentan).
func _crear_casco() -> void:
	if not bool(datos.get("casco_solido", true)):
		return
	var clave: StringName = StringName(datos.get("visual", &""))
	if not _envolventes.has(clave):
		var lista: Array[Dictionary] = []
		for nodo: Node in _modelo.find_children("*", "MeshInstance3D", true, false):
			var malla: MeshInstance3D = nodo as MeshInstance3D
			if malla.mesh == null or malla.mesh.get_faces().size() < DatosColisiones.CASCO_JEFE_CARAS_MIN * 3:
				continue
			var convexa: ConvexPolygonShape3D = malla.mesh.create_convex_shape(true, true)
			if convexa == null or convexa.points.size() < 4:
				continue
			# Transformación de la malla respecto a la raíz del modelo (el modelo aún puede no estar en el árbol).
			var local: Transform3D = malla.transform
			var padre: Node = malla.get_parent()
			while padre != null and padre != _modelo:
				if padre is Node3D:
					local = (padre as Node3D).transform * local
				padre = padre.get_parent()
			var puntos: PackedVector3Array = PackedVector3Array()
			for p: Vector3 in convexa.points:
				puntos.append(local * p)
			lista.append({"puntos": puntos})
		_envolventes[clave] = lista
	var formas: Array = _envolventes[clave]
	if formas.is_empty():
		return
	casco = StaticBody3D.new()
	casco.name = "CascoFisico"
	casco.collision_layer = Capas.CASCO_JEFE
	casco.collision_mask = 0
	casco.transform = _modelo.transform
	for forma: Dictionary in formas:
		var convexa_forma: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
		convexa_forma.points = forma["puntos"]
		var colision: CollisionShape3D = CollisionShape3D.new()
		colision.shape = convexa_forma
		casco.add_child(colision)
		for p: Vector3 in convexa_forma.points:
			_radio_casco = maxf(_radio_casco, (casco.transform * p).length())
	add_child(casco)
	_consulta_nave.shape = _esfera_nave
	_consulta_nave.collision_mask = Capas.CASCO_JEFE | Capas.PARTES_JEFE
	_consulta_nave.collide_with_areas = false


func _apagar_casco() -> void:
	if casco != null and is_instance_valid(casco):
		casco.collision_layer = 0


## El jefe se movió `movimiento` este tick. Si con eso su casco (o una parte) pasó por encima de la nave o la tocó, la
## nave sale empujada: nunca queda dentro ni se la atraviesa, vaya el jefe a la velocidad que vaya.
func _separar_nave(nave: Nave, movimiento: Vector3, delta: float) -> void:
	_choque_espera = maxf(0.0, _choque_espera - delta)
	if nave == null or casco == null or casco.collision_layer == 0 or not is_inside_tree():
		return
	var radio: float = float(nave.datos["radio_colision"])
	var alcance: float = _radio_casco + float(datos.get("flanqueo", 0.0)) + radio + movimiento.length() + 12.0
	if nave.global_position.distance_squared_to(global_position) > alcance * alcance and partes_vivas().size() < 1:
		return
	var espacio: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	_esfera_nave.radius = radio
	_consulta_nave.exclude = [nave.get_rid()]
	# 1) Barrido: visto desde el jefe, la nave vino desde (su sitio + movimiento) hasta su sitio.
	if movimiento.length_squared() > 0.0001:
		_consulta_nave.transform = Transform3D(Basis.IDENTITY, nave.global_position + movimiento)
		_consulta_nave.motion = -movimiento
		var tramo_libre: PackedFloat32Array = espacio.cast_motion(_consulta_nave)
		if tramo_libre.size() == 2 and tramo_libre[0] < 1.0:
			var arrastre: Vector3 = movimiento * (1.0 - tramo_libre[0])
			_golpear_nave(nave, arrastre + movimiento.normalized() * DatosColisiones.SEPARACION, movimiento.normalized(),
				nave.global_position - movimiento.normalized() * radio)
	# 2) Reposo: si aún se tocan (el jefe gira, una parte del rotor la alcanza), sale por la normal.
	_consulta_nave.motion = Vector3.ZERO
	for _i: int in range(DatosColisiones.CASCO_JEFE_ITERACIONES):
		_consulta_nave.transform = Transform3D(Basis.IDENTITY, nave.global_position)
		var contacto: Dictionary = espacio.get_rest_info(_consulta_nave)
		if contacto.is_empty():
			break
		var normal: Vector3 = contacto["normal"]
		var punto: Vector3 = contacto["point"]
		if not normal.is_normalized():
			normal = (nave.global_position - global_position).normalized()
		var hundida: float = radio - (nave.global_position - punto).dot(normal)
		if hundida <= 0.0:
			break
		_golpear_nave(nave, normal * (hundida + DatosColisiones.SEPARACION), normal, punto)


func _golpear_nave(nave: Nave, salida: Vector3, normal: Vector3, punto: Vector3) -> void:
	# El daño del choque tiene su propia espera en la nave; aquí solo se evita repetir la sacudida cada tick.
	nave.empuje_de_jefe(salida, normal, velocidad_mundo if _choque_espera <= 0.0 else nave.velocidad_mundo, punto)
	_choque_espera = DatosColisiones.CASCO_JEFE_ESPERA


# --- Consultas --------------------------------------------------------------------------------------------------

func fraccion_vida() -> float:
	var vida: float = 0.0
	for parte: ParteJefe in partes:
		if is_instance_valid(parte) and parte.vivo():
			vida += parte.salud.vida
	return clampf(vida / maxf(vida_max, 1.0), 0.0, 1.0)


func nucleo() -> ParteJefe:
	for parte: ParteJefe in partes:
		if is_instance_valid(parte) and parte.es_nucleo:
			return parte
	return null


func partes_vivas(grupo: StringName = &"") -> Array[ParteJefe]:
	var lista: Array[ParteJefe] = []
	for parte: ParteJefe in partes:
		if is_instance_valid(parte) and parte.vivo() and (grupo == &"" or parte.grupo == grupo):
			lista.append(parte)
	return lista


## Nombre de la fase actual para el HUD (vacío si el jefe no les da nombre).
func nombre_fase() -> String:
	var nombres: Array = datos.get("nombres_fase", [])
	return String(nombres[fase - 1]) if fase - 1 < nombres.size() else ""


func embistiendo() -> bool:
	return cerebro.estado == &"embestida"


func nucleo_expuesto() -> bool:
	if fase >= int(datos["nucleo_desde_fase"]) or cerebro.estado == &"sobrecalentado":
		return true
	var exposiciones: Array = datos.get("exposicion", [])
	if fase - 1 < exposiciones.size():
		var ventana: Dictionary = exposiciones[fase - 1]
		if not ventana.is_empty():
			var ciclo: float = float(ventana["ciclo"])
			if fposmod(_reloj_exposicion, ciclo) >= ciclo - float(ventana["abierto"]):
				return true
	# Sin otras partes el núcleo queda siempre expuesto (nunca se atasca la pelea).
	for parte: ParteJefe in partes:
		if is_instance_valid(parte) and parte.vivo() and not parte.es_nucleo:
			return false
	return true


func _actualizar_proteccion() -> void:
	var n: ParteJefe = nucleo()
	if n != null and n.vivo():
		n.proteger(not nucleo_expuesto())


func _mov() -> Dictionary:
	var lista: Array = datos["movimiento"]
	return lista[clampi(fase - 1, 0, lista.size() - 1)]


func _ataque(clave: StringName) -> Dictionary:
	return (datos["ataques"] as Dictionary)[clave]


# --- Partes y fases ---------------------------------------------------------------------------------------------

func _parte_destruida(enemigo: Enemigo, por_jugador: bool) -> void:
	# Retirada (checkpoint) no es destrucción: la parte sigue con vida.
	if vencido or _retirado or enemigo.salud.viva():
		return
	var parte: ParteJefe = enemigo as ParteJefe
	partes_destruidas += 1
	if por_jugador:
		mision.puntaje_jefe += DatosPuntaje.PARTE_JEFE
	# Espectáculo: estallido grande de la parte y sacudida.
	mision.explosiones.crear(parte.global_position, float(parte.datos["radio"]) * 3.5)
	Efectos.agregar_trauma(0.45)
	Sonido.efecto(&"explosion_jefe", parte.global_position)
	Efectos.parte_jefe_destruida(parte)
	if parte.es_nucleo:
		_vencer()
		return
	# Si su grupo estaba avisando un ataque y ya no queda nadie para dispararlo, el jefe cambia de patrón ya.
	if ataque_actual != &"" and cerebro.estado == &"aviso":
		var desde: StringName = StringName(_ataque(ataque_actual).get("desde", &"cuerpo"))
		if desde == parte.grupo and partes_vivas(desde).is_empty():
			_fin_ataque()
	_pausa = minf(_pausa, 0.8)
	_revisar_fase()
	_actualizar_proteccion()


func _revisar_fase() -> void:
	var fraccion: float = fraccion_vida()
	var umbrales: Array = datos["fases"]
	var nueva: int = 1
	for i: int in range(umbrales.size()):
		if fraccion < float(umbrales[i]):
			nueva = i + 2
	var forzada: Dictionary = datos.get("fase_por_partes", {})
	if not forzada.is_empty():
		var rotas: int = 0
		for parte: ParteJefe in partes:
			if is_instance_valid(parte) and parte.grupo == StringName(forzada["grupo"]):
				if not parte.vivo():
					rotas += 1
		if rotas >= int(forzada["cantidad"]):
			nueva = maxi(nueva, int(forzada["fase"]))
	if nueva > fase:
		_cambiar_fase(nueva)


func _cambiar_fase(nueva: int) -> void:
	fase = nueva
	_ancla = _mov().get("en", _ancla)
	for parte: ParteJefe in partes:
		if is_instance_valid(parte) and parte.vivo() and parte.suelta_en_fase > 0 and fase >= parte.suelta_en_fase:
			parte.soltar()
	_actualizar_proteccion()
	var donde: Vector3 = global_position
	var n: ParteJefe = nucleo()
	if n != null and n.vivo():
		donde = n.global_position
	mision.explosiones.crear(donde, 16.0)
	Efectos.agregar_trauma(0.6)
	Sonido.efecto(&"jefe_fase", global_position)
	Efectos.jefe_cambio_fase(self, donde, fase)
	var nombre: String = nombre_fase()
	if not nombre.is_empty():
		mision.cartel(tr(nombre))
	_pausa = minf(_pausa, 1.2)
	fase_cambio.emit(fase)
	Eventos.jefe_fase.emit(fase)


func _vencer() -> void:
	vencido = true
	_apagar_casco()
	mision.puntaje_jefe += DatosPuntaje.JEFE
	_apagar_efectos()
	if _marcador != null:
		_marcador.visible = false
	for parte: ParteJefe in partes:
		if is_instance_valid(parte) and parte.vivo():
			parte.explotar_sin_puntaje()
	mision.explosiones.crear(global_position, 24.0)
	Efectos.agregar_trauma(1.0)
	Sonido.efecto(&"explosion_jefe", global_position)
	Efectos.muerte_jefe(self)
	_modelo.visible = false
	rotor.visible = false
	derrotado.emit(self)


## Reintento (fase 7, B-024): las partes que el jugador ya rompió en intentos anteriores vuelven rotas (sin puntaje);
## el núcleo siempre vuelve entero. La fase se recalcula con la vida que queda.
func quitar_partes(ids: Array[StringName]) -> void:
	for parte: ParteJefe in partes:
		if is_instance_valid(parte) and parte.vivo() and not parte.es_nucleo and parte.id_parte in ids:
			parte.salud.vida = 0.0
			parte.explotar_sin_puntaje()
	_revisar_fase()
	_actualizar_proteccion()


## Quita el jefe sin derrota (reinicio de checkpoint).
func retirar() -> void:
	_retirado = true
	_apagar_casco()
	_apagar_efectos()
	for parte: ParteJefe in partes:
		if is_instance_valid(parte):
			parte.retirar()
	queue_free()


func _apagar_efectos() -> void:
	for efecto: Node in _efectos:
		if is_instance_valid(efecto):
			efecto.queue_free()
	_efectos.clear()


# --- Ciclo ------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if vencido or _retirado:
		return
	var pos_antes: Vector3 = global_position
	var estaba_enterrado: bool = enterrado
	cerebro.avanzar(delta)
	_reloj_exposicion += delta
	_esquiva_enfriamiento -= delta
	_revisar_fase()
	_actualizar_proteccion()
	var nave: Nave = mision.nave if mision.nave != null and mision.nave.activa else null
	_animar_rotor(delta)
	_mover_sueltas(delta, nave)
	_esquivar(delta, nave)
	match cerebro.estado:
		&"mover":
			_mover(delta, nave)
			_pausa -= delta
			if _pausa <= 0.0 and nave != null:
				_elegir_ataque(nave)
		&"aviso":
			var a: Dictionary = _ataque(ataque_actual)
			if not StringName(a["tipo"]) in [&"embestida", &"salto"]:
				_mover(delta, nave)
			if cerebro.cumplido(float(a["aviso"])):
				_disparar(nave)
		&"ataque":
			_mover(delta, nave)
			_continuar_ataque(delta, nave)
		&"embestida":
			_embestir(delta, nave)
		&"sobrecalentado":
			if cerebro.cumplido(float(_ataque(ataque_actual)["sobrecalentado"])):
				_fin_ataque()
		&"salto":
			var a_salto: Dictionary = _ataque(ataque_actual)
			var t: float = clampf(cerebro.tiempo / float(a_salto.get("viaje", 0.6)), 0.0, 1.0)
			var profundidad: float = float(a_salto.get("profundidad", 0.0))
			if profundidad > 0.0:
				_viajar_enterrado(t, profundidad)
			else:
				global_position = _origen_salto.lerp(_destino, smoothstep(0.0, 1.0, t))
			if t >= 1.0:
				_ancla = (datos["puntos"] as Array)[_punto_salto]
				# v1.5: un jefe que orbita sigue su órbita desde donde reapareció (no vuelve cruzando la arena).
				_angulo = atan2(_ancla.z, _ancla.x)
				if a_salto.has("luego") and nave != null and _disponible(StringName(a_salto["luego"])):
					_iniciar_ataque(StringName(a_salto["luego"]), nave)
				else:
					_fin_ataque()
	if nave != null and cerebro.estado != &"embestida" and cerebro.estado != &"salto":
		var hacia: Vector3 = nave.global_position - global_position
		global_basis = Util3D.mirando(Util3D.girar_hacia(-global_basis.z, hacia, float(datos.get("giro_cuerpo", 0.8)) * delta))
	var movimiento: Vector3 = Vector3.ZERO if estaba_enterrado or enterrado else global_position - pos_antes
	velocidad_mundo = movimiento / maxf(delta, 0.0001)
	_separar_nave(nave, movimiento, delta)


func _viajar_enterrado(t: float, profundidad: float) -> void:
	var hundido: bool = t >= 0.25 and t < 0.75
	var punto: Vector3 = _origen_salto if t < 0.5 else _destino
	var inmersion: float = smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.75, 1.0, t))
	global_position = punto - base.y * profundidad * inmersion
	if hundido or t >= 1.0:
		reset_physics_interpolation()
	_modelo.visible = not hundido
	for parte: ParteJefe in partes:
		if is_instance_valid(parte) and parte.vivo() and not parte.suelta:
			parte.visible = not hundido
	if t >= 1.0:
		_cambiar_entierro(false)
		if is_instance_valid(_marcador):
			_marcador.visible = false


func _cambiar_entierro(si: bool) -> void:
	enterrado = si
	if is_instance_valid(casco):
		casco.collision_layer = 0 if si else Capas.CASCO_JEFE
	for parte: ParteJefe in partes:
		if is_instance_valid(parte) and parte.vivo() and not parte.suelta:
			parte.collision_layer = 0 if si else Capas.PARTES_JEFE


## Punto al que va el cuerpo según el movimiento de la fase.
func _punto_movimiento(nave: Nave) -> Vector3:
	var mov: Dictionary = _mov()
	match StringName(mov["modo"]):
		&"anclado":
			return centro + base * _ancla
		&"duelo":
			if nave == null:
				return global_position
			var relativo: Vector3 = global_position - nave.global_position
			relativo.y *= 0.3
			if relativo.length_squared() < 1.0:
				relativo = -nave.frente()
			# Gira alrededor del jugador manteniendo la distancia (y algo de altura).
			var giro: Vector3 = relativo.normalized().rotated(Vector3.UP, float(mov["velocidad_angular"]) * 0.1)
			var punto: Vector3 = nave.global_position + giro * float(mov["distancia"]) + Vector3.UP * float(mov.get("altura", 0.0))
			return centro + (punto - centro).limit_length(float(mov["limite"]))
		_:
			var radio: float = float(mov["radio"])
			var altura: float = sin(_angulo * 2.0) * float(mov.get("altura", 0.0))
			return centro + base * (Vector3(cos(_angulo) * radio, altura, sin(_angulo) * radio) + (mov.get("en", Vector3.ZERO) as Vector3))


func _mover(delta: float, nave: Nave) -> void:
	var mov: Dictionary = _mov()
	var modo: StringName = StringName(mov["modo"])
	if modo == &"orbitar":
		_angulo += float(mov["velocidad"]) * delta
	var objetivo: Vector3 = _punto_movimiento(nave)
	if modo == &"duelo":
		global_position = global_position.move_toward(objetivo, float(mov["velocidad"]) * delta)
	else:
		global_position = global_position.lerp(objetivo, 1.0 - exp(-float(datos.get("regreso", 1.2)) * delta))


## Gira el rotor y abre/cierra sus partes según la fase (pétalos que se despliegan).
func _animar_rotor(delta: float) -> void:
	var giros: Array = datos.get("giro_rotor", [])
	if fase - 1 < giros.size():
		rotor.rotate_y(float(giros[fase - 1]) * delta)
	var aperturas: Array = datos.get("apertura_rotor", [])
	if fase - 1 >= aperturas.size():
		return
	var apertura: float = float(aperturas[fase - 1])
	for parte: ParteJefe in partes:
		if is_instance_valid(parte) and parte.vivo() and not parte.suelta and parte.get_parent() == rotor:
			parte.position = parte.position.lerp(parte.en * apertura, 1.0 - exp(-1.5 * delta))


## Partes sueltas (Alas de Acero): flanquean al jugador, una a cada lado del eje jefe→jugador (no del rumbo del
## jugador: si no, huirían de él al girar hacia ellas), mirándolo.
func _mover_sueltas(delta: float, nave: Nave) -> void:
	var lado: float = 1.0
	for parte: ParteJefe in partes:
		if not is_instance_valid(parte) or not parte.vivo() or not parte.suelta:
			continue
		var objetivo: Vector3 = global_position + global_basis.x * 40.0 * lado
		if nave != null:
			var derecha: Vector3 = Util3D.mirando(nave.global_position - global_position).x
			objetivo = nave.global_position + derecha * float(datos.get("flanqueo", 80.0)) * lado + Vector3.UP * 15.0
			objetivo = centro + (objetivo - centro).limit_length(float(_mov().get("limite", 400.0)))
			parte.global_basis = Util3D.mirando(nave.global_position - parte.global_position)
		parte.global_position = parte.global_position.move_toward(objetivo, float(datos.get("velocidad_sueltas", 70.0)) * delta)
		lado = -lado


## Barrel roll defensivo (Krane, F1): si el jugador lo apunta sin tenerlo fijado, esquiva de lado y es inmune a
## proyectiles mientras gira.
func _esquivar(delta: float, nave: Nave) -> void:
	if _esquiva_t > 0.0:
		_esquiva_t -= delta
		global_position += _esquiva_dir * float(datos.get("esquiva_impulso", 45.0)) * delta
		_modelo.basis = Basis(Vector3.FORWARD, (1.0 - _esquiva_t / 0.45) * TAU)
		if _esquiva_t <= 0.0:
			_modelo.basis = Basis.IDENTITY
		return
	var fases_esquiva: Array = datos.get("esquiva_sin_fijar", [])
	if nave == null or _esquiva_enfriamiento > 0.0 or not fase in fases_esquiva:
		return
	var hacia: Vector3 = global_position - nave.global_position
	if hacia.length() > 320.0 or nave.frente().angle_to(hacia) > 0.08:
		return
	for parte: ParteJefe in partes:
		if is_instance_valid(parte) and nave.fijacion.fijado(parte):
			return
	_esquiva_t = 0.45
	_esquiva_enfriamiento = float(datos.get("esquiva_enfriamiento", 2.5))
	_esquiva_dir = nave.frente().cross(Vector3.UP).normalized() * (1.0 if Juego.rng.randf() < 0.5 else -1.0)
	for parte: ParteJefe in partes:
		if is_instance_valid(parte) and parte.vivo() and not parte.suelta:
			parte.salud.esquiva = 0.45
	Sonido.efecto(&"barrel_roll", global_position)


# --- Ataques ----------------------------------------------------------------------------------------------------

func _disponible(clave: StringName) -> bool:
	var a: Dictionary = _ataque(clave)
	var desde: StringName = StringName(a.get("desde", &"cuerpo"))
	if not desde in [&"cuerpo", &"nucleo"] and partes_vivas(desde).is_empty():
		return false
	match StringName(a["tipo"]):
		&"invocar":
			return _vivos_invocados(clave) < int(a["maximo"])
		&"salto":
			return (datos.get("puntos", []) as Array).size() >= 2
	return true


func _elegir_ataque(nave: Nave) -> void:
	var lista: Array = (datos["patrones"] as Array)[clampi(fase - 1, 0, (datos["patrones"] as Array).size() - 1)]
	var opciones: Array[StringName] = []
	for clave: Variant in lista:
		if _disponible(StringName(clave)):
			opciones.append(StringName(clave))
	if opciones.size() > 1 and _ultimo in opciones:
		opciones.erase(_ultimo)
	if opciones.is_empty():
		_pausa = 1.0
		return
	_iniciar_ataque(opciones[Juego.rng.randi_range(0, opciones.size() - 1)], nave)


func _iniciar_ataque(clave: StringName, nave: Nave) -> void:
	ataque_actual = clave
	_ultimo = clave
	var a: Dictionary = _ataque(clave)
	for emisor: Node3D in _emisores(a):
		var parte: ParteJefe = emisor as ParteJefe
		if parte != null:
			parte.avisar()
	if StringName(a.get("desde", &"cuerpo")) == &"cuerpo" or StringName(a["tipo"]) == &"embestida":
		for parte: ParteJefe in partes_vivas():
			parte.avisar()
	Sonido.efecto(StringName(a.get("sonido", DatosJefes.SONIDO_AVISO.get(StringName(a["tipo"]), &"jefe_aviso"))), global_position)
	Eventos.jefe_ataque.emit(StringName(a["tipo"]), float(a["aviso"]))
	match StringName(a["tipo"]):
		&"rayo":
			_crear_rayos(a, nave)
		&"embestida":
			_carga_dir = (nave.global_position - global_position).normalized()
		&"salto":
			_preparar_salto()
	cerebro.cambiar(&"aviso")


## Quién dispara: las partes vivas del grupo `desde`, el núcleo o el cuerpo.
func _emisores(a: Dictionary) -> Array[Node3D]:
	var lista: Array[Node3D] = []
	var desde: StringName = StringName(a.get("desde", &"cuerpo"))
	if desde == &"cuerpo":
		lista.append(self)
	elif desde == &"nucleo":
		var n: ParteJefe = nucleo()
		lista.append(n if n != null and n.vivo() else self as Node3D)
	else:
		for parte: ParteJefe in partes_vivas(desde):
			lista.append(parte)
	return lista


func _disparar(nave: Nave) -> void:
	var a: Dictionary = _ataque(ataque_actual)
	_calmar_partes()
	if nave == null and StringName(a["tipo"]) != &"rayo":
		_fin_ataque()
		return
	match StringName(a["tipo"]):
		&"abanico", &"radial", &"onda":
			_salvas = int(a.get("salvas", 1))
			_salva_numero = 0
			_salva_reloj = 0.0
			cerebro.cambiar(&"ataque")
		&"rayo":
			cerebro.cambiar(&"ataque")
		&"misiles":
			_misiles(a, nave)
			_fin_ataque()
		&"interceptables":
			_interceptables(a, nave)
			_fin_ataque()
		&"invocar":
			_invocar(a)
			_fin_ataque()
		&"embestida":
			_carga_dir = (nave.global_position - global_position).normalized()
			_choco = false
			cerebro.cambiar(&"embestida")
		&"salto":
			_origen_salto = global_position
			if a.has("profundidad"):
				_cambiar_entierro(true)
			elif _marcador != null:
				_marcador.visible = false
			cerebro.cambiar(&"salto")
		_:
			_fin_ataque()


func _continuar_ataque(delta: float, nave: Nave) -> void:
	var a: Dictionary = _ataque(ataque_actual)
	if StringName(a["tipo"]) == &"rayo":
		if cerebro.cumplido(float(a["duracion"])):
			_fin_ataque()
		return
	_salva_reloj -= delta
	if _salva_reloj > 0.0:
		return
	if _salvas <= 0:
		_fin_ataque()
		return
	_salva_reloj = float(a.get("intervalo", 0.4))
	match StringName(a["tipo"]):
		&"abanico":
			if nave != null:
				_abanico(a, nave)
		&"radial":
			_radial(a)
		&"onda":
			_onda(a)
	_salva_numero += 1
	_salvas -= 1


func _fin_ataque() -> void:
	_calmar_partes()
	ataque_actual = &""
	var pausas: Array = datos["pausa"]
	_pausa = float(pausas[clampi(fase - 1, 0, pausas.size() - 1)]) / Juego.factor(&"cadencia")
	cerebro.cambiar(&"mover")
	_actualizar_proteccion()


func _calmar_partes() -> void:
	for parte: ParteJefe in partes:
		if is_instance_valid(parte):
			parte.calmar()


## Abanico de tiros hacia el punto de intercepción desde cada emisor (horizontal o vertical).
func _abanico(a: Dictionary, nave: Nave) -> void:
	var tiros: int = int(a["tiros"])
	var apertura: float = float(a["apertura"])
	var rapidez: float = float(a["velocidad"]) * Juego.factor(&"velocidad_bala")
	var dano: float = float(a["dano"]) * Juego.factor(&"dano")
	for emisor: Node3D in _emisores(a):
		var salida: Vector3 = emisor.global_position
		var centro_tiro: Vector3 = (Util3D.intercepcion(salida, nave.global_position, nave.velocidad_mundo, rapidez) - salida).normalized()
		var marco: Basis = Util3D.mirando(centro_tiro)
		var eje: Vector3 = marco.x if bool(a.get("vertical", false)) else marco.y
		for i: int in range(tiros):
			var angulo: float = (float(i) - float(tiros - 1) * 0.5) * apertura
			mision.pool_enemigos.disparar(salida + centro_tiro * 6.0, centro_tiro.rotated(eje, angulo) * rapidez, dano, emisor)
	Sonido.efecto(&"laser_enemigo", global_position)


## Cortina radial: anillo de tiros en el plano del jefe (o el horizontal), girado un poco en cada salva.
func _radial(a: Dictionary) -> void:
	var tiros: int = int(a["tiros"])
	var rapidez: float = float(a["velocidad"]) * Juego.factor(&"velocidad_bala")
	var dano: float = float(a["dano"]) * Juego.factor(&"dano")
	var eje: Vector3 = Vector3.UP if StringName(a.get("plano", &"horizontal")) == &"horizontal" else global_basis.z
	var inicio: Vector3 = eje.cross(Vector3.RIGHT if absf(eje.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD).normalized()
	var desfase: float = float(a.get("desfase", 0.12)) * float(_salva_numero)
	for emisor: Node3D in _emisores(a):
		for i: int in range(tiros):
			var dir: Vector3 = inicio.rotated(eje, desfase + TAU * float(i) / float(tiros))
			mision.pool_enemigos.disparar(emisor.global_position + dir * 6.0, dir * rapidez, dano, emisor)
	Sonido.efecto(&"laser_enemigo", global_position)


func _misiles(a: Dictionary, nave: Nave) -> void:
	var datos_misil: Dictionary = {
		"dano": float(a["dano"]) * Juego.factor(&"dano"), "velocidad": float(a["velocidad"]),
		"giro": float(a["giro"]), "vida": float(a["vida"]), "proximidad": float(a.get("proximidad", 4.0)),
	}
	var emisores: Array[Node3D] = _emisores(a)
	for k: int in range(int(a["cantidad"])):
		var emisor: Node3D = emisores[k % emisores.size()]
		var abierto: Vector3 = (global_basis.y + global_basis.x * (float(k % 3) - 1.0) * 0.5).normalized()
		mision.misiles_enemigos.lanzar(emisor.global_position + abierto * 5.0, abierto, nave, datos_misil, emisor)
	Sonido.efecto(&"misil_enemigo", global_position)


## Proyectiles interceptables (rocas, esferas voltaicas, morteros): enemigos pequeños que se pueden derribar.
func _interceptables(a: Dictionary, nave: Nave) -> void:
	var emisores: Array[Node3D] = _emisores(a)
	var rng: RandomNumberGenerator = Juego.rng
	var dispersion: float = float(a.get("dispersion", 0.35))
	for k: int in range(int(a["cantidad"])):
		var emisor: Node3D = emisores[k % emisores.size()]
		var hacia: Vector3 = (nave.global_position - emisor.global_position).normalized()
		var dir: Vector3 = (hacia + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 1), rng.randf_range(-1, 1)) * dispersion).normalized()
		var punto: Vector3 = emisor.global_position + dir * 8.0
		mision.crear_enemigo(StringName(a["enemigo"]), Transform3D(Util3D.mirando(dir), punto), tramo_indice)
	Sonido.efecto(&"misil_enemigo", global_position)


func _vivos_invocados(clave: StringName) -> int:
	var vivos: Array[Enemigo] = []
	# Sin tipo en el bucle: la lista puede tener instancias ya liberadas.
	for valor: Variant in _invocados.get(clave, []):
		if is_instance_valid(valor) and (valor as Enemigo).vivo():
			vivos.append(valor as Enemigo)
	_invocados[clave] = vivos
	return vivos.size()


func _invocar(a: Dictionary) -> void:
	_vivos_invocados(ataque_actual)
	var lista: Array[Enemigo] = _invocados.get(ataque_actual, [] as Array[Enemigo])
	for k: int in range(int(a["cantidad"])):
		if lista.size() >= int(a["maximo"]):
			break
		var punto: Vector3 = global_position + global_basis * Vector3((float(k) - 0.5) * 30.0, 16.0, 14.0)
		lista.append(mision.crear_enemigo(StringName(a["enemigo"]), Transform3D(global_basis, punto), tramo_indice))
	_invocados[ataque_actual] = lista
	Sonido.efecto(&"misil_enemigo", global_position)


## Rayos con línea guía: uno por emisor siguiendo al jugador ("seguir"), N haces giratorios desde el cuerpo
## ("girar") o un barrido horizontal en arco ("barrer").
func _crear_rayos(a: Dictionary, nave: Nave) -> void:
	var def: Dictionary = {"guia": float(a["aviso"]), "duracion": float(a["duracion"]), "dps": float(a["dps"]),
		"alcance": float(a.get("alcance", 500.0)), "ancho": float(a.get("ancho", 2.5)), "giro": float(a.get("giro", 0.4))}
	var modo: StringName = StringName(a.get("modo", Rayo.SEGUIR))
	var emisores: Array[Node3D] = _emisores(a)
	var hacia: Vector3 = (nave.global_position - global_position).normalized() if nave != null else -global_basis.z
	match modo:
		&"girar":
			var eje: Vector3 = Vector3.UP if StringName(a.get("plano", &"horizontal")) == &"horizontal" else global_basis.z
			var plano: Vector3 = (hacia - eje * hacia.dot(eje)).normalized()
			if plano.length_squared() < 0.01:
				plano = eje.cross(Vector3.RIGHT).normalized()
			var cantidad: int = int(a.get("cantidad", 3))
			def["modo"] = Rayo.GIRAR
			for i: int in range(cantidad):
				# El primer haz empieza apartado del jugador: hay tiempo de verlo venir.
				var dir: Vector3 = plano.rotated(eje, PI / float(cantidad) + TAU * float(i) / float(cantidad))
				_agregar_rayo(emisores[0], def, dir, eje)
		&"barrer":
			var arco: float = float(a.get("arco", 1.6))
			def["modo"] = Rayo.GIRAR
			def["giro"] = arco / maxf(float(a["duracion"]), 0.1)
			for emisor: Node3D in emisores:
				var plano_barrido: Vector3 = (nave.global_position - emisor.global_position) if nave != null else hacia
				plano_barrido.y = 0.0
				var inicio: Vector3 = plano_barrido.normalized().rotated(Vector3.UP, -arco * 0.5)
				_agregar_rayo(emisor, def, inicio, Vector3.UP)
		_:
			def["modo"] = Rayo.SEGUIR
			for emisor: Node3D in emisores.slice(0, int(a.get("cantidad", emisores.size()))):
				var dir_emisor: Vector3 = (nave.global_position - emisor.global_position) if nave != null else hacia
				_agregar_rayo(emisor, def, dir_emisor, Vector3.UP)


func _agregar_rayo(emisor: Node3D, def: Dictionary, dir: Vector3, eje: Vector3) -> void:
	var rayo: Rayo = Rayo.new()
	rayo.name = "Rayo"
	rayo.configurar(mision, def, dir, Vector3.ZERO, eje)
	emisor.add_child(rayo)
	_efectos.append(rayo)


func _onda(a: Dictionary) -> void:
	var eje: Vector3 = Vector3.UP if StringName(a.get("plano", &"horizontal")) == &"horizontal" else global_basis.z
	for emisor: Node3D in _emisores(a):
		var onda: Onda = Onda.new()
		onda.name = "Onda"
		onda.configurar(mision, a, eje)
		add_child(onda)
		onda.global_position = emisor.global_position
		_efectos.append(onda)
	var vivos: Array[Node] = []
	for efecto: Node in _efectos:
		if is_instance_valid(efecto):
			vivos.append(efecto)
	_efectos = vivos


func _embestir(delta: float, nave: Nave) -> void:
	var a: Dictionary = _ataque(ataque_actual)
	global_position += _carga_dir * float(a["velocidad"]) * delta
	global_basis = Util3D.mirando(_carga_dir)
	if nave != null and not _choco and nave.global_position.distance_to(global_position) < float(a["radio"]):
		_choco = true
		var golpe: Golpe = Golpe.new(float(a["dano"]) * Juego.factor(&"dano"), Golpe.CHOQUE, self, global_position)
		golpe.bando = Capas.BANDO_ENEMIGO
		nave.salud.recibir(golpe)
	var fuera: bool = global_position.distance_to(centro) > float(datos.get("limite_embestida", 380.0))
	if cerebro.cumplido(float(a["duracion"])) or fuera:
		if float(a.get("sobrecalentado", 0.0)) > 0.0:
			# Sobrecalentado: quieto y con el núcleo expuesto.
			cerebro.cambiar(&"sobrecalentado")
			_actualizar_proteccion()
			Eventos.jefe_ataque.emit(&"nucleo", float(a["sobrecalentado"]))
			Sonido.efecto(&"sobrecalentado", global_position)
		else:
			_fin_ataque()


## Elige un punto de salto distinto del actual y lo marca (relámpago / sombra) durante el aviso.
func _preparar_salto() -> void:
	var puntos: Array = datos["puntos"]
	var anterior: int = _punto_salto
	_punto_salto = Juego.rng.randi_range(0, puntos.size() - 1)
	if _punto_salto == anterior:
		_punto_salto = (_punto_salto + 1) % puntos.size()
	_destino = centro + base * (puntos[_punto_salto] as Vector3)
	if _marcador == null:
		_marcador = MeshInstance3D.new()
		_marcador.name = "MarcaSalto"
		_marcador.mesh = Mallas.obtener(&"explosion")
		_marcador.material_override = Materiales.obtener(&"aviso")
		_marcador.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_marcador.top_level = true
		add_child(_marcador)
	_marcador.global_position = _destino
	_marcador.scale = Vector3.ONE * 9.0
	_marcador.visible = true
	Sonido.efecto(&"relampago", _destino)
