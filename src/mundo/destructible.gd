class_name Destructible
extends StaticBody3D
## v1.2 · Obstáculo destructible (roca flotante, asteroide chico, resto o estructura débil, o tapón agrietado de un pasaje).
## Es un cuerpo estático de la capa MUNDO con `salud`: los disparos del jugador lo encuentran con el mismo rayo que a una roca
## (PoolProyectiles / Misil) y, como `Capas.salud_de()` lo reconoce, le hacen daño por `Salud.recibir` sin tocar al pool. Los
## disparos enemigos no le hacen nada (`ignora_bando`). Al agrietarse suelta esquirlas y brilla más; al romperse (vida 0) se
## apaga SIN liberar el nodo (cero queue_free en combate): fragmentos con física propia (Fragmentos), polvo, chispas, luz y
## sonido, escombros que dañan a lo que tenga cerca (Fragmentos.escombros) y un puntaje pequeño si lo rompió el jugador.
## CampoAsteroides los crea, los reparte por celdas y activa su colisión solo cerca de la nave.

signal roto(destructible: Destructible, golpe: Golpe)

## Los que siguen intactos y en escena (las explosiones y misiles los buscan aquí; son pocos: DatosDestructibles.MAX_POR_MISION).
static var vivos: Array[Destructible] = []

var salud: Salud = null
var campo: CampoAsteroides = null
var mision: Mision = null
## &"roca" (roca que ya había y ahora se rompe), &"extra" (suelto en espacio libre) o &"tapon" (cierra una boca de pasaje).
var tipo: StringName = &"roca"
var grupo: StringName = &""
var id_mundo: StringName = &""
## Radio de la esfera que lo envuelve (m) y medidas de su colisión (esfera: diámetro en x; caja: tamaño total).
var radio: float = 5.0
var medidas: Vector3 = Vector3.ONE * 10.0
var forma_colision: int = Piezas.ESFERA
var color_roca: Color = Color(0.4, 0.4, 0.42)
var color_grieta: Color = Color(0.45, 0.9, 1.0)
var puntos: int = DatosDestructibles.PUNTOS
var esta_roto: bool = false
var rotura_por_jugador: bool = false

var _visual: MeshInstance3D = null
var _forma: CollisionShape3D = null
var _tramos_dano: int = 0


## `def`: {"t": Transform3D, "medidas": Vector3, "escala": Vector3 (de la malla), "malla", "material", "colision", "tipo", "grupo"}.
func construir(def: Dictionary, mundo: StringName) -> void:
	id_mundo = mundo
	tipo = StringName(def.get("tipo", &"roca"))
	grupo = StringName(def.get("grupo", &""))
	medidas = def["medidas"]
	forma_colision = int(def.get("colision", Piezas.ESFERA))
	radio = medidas.x * 0.5 if forma_colision == Piezas.ESFERA else medidas.length() * 0.5
	var tamano: float = radio if tipo != &"tapon" else maxf(medidas.x, medidas.y) * 0.5
	puntos = DatosDestructibles.PUNTOS_TAPON if tipo == &"tapon" else DatosDestructibles.PUNTOS
	name = "Destructible"
	collision_layer = Capas.MUNDO
	collision_mask = 0
	transform = def["t"]
	_forma = CollisionShape3D.new()
	var malla_id: StringName = StringName(def["malla"])
	var escala_visual: Vector3 = def["escala"]
	if forma_colision == Piezas.ESFERA and CampoAsteroides.malla_fiel(malla_id):
		# v1.3 M: se choca con lo que se ve (envolvente convexa) y lo que se ve no sobresale de más.
		escala_visual = CampoAsteroides.escala_tope(malla_id, escala_visual, radio)
		_forma.shape = CampoAsteroides.forma_visual(malla_id, Basis.from_scale(escala_visual), radio)
	elif forma_colision == Piezas.ESFERA:
		var esfera: SphereShape3D = SphereShape3D.new()
		esfera.radius = radio
		_forma.shape = esfera
	else:
		var caja: BoxShape3D = BoxShape3D.new()
		caja.size = medidas
		_forma.shape = caja
	add_child(_forma)
	var material_id: StringName = StringName(def["material"])
	color_grieta = DatosDestructibles.color_grieta(mundo)
	color_roca = _color_de(material_id)
	_visual = MeshInstance3D.new()
	_visual.mesh = Mallas.obtener(malla_id)
	_visual.material_override = Materiales.destructible(material_id, color_grieta)
	_visual.transform = Transform3D(Basis.from_scale(escala_visual), Vector3.ZERO)
	_visual.visibility_range_end = float(CampoAsteroides.DIBUJO.get(Ajustes.preset(), 1600.0))
	add_child(_visual)
	salud = Salud.new()
	salud.name = "Salud"
	add_child(salud)
	var vida: float = DatosDestructibles.VIDA_TAPON if tipo == &"tapon" else DatosDestructibles.vida_de(tamano)
	salud.configurar(vida)
	# Sin recarga de escudo ni nada que avanzar cada tick; los disparos enemigos no le hacen nada.
	salud.set_physics_process(false)
	salud.ignora_bando = Capas.BANDO_ENEMIGO
	salud.golpeado.connect(_al_golpe)
	salud.muerte.connect(_al_morir)


static func _color_de(material_id: StringName) -> Color:
	if Materiales.SUPERFICIES.has(material_id):
		return (Materiales.SUPERFICIES[material_id] as Array)[1]
	return Materiales.obtener(material_id).albedo_color


func _enter_tree() -> void:
	if not esta_roto and not self in vivos:
		vivos.append(self)


func _exit_tree() -> void:
	vivos.erase(self)


func fraccion_dano() -> float:
	return 1.0 - salud.vida / maxf(salud.vida_max, 0.001) if salud != null else 0.0


## ¿Sigue entero? (un destructible roto ya no estorba ni cuenta para nada).
func entero() -> bool:
	return not esta_roto


## Activa/desactiva su colisión (CampoAsteroides lo hace según la distancia a la nave).
func activar_colision(activa: bool) -> void:
	if esta_roto:
		return
	var capa: int = Capas.MUNDO if activa else 0
	if collision_layer != capa:
		collision_layer = capa


func _al_golpe(golpe: Golpe, _dano: float) -> void:
	if esta_roto:
		return
	var fraccion: float = fraccion_dano()
	if _visual != null:
		_visual.set_instance_shader_parameter(&"dano", clampf(fraccion, 0.0, 1.0))
	# Cada cuarto de vida perdido se desprenden esquirlas (se va agrietando de verdad).
	var tramo: int = int(fraccion * 4.0)
	if tramo > _tramos_dano and salud.vida > 0.0:
		_tramos_dano = tramo
		_agrietar(golpe)


func _agrietar(golpe: Golpe) -> void:
	var donde: Vector3 = golpe.posicion if golpe != null and golpe.posicion != Vector3.ZERO else global_position
	var impulso: Vector3 = (donde - global_position).normalized() * 6.0
	if campo != null and campo.fragmentos != null:
		campo.fragmentos.lanzar(donde, DatosDestructibles.FRAGMENTOS_GRIETA, radio * DatosDestructibles.FRAGMENTO_TAMANO.x, color_roca,
			DatosDestructibles.FRAGMENTOS_RAPIDEZ * 0.5, impulso)
	var efectos: EfectosMundo = Efectos.mundo
	if efectos != null and is_instance_valid(efectos):
		efectos.chispas(donde, 8, color_grieta, 20.0, 0.3, 0.8)
		efectos.emitir_humo(donde, impulso, clampf(radio * 0.25, 1.0, 3.0), 0.8, Color(color_roca.r, color_roca.g, color_roca.b, 0.5))
	Sonido.efecto(&"roca_agrieta", donde)


func _al_morir(golpe: Golpe) -> void:
	romper(golpe)


## Lo rompe (también se llama directo desde las pruebas). Idempotente.
func romper(golpe: Golpe = null) -> void:
	if esta_roto:
		return
	esta_roto = true
	vivos.erase(self)
	collision_layer = 0
	if _visual != null:
		_visual.visible = false
	var posicion: Vector3 = global_position
	rotura_por_jugador = golpe == null or golpe.bando == Capas.BANDO_JUGADOR
	var impulso: Vector3 = Vector3.ZERO
	if golpe != null and golpe.posicion != Vector3.ZERO and golpe.posicion.distance_to(posicion) > 0.1:
		impulso = (posicion - golpe.posicion).normalized() * DatosDestructibles.FRAGMENTOS_RAPIDEZ * 0.3
	if campo != null:
		campo.rotos += 1
		if rotura_por_jugador:
			campo.rotos_por_jugador += 1
		if campo.fragmentos != null:
			var cantidad: int = clampi(roundi(radio * DatosDestructibles.FRAGMENTOS_POR_METRO), DatosDestructibles.FRAGMENTOS_MIN,
				DatosDestructibles.FRAGMENTOS_MAX_POR_ROCA)
			campo.fragmentos.lanzar(posicion, cantidad, radio * lerpf(DatosDestructibles.FRAGMENTO_TAMANO.x, DatosDestructibles.FRAGMENTO_TAMANO.y, 0.5),
				color_roca.darkened(DatosDestructibles.FRAGMENTO_OSCURECER), DatosDestructibles.FRAGMENTOS_RAPIDEZ, impulso)
			campo.fragmentos.escombros(posicion, radio, rotura_por_jugador)
			_cadena_de_escombros(posicion)
	var efectos: EfectosMundo = Efectos.mundo
	if efectos != null and is_instance_valid(efectos):
		efectos.rotura_destructible(posicion, radio, color_roca, color_grieta)
	Sonido.efecto(&"roca_rompe", posicion, clampf(1.5 - radio * 0.05, 0.7, 1.4))
	if mision != null and is_instance_valid(mision):
		if is_instance_valid(mision.nave):
			var lejos: float = mision.nave.global_position.distance_to(posicion)
			Efectos.agregar_trauma(clampf(radio * 3.0 / maxf(lejos, 1.0), 0.0, 0.3))
		if rotura_por_jugador and mision.marcador != null:
			mision.marcador.bono(puntos)
			Efectos.numero_puntaje(posicion + Vector3.UP * radio, puntos)
	if mision != null and is_instance_valid(mision) and mision.control is ControlBot:
		# Constancia en el informe del bot de QA: qué rompió y cuándo.
		print("  destructible roto t=%d %s r=%.0f (%s)" % [roundi(mision.tiempo), tipo, radio, "bot" if rotura_por_jugador else "otro"])
	roto.emit(self, golpe)


## Reacción en cadena corta: los destructibles vecinos reciben parte del golpe cuando les llegan los escombros.
func _cadena_de_escombros(posicion: Vector3) -> void:
	var fragmentos: Fragmentos = campo.fragmentos
	var alcance: float = DatosDestructibles.ESCOMBROS_ALCANCE_BASE + radio * DatosDestructibles.ESCOMBROS_ALCANCE_RADIO
	for otro: Destructible in vivos:
		if fragmentos.cantidad_pendientes() >= DatosDestructibles.ESCOMBROS_MAX_PENDIENTES:
			break
		if otro == self or otro.esta_roto:
			continue
		var d: float = maxf(0.0, otro.global_position.distance_to(posicion) - otro.radio)
		if d > alcance:
			continue
		fragmentos.encolar(otro, d / DatosDestructibles.ESCOMBROS_VELOCIDAD,
			DatosDestructibles.ESCOMBROS_DANO * DatosDestructibles.ESCOMBROS_CADENA * lerpf(1.0, DatosDestructibles.ESCOMBROS_DANO_MIN, d / alcance), posicion)


## Daño de área (misil o explosión) a los destructibles intactos del alcance: baja a la mitad en el borde del radio.
## Devuelve cuántos recibieron daño. O(destructibles) por explosión, no por fotograma.
static func explosion_en(centro: Vector3, radio_area: float, dano: float, origen: Node = null, excluir: Object = null) -> int:
	var tocados: int = 0
	for destructible: Destructible in vivos.duplicate():
		if destructible.esta_roto or destructible == excluir:
			continue
		var d: float = maxf(0.0, destructible.global_position.distance_to(centro) - destructible.radio)
		if d > radio_area:
			continue
		var golpe: Golpe = Golpe.new(dano * lerpf(1.0, 0.5, d / maxf(radio_area, 0.001)), Golpe.EXPLOSION, origen, centro)
		golpe.bando = Capas.BANDO_JUGADOR
		if destructible.salud.recibir(golpe) > 0.0:
			tocados += 1
	return tocados
