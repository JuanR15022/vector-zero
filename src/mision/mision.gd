class_name Mision
extends Node3D
## Misión dirigida por datos (ARQUITECTURA §6): lee datos/misiones/<id>.gd (vía DatosCampana.definicion) y encadena sus
## TRAMOS (tramo_rail.gd / tramo_arena.gd). Cada tramo empieza donde terminó el anterior (transición continua, GDD §14.1).
## Checkpoint = inicio del tramo. v1.4 (campaña): naves contadas y puntos de control solo en momentos clave (DatosVidas). Cura el casco al empezar
## cada tramo según la dificultad. Vuelo libre: solo la zona abierta, sin jefe ni oleadas (patrullas opcionales).
## Al terminar calcula el puntaje final y la medalla (Medallas) y emite `terminada(resultado)`.

signal terminada(resultado: Dictionary)
## Tienda del comerciante (fase 9C): la abre quien escuche (Flujo con la interfaz que pausa; DirectorBot con el bot) y
## la cierra con `cerrar_tienda()`. Sin oyentes no se abre.
signal tienda_abierta(comerciante: Comerciante)
signal tienda_cerrada(comerciante: Comerciante)
## v1.4 · Sin naves en campaña (DatosVidas): la misión queda en suspenso hasta que alguien decide (Flujo con la pantalla
## de derrota; DirectorBot con el bot): `continuar_tras_derrota()`, reiniciar la misión o `abandonar()`. Sin oyentes se
## sigue sola desde el punto de control. `info` = info_derrota().
signal derrota(info: Dictionary)
## v1.5: la misión terminó de construirse (ver carga_gradual).
signal construida

## Modo de vuelo de un tramo (Tramo.modo()).
const RAIL: int = 0
const ARENA: int = 1
const ESPERA_REVIVIR: float = 1.5
## v1.5 · Carga por etapas: ms de trabajo por frame de los pasos troceables (la pantalla de carga sigue a ~60 fps).
const PRESUPUESTO_PASO_MS: float = 13.0

## Lo pone quien crea la misión antes de añadirla al árbol.
var control: ControlFuente = null
var id_mision: StringName = &"prueba"
## campana | arcade | vuelo_libre
var modo_juego: StringName = &"campana"
var semilla: int = 1
var inmortal: bool = false
var con_hud: bool = true
var tiempo_max: float = 0.0
## Naves que quedan. Arcade y modos extra: las suyas. Campaña (v1.4): las de DatosVidas según la dificultad (se ponen
## solas en _ready si llega -1). -1 = reintentos ilimitados (vuelo libre, escena de prueba, arenas de jefe).
var vidas: int = -1
## v1.4 · Morir pesa (DatosVidas; solo campaña): naves con las que empezó la misión (0 = sin límite ni derrota), tramo del
## último punto de control alcanzado, naves perdidas (derribos + vueltas voluntarias al punto de control), derrotas
## (quedarse sin naves) y veces que se siguió desde el punto de control tras una derrota.
var vidas_max: int = 0
var tramo_control: int = 0
var naves_perdidas: int = 0
var derrotas: int = 0
var continuaciones: int = 0
## En suspenso tras quedarse sin naves, esperando la decisión (pantalla de derrota).
var derrotada: bool = false
var _derrota_t: float = 0.0
var _camara_derrota: Transform3D = Transform3D.IDENTITY
## Registra cada Núcleo en el progreso en cuanto se recoge (vuelo libre; GDD §10.2). Lo activa el flujo de juego.
var progreso_en_vivo: bool = false
## Créditos ya cobrados en vivo (Núcleos en vuelo libre): los resultados los suman a lo que da Progreso.registrar.
var creditos_en_vivo: int = 0

var definicion: Dictionary = {}
var nave: Nave
var camara: CamaraPersecucion
var hud: Hud = null
var pool_jugador: PoolProyectiles
var pool_enemigos: PoolProyectiles
var misiles_jugador: PoolMisiles
var misiles_enemigos: PoolMisiles
var bengalas: GestorBengalas = null
var explosiones: Explosiones
var campo: CampoAsteroides
var marcador: Marcador = Marcador.new()
var enemigos: Array[Enemigo] = []
## Rayos y ondas de energía enemigos vivos (se registran solos; el bot los esquiva).
var rayos: Array[Rayo] = []
var ondas: Array[Onda] = []
## Límites de la zona libre actual (null en raíl).
var limites: Limites = null
var centro_arena: Vector3 = Vector3.ZERO
var carril: Node3D

var tramos: Array[Tramo] = []
## Índice del tramo actual (lo usan los enemigos para saber de dónde salieron).
var tramo: int = 0
var tramo_actual: Tramo = null
var jefe: Jefe = null
var puntaje_jefe: int = 0
var coleccionables: Array[Coleccionable] = []
## Cápsulas de recogibles en el mundo (las sueltan secretos y contenedores) y ids ya recogidos en esta partida.
var recogibles: Array[Recogible] = []
var recogidos: Array[String] = []
var nucleos: Array[int] = []
var secretos: Array[StringName] = []
var opcionales: Array[StringName] = []
var rescates: Array[StringName] = []
## Desafíos de vuelo libre superados en esta partida (anillos, balizas).
var desafios: Array[StringName] = []
## Tipos de enemigo e ids de jefe derrotados por el jugador en esta partida (galería, GDD §10.3).
var derrotados: Array[String] = []
var ramas: Array[StringName] = []
## Créditos que da cada secreto encontrado (id -> créditos); se pagan la primera vez (Progreso.registrar).
var creditos_secretos: Dictionary = {}
var reinicios: int = 0
var dano_casco: float = 0.0

var tiempo: float = 0.0
var muertes: int = 0
var causas_muerte: Array[String] = []
var detalle_muertes: Array[Dictionary] = []
## Segundo en que empezó cada tramo por primera vez (balance: cuánto dura cada parte).
var inicio_tramos: Array[float] = []
## Daño recibido por fuente ("tipo/enemigo" -> puntos de escudo + casco), para el balance.
var dano_fuentes: Dictionary = {}
var eventos: Dictionary = {&"fuera_volumen": 0, &"dentro_geometria": 0}
var finalizada: bool = false
var completada: bool = false
var resultado: Dictionary = {}

## Fase 9C: director del modo extra (infinito | asalto; null en los demás), comerciantes en el mundo, tienda abierta,
## cartera con la que se compra (progreso del guardado en campaña; la de la partida en el modo extra; una de prueba con
## el bot) y armas encontradas en la partida (secretos, jefes).
var modo_extra: ModoExtra = null
var modo_relevo: ModoRelevo = null
var relevo_info: Dictionary = {}
var comerciantes: Array[Comerciante] = []
var tienda_actual: Comerciante = null
var cartera: Dictionary = {}
var armas_halladas: Array[String] = []

## v1.1 · Perseguidores contra el terreno: sitio estrecho + estela del jugador, derribos por maniobra y registro por
## nivel de pilotaje ({nivel: {persecuciones, estrechos, dudas, rodeos, seguidos, choques, roces}}; lo lee el bot de QA).
var estrechez: Estrechez = Estrechez.new()
var maniobras: int = 0
var pilotaje: Dictionary = {}
## v1.2 · OVERSHOOT: detector de "frenar para que te pasen" (src/mision/overshoot.gd) y bonos dados en la partida.
var overshoot: Overshoot = Overshoot.new(self)
var _revivir: float = -1.0
var _numero_enemigo: int = 0
## v1.5 · Carga por etapas: lo pide quien monta la misión con ventana (Flujo). `construccion_lista` y `construida` avisan del
## final (con la construcción de golpe, `construccion_lista` ya es cierto al volver de add_child).
var carga_gradual: bool = false
var construccion_lista: bool = false
var _cola_pasos: Array[Callable] = []
var _rocas_pendientes: Array[Vector4] = []


func _ready() -> void:
	Traza.paso_inicio()
	_cola_pasos = [_paso_base, _paso_tramos, _paso_campo, _paso_combate, _paso_nave, _paso_camara_hud, _paso_poblar,
		_paso_inicio]
	if carga_gradual:
		_construir_gradual()
		return
	while not _cola_pasos.is_empty():
		var paso: Callable = _cola_pasos.pop_front()
		# Un paso troceable devuelve cierto mientras le falte trabajo (aquí, de golpe, nunca: no hay presupuesto).
		while paso.call() == true:
			pass
	_fin_construccion()


## v1.5 · Carga por etapas (Flujo, con ventana): un paso por frame, con la pantalla de carga animándose. Mismo orden
## y mismo azar que la construcción de golpe (bot, pruebas, perf). Si la misión sale del árbol a media carga, se deja.
func _construir_gradual() -> void:
	# A medio montar no corre nada del subárbol (ni _physics_process de la misión sin nave, ni tramos, ni campo).
	var modo_previo: Node.ProcessMode = process_mode
	process_mode = Node.PROCESS_MODE_DISABLED
	while not _cola_pasos.is_empty():
		var paso: Callable = _cola_pasos.pop_front()
		# Un paso troceable (rocas y piezas del campo) devuelve cierto si agotó su presupuesto: sigue en el frame siguiente.
		if paso.call() == true:
			_cola_pasos.push_front(paso)
		await get_tree().process_frame
		if not is_inside_tree():
			return
		Traza.paso_inicio()
	process_mode = modo_previo
	_fin_construccion()


## El control lo trae quien crea la misión y no entra al árbol hasta el paso de la nave: si la misión se libera antes
## (carga por etapas cancelada), se libera aquí para que no quede huérfano.
func _notification(que: int) -> void:
	if que == NOTIFICATION_PREDELETE and control != null and is_instance_valid(control) and control.get_parent() == null:
		control.free()


func _fin_construccion() -> void:
	construccion_lista = true
	construida.emit()


func _paso_base() -> void:
	Juego.sembrar(semilla)
	Juego.mision_actual = id_mision
	if id_mision in DatosModoExtra.MODOS:
		modo_juego = id_mision
		Juego.modo = id_mision
		if vidas < 0:
			vidas = int(DatosModoExtra.datos(id_mision)["vidas"])
	elif id_mision == DatosRelevo.MODO or modo_juego == DatosRelevo.MODO:
		modo_juego = DatosRelevo.MODO
		Juego.modo = DatosRelevo.MODO
		vidas = 1
		vidas_max = 0
	if vidas < 0 and DatosVidas.aplica(id_mision, modo_juego):
		vidas = DatosVidas.vidas(Juego.dificultad)
		vidas_max = vidas
	_preparar_cartera()
	definicion = DatosCampana.definicion(id_mision)
	Entorno.crear(self, definicion["entorno"])
	Traza.paso("mision.entorno")
	carril = Node3D.new()
	carril.name = "Carril"
	add_child(carril)


## Crea los tramos y deja en la cola, justo después, un paso de rocas por tramo (cada uno es un trozo del mundo).
func _paso_tramos() -> void:
	_construir_tramos()
	Traza.paso("mision.tramos")
	_rocas_pendientes = []
	for i: int in range(tramos.size() - 1, -1, -1):
		_cola_pasos.push_front(_paso_rocas.bind(tramos[i]))


func _paso_rocas(t: Tramo) -> void:
	t.generar_rocas(_rocas_pendientes, func(punto: Vector3, radio: float) -> bool: return _libre_de_otros(t, punto, radio))
	Traza.paso("mision.rocas_tramo_%d" % t.indice)


## Monta el campo de asteroides y deja en la cola sus pasos de construcción (rocas, piezas, destructibles, luces).
func _paso_campo() -> void:
	campo = CampoAsteroides.new()
	campo.name = "Asteroides"
	campo.presupuesto_ms = PRESUPUESTO_PASO_MS if carga_gradual else 0.0
	add_child(campo)
	var pasos_campo: Array[Callable] = campo.pasos_construir(_rocas_pendientes)
	for i: int in range(pasos_campo.size() - 1, -1, -1):
		_cola_pasos.push_front(pasos_campo[i])
	_rocas_pendientes = []


func _paso_combate() -> void:
	Traza.paso("mision.campo")
	_crear_combate()
	Traza.paso("mision.combate")
	Efectos.registrar_mision(self)
	Traza.paso("mision.efectos")


func _paso_nave() -> void:
	if control == null:
		control = ControlFuente.new()
	control.name = "Control"
	add_child(control)
	nave = Nave.new()
	nave.name = "Nave"
	nave.mision = self
	nave.control = control
	add_child(nave)
	nave.salud.inmortal = inmortal
	nave.salud.reparto.connect(func(_escudo: float, casco: float) -> void: dano_casco += casco)
	nave.salud.golpeado.connect(_anotar_dano)
	Traza.paso("mision.nave")
	campo.referencia = nave
	explosiones.referencia = nave


func _paso_camara_hud() -> void:
	camara = CamaraPersecucion.new()
	camara.name = "Camara"
	camara.nave = nave
	add_child(camara)
	if con_hud:
		hud = Hud.new()
		hud.mision = self
		add_child(hud)
	Traza.paso("mision.camara_hud")


func _paso_poblar() -> void:
	for t: Tramo in tramos:
		t.poblar()
	Traza.paso("mision.poblar")
	Caceria.preparar(self)


func _paso_inicio() -> void:
	_iniciar_tramo(0, true)
	Traza.paso("mision.iniciar_tramo")
	if modo_juego in DatosModoExtra.MODOS:
		modo_extra = ModoExtra.new()
		modo_extra.name = "ModoExtra"
		modo_extra.configurar(self, modo_juego)
		add_child(modo_extra)
	elif modo_juego == DatosRelevo.MODO:
		modo_relevo = ModoRelevo.new()
		modo_relevo.name = "ModoRelevo"
		modo_relevo.configurar(self, relevo_info)
		add_child(modo_relevo)


## Cartera de la tienda: el progreso guardado en campaña; en el modo extra, la de la partida (lo comprado no sale de ella);
## con el bot, una copia de prueba (el bot nunca toca el guardado). Arcade (nave base sin mejoras, GDD §10.1): una vacía,
## nunca la del guardado (B-033).
func _preparar_cartera() -> void:
	var guardado: Dictionary = Guardado.datos.get("progreso", {}) as Dictionary
	if modo_juego in DatosModoExtra.MODOS:
		cartera = ModoExtra.nueva_cartera(guardado)
	elif modo_juego == &"arcade" or modo_juego == DatosRelevo.MODO:
		cartera = Progreso.nuevo()
	elif control is ControlBot or guardado.is_empty():
		cartera = Progreso.nuevo()
		cartera["creditos"] = DatosTienda.CARTERA_BOT
	else:
		cartera = guardado


## Salir a mitad (pausa → hangar, reiniciar con R): la Radio no debe seguir con la cola, las líneas programadas ni las
## vistas de este intento (sonaban en el menú o al empezar la siguiente partida). Terminada, ya se limpió o sigue con
## sus líneas de cierre (B-009).
func _exit_tree() -> void:
	if not finalizada:
		Radio.reiniciar_mision()


func _construir_tramos() -> void:
	var defs: Array = definicion["tramos"]
	var solo_zona: bool = modo_juego == &"vuelo_libre" and _tiene_zona_abierta(defs)
	var entrada: Transform3D = Transform3D.IDENTITY
	for i: int in range(defs.size()):
		var def: Dictionary = defs[i]
		var t: Tramo = TramoRail.new() if StringName(def["tipo"]) == &"rail" else TramoArena.new()
		t.preparar(self, def, tramos.size(), entrada)
		entrada = t.salida()
		if solo_zona and not bool(def.get("zona_abierta", false)):
			t.free()
			continue
		tramos.append(t)
		add_child(t)
		t.completado.connect(_tramo_completado)


static func _tiene_zona_abierta(defs: Array) -> bool:
	for def: Dictionary in defs:
		if bool(def.get("zona_abierta", false)):
			return true
	return false


func _libre_de_otros(propio: Tramo, punto: Vector3, radio: float) -> bool:
	for t: Tramo in tramos:
		if t != propio and t.ocupa(punto, radio):
			return false
	return true


func _crear_combate() -> void:
	pool_jugador = PoolProyectiles.new()
	pool_jugador.name = "BalasJugador"
	add_child(pool_jugador)
	pool_jugador.configurar(int(DatosArmas.POOL["capacidad_jugador"]), Capas.BALAS_JUGADOR, Capas.BANDO_JUGADOR,
		&"laser_jugador", float(DatosArmas.LASER["alcance"]) / float(DatosArmas.LASER["velocidad"]))
	pool_jugador.impacto.connect(Efectos.impacto_proyectil)
	pool_jugador.impacto_especial.connect(_impacto_especial)
	pool_jugador.buscador_rebote = _blanco_rebote
	pool_enemigos = PoolProyectiles.new()
	pool_enemigos.name = "BalasEnemigas"
	add_child(pool_enemigos)
	pool_enemigos.configurar(int(DatosArmas.POOL["capacidad_enemigos"]), Capas.BALAS_ENEMIGAS, Capas.BANDO_ENEMIGO,
		&"laser_enemigo", float(DatosArmas.POOL["vida_enemiga"]))
	pool_enemigos.impacto.connect(Efectos.impacto_proyectil)
	# Desvío perfecto del barrel roll: las balas enemigas rebotan al pool del jugador y suman a la cadena.
	pool_enemigos.reflejo = pool_jugador
	pool_enemigos.esquivado.connect(func(p: Vector3) -> void: marcador.desvio(); Efectos.desvio_perfecto(p))
	var maximo: int = int(DatosArmas.MISIL["maximo_vivos"])
	bengalas = GestorBengalas.new()
	bengalas.name = "Bengalas"
	add_child(bengalas)
	# B-001: los misiles chocan con el mundo y con el bando contrario (no atraviesan a otros enemigos).
	misiles_jugador = PoolMisiles.new()
	misiles_jugador.name = "MisilesJugador"
	add_child(misiles_jugador)
	misiles_jugador.configurar(maximo, Capas.BANDO_JUGADOR, Capas.BALAS_JUGADOR, self)
	misiles_jugador.detonado.connect(_misil_jugador_detonado)
	misiles_jugador.fallado.connect(_misil_jugador_fallado)
	misiles_enemigos = PoolMisiles.new()
	misiles_enemigos.name = "MisilesEnemigos"
	add_child(misiles_enemigos)
	misiles_enemigos.configurar(maxi(1, maximo >> 1), Capas.BANDO_ENEMIGO, Capas.BALAS_ENEMIGAS, self)
	misiles_enemigos.detonado.connect(_misil_enemigo_detonado)
	misiles_enemigos.fallado.connect(_misil_enemigo_fallado)
	explosiones = Explosiones.new()
	explosiones.name = "Explosiones"
	add_child(explosiones)


static func segmento_distancia(punto: Vector3, a: Vector3, b: Vector3) -> float:
	var ab: Vector3 = b - a
	var t: float = clampf((punto - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return punto.distance_to(a + ab * t)


# --- Tramos ----------------------------------------------------------------------------------------------------

## ¿La nave vuela libre (arena / zona abierta / corredor de un tramo de raíl v1.4)?
func en_libre() -> bool:
	if tramo_actual == null:
		return false
	if tramo_actual.modo() == ARENA:
		return true
	var corredor: TramoRail = tramo_actual as TramoRail
	return corredor != null and corredor.es_corredor()


func _iniciar_tramo(indice: int, primero: bool) -> void:
	tramo = indice
	if inicio_tramos.size() == indice:
		inicio_tramos.append(snappedf(tiempo, 0.1))
	tramo_actual = tramos[indice]
	var extra: float = float(nave.datos.get("combo_extra", 0.0))
	marcador.ventana_base = (DatosPuntaje.VENTANA_ARENA if en_libre() else DatosPuntaje.VENTANA_RAIL) + extra
	if not en_libre():
		limites = null
	if primero:
		var arena: TramoArena = tramo_actual as TramoArena
		if arena != null:
			# Vuelo libre: se aparece en la entrada de la zona mirando a su centro.
			nave.global_transform = arena.ancla
			nave.entrar_libre(Util3D.mirando(arena.centro - arena.ancla.origin), arena.limites)
		tramo_actual.iniciar(true)
		nave.reset_physics_interpolation()
		camara.ajustar_a_nave()
	else:
		for enemigo: Enemigo in enemigos.duplicate():
			if enemigo.tramo != indice:
				enemigo.retirar()
		# Curación de casco entre tramos (GDD §9).
		nave.salud.curar(nave.salud.vida_max * float(DatosDificultad.nivel(Juego.dificultad)["curacion_tramo"]))
		tramo_actual.iniciar(false)
	campo.activar_cerca(nave.global_position)
	Eventos.tramo_iniciado.emit(indice)
	_alcanzar_control(indice)
	cartel(tramo_actual.nombre_hud())


# --- Puntos de control y derrota (v1.4, DatosVidas) --------------------------------------------------------------------

## ¿La misión declara sus puntos de control? (campaña con "puntos_control"). Si no, cada tramo lo es, como siempre
## (arcade, modos extra, vuelo libre, escena de prueba), y los raíles largos usan además sus "checkpoints" intermedios.
func control_declarado() -> bool:
	return modo_juego == &"campana" and definicion.has("puntos_control")


func es_punto_control(indice: int) -> bool:
	return indice <= 0 or not control_declarado() or indice in DatosVidas.puntos_control(definicion)


## Al entrar por primera vez a un tramo que es punto de control: queda como sitio de reaparición y devuelve una nave.
func _alcanzar_control(indice: int) -> void:
	if indice <= tramo_control or not es_punto_control(indice):
		return
	tramo_control = indice
	if not control_declarado():
		return
	if vidas_max > 0 and vidas < vidas_max:
		vidas = mini(vidas_max, vidas + int(DatosVidas.nivel(Juego.dificultad)["vida_por_control"]))
	cartel(tr("HUD_PUNTO_CONTROL"))
	Sonido.efecto(&"checkpoint", nave.global_position)


## Vuelve al inicio del tramo `destino` (un punto de control anterior al tramo actual). Lo ya destruido en las zonas
## abiertas sigue destruido (como en cualquier reintento); los raíles se vuelven a volar enteros.
func _volver_a_tramo(destino: int) -> void:
	for i: int in range(destino, tramo + 1):
		tramos[i].hecho = false
		tramos[i].activo = false
	tramo = destino
	tramo_actual = tramos[destino]
	var extra: float = float(nave.datos.get("combo_extra", 0.0))
	marcador.ventana_base = (DatosPuntaje.VENTANA_ARENA if en_libre() else DatosPuntaje.VENTANA_RAIL) + extra
	if not en_libre():
		limites = null
	if tramo_actual is TramoRail:
		(tramo_actual as TramoRail).punto_control = 0.0
	tramo_actual.revivir()
	Eventos.tramo_iniciado.emit(destino)
	cartel(tramo_actual.nombre_hud())


## Lo que la pantalla de derrota (o el bot) necesita saber: dónde se reaparece y qué cuesta seguir.
func info_derrota() -> Dictionary:
	var siguiente: int = continuaciones + 1
	return {
		"mision": String(id_mision),
		"dificultad": String(Juego.dificultad),
		"tramo_control": tramo_control,
		"nombre_control": tramos[tramo_control].nombre_hud() if tramo_control < tramos.size() else "",
		"tramo": tramo,
		"muertes": muertes,
		"naves_perdidas": naves_perdidas,
		"vidas_max": vidas_max,
		"derrotas": derrotas,
		"continuaciones": continuaciones,
		# Si se sigue desde el punto de control: paga que se habrá perdido en total y medalla máxima.
		"perdida_creditos": DatosVidas.penalizacion_creditos(Juego.dificultad, naves_perdidas, siguiente),
		"perdida_puntaje": DatosVidas.penalizacion_puntaje(Juego.dificultad, naves_perdidas),
		"medalla_tope": String(DatosVidas.medalla_tope(siguiente)),
		"radio": String(DatosVidas.RADIO.get(id_mision, "")),
	}


func _entrar_derrota() -> void:
	derrotada = true
	derrotas += 1
	_derrota_t = 0.0
	print("Derrota %d: sin naves en el tramo %d (punto de control: tramo %d) t=%.0f" % [derrotas, tramo + 1, tramo_control + 1, tiempo])
	if derrota.get_connections().is_empty():
		# Nadie decide (misión suelta en una prueba): se sigue desde el punto de control con su costo.
		continuar_tras_derrota()
		return
	var datos_d: Dictionary = DatosVidas.DERROTA
	if camara != null:
		_camara_derrota = camara.global_transform
		camara.set_process(false)
	if hud != null:
		hud.visible = false
	Sonido.efecto(&"explosion_grande", nave.global_position, float(datos_d["tono_explosion"]))
	Efectos.camara_lenta(float(datos_d["camara_lenta"]), float(datos_d["camara_lenta_duracion"]))
	derrota.emit(info_derrota())


## La cámara se aleja de los restos mientras se decide (los enemigos siguen ahí; el reloj de la misión no corre).
func _avanzar_derrota(delta: float) -> void:
	_derrota_t += delta
	if camara == null or camara.is_processing():
		return
	var datos_d: Dictionary = DatosVidas.DERROTA
	var f: float = smoothstep(0.0, 1.0, clampf(_derrota_t / float(datos_d["camara_duracion"]), 0.0, 1.0))
	var restos: Vector3 = nave.global_position
	var atras: Vector3 = _camara_derrota.origin - restos
	atras = atras.normalized() if atras.length_squared() > 0.01 else Vector3.BACK
	var destino: Vector3 = _camara_derrota.origin + atras * float(datos_d["alejar"]) * f + Vector3.UP * float(datos_d["subir"]) * f
	camara.global_position = destino
	if destino.distance_squared_to(restos) > 1.0 and absf((restos - destino).normalized().dot(Vector3.UP)) < 0.98:
		camara.look_at(restos, Vector3.UP)


func _salir_de_derrota() -> void:
	derrotada = false
	if camara != null:
		camara.set_process(true)
	if hud != null:
		hud.visible = true


## Tras una derrota: sigue desde el último punto de control con todas las naves (cuesta paga y limita la medalla).
func continuar_tras_derrota() -> void:
	if not derrotada or finalizada:
		return
	_salir_de_derrota()
	continuaciones += 1
	vidas = vidas_max
	_reaparecer()


## Tras una derrota: se deja la misión (fallida). Devuelve el resultado sin abrir la pantalla de resultados.
func abandonar() -> Dictionary:
	if finalizada:
		return resultado
	_salir_de_derrota()
	_terminar(false, false)
	return resultado


## "Reiniciar punto de control" de la pausa. Con naves contadas gasta una, igual que caer (si no, sería una reparación
## gratis); con la última, es una derrota.
func reiniciar_punto_control() -> void:
	if finalizada or derrotada:
		return
	if vidas_max > 0 and nave.activa:
		vidas = maxi(0, vidas - 1)
		naves_perdidas += 1
		marcador.romper_combo()
		nave.activa = false
		nave.visible = false
		nave.collision_layer = 0
	_revivir_nave()


func _tramo_completado(t: Tramo) -> void:
	if finalizada or t != tramo_actual:
		return
	if tramo + 1 >= tramos.size():
		_terminar(true)
		return
	_iniciar_tramo(tramo + 1, false)


func _limpiar_combate() -> void:
	# El jefe primero: así sus partes se retiran sin contar como destruidas.
	if jefe != null and is_instance_valid(jefe):
		jefe.retirar()
	jefe = null
	for enemigo: Enemigo in enemigos.duplicate():
		enemigo.retirar()
	enemigos.clear()
	pool_jugador.limpiar()
	pool_enemigos.limpiar()
	misiles_jugador.apagar_todos()
	misiles_enemigos.apagar_todos()
	if bengalas != null:
		bengalas.limpiar()


func _physics_process(delta: float) -> void:
	if finalizada:
		return
	if derrotada:
		_avanzar_derrota(delta)
		return
	tiempo += delta
	marcador.avanzar(delta)
	if _revivir >= 0.0:
		_revivir -= delta
		if _revivir < 0.0:
			_revivir_nave()
	if tramo_actual != null:
		tramo_actual.avanzar(delta)
	overshoot.avanzar(delta)
	if nave.activa and en_libre():
		estrechez.avanzar(delta, nave)
	elif estrechez.tiempo_fuera < INF or not estrechez.rastro.is_empty():
		estrechez.reiniciar()
	if nave.activa and not finalizada:
		var posicion: Vector3 = nave.global_position
		tramo_actual.vigilar(posicion)
		for coleccionable: Coleccionable in coleccionables:
			if coleccionable.intentar(posicion):
				_recoger(coleccionable)
		_avanzar_recogibles(delta, posicion)
		for comerciante: Comerciante in comerciantes:
			if tienda_actual == null and comerciante.vigilar(posicion, delta):
				abrir_tienda(comerciante)
	if tiempo_max > 0.0 and tiempo >= tiempo_max and not finalizada:
		_terminar(false)


# --- Enemigos --------------------------------------------------------------------------------------------------

func crear_enemigo(tipo: StringName, donde: Transform3D, de_tramo: int) -> Enemigo:
	var enemigo: Enemigo = nuevo_enemigo(tipo)
	enemigo.configurar(tipo, self, _numero_enemigo)
	_numero_enemigo += 1
	enemigo.tramo = de_tramo
	enemigo.transform = donde
	enemigo.name = "%s_%d" % [tipo, _numero_enemigo]
	add_child(enemigo)
	registrar_enemigo(enemigo, de_tramo)
	return enemigo


## Clase de cada tipo de enemigo (datos/enemigos.gd). Las oleadas, rescates, jefes y enemigos que sueltan otros
## (minas, orbes, misiles, torretas de fragata) pasan todos por aquí.
static func nuevo_enemigo(tipo: StringName) -> Enemigo:
	match tipo:
		&"caza":
			return EnemigoCaza.new()
		&"torreta", &"torreta_fragata":
			return EnemigoTorreta.new()
		&"kamikaze":
			return EnemigoKamikaze.new()
		&"enjambre":
			return EnemigoEnjambre.new()
		&"interceptor":
			return EnemigoInterceptor.new()
		&"minador":
			return EnemigoMinador.new()
		&"mina":
			return EnemigoMina.new()
		&"portador":
			return EnemigoPortador.new()
		&"canonera":
			return EnemigoCanonera.new()
		&"fragata":
			return EnemigoFragata.new()
		&"espectro":
			return EnemigoEspectro.new()
		# v1.2 · Enemigos nuevos (paquete P).
		&"ariete":
			return EnemigoAriete.new()
		&"divisor", &"divisor_cria":
			return EnemigoDivisor.new()
		&"bloqueador":
			return EnemigoBloqueador.new()
		&"francotirador":
			return EnemigoFrancotirador.new()
		&"vesper":
			return EnemigoVesper.new()
		&"orbe", &"misil_fragata", &"esfera", &"roca_jefe":
			return EnemigoOrbe.new()
	push_error("Tipo de enemigo desconocido: %s" % tipo)
	return EnemigoKamikaze.new()


## Da de alta un enemigo creado por otro (partes de jefe): cuenta para el combo, el HUD, la fijación y el bot.
func registrar_enemigo(enemigo: Enemigo, de_tramo: int) -> void:
	enemigo.tramo = de_tramo
	enemigo.destruido.connect(_enemigo_destruido)
	enemigos.append(enemigo)


func _enemigo_destruido(enemigo: Enemigo, por_jugador: bool) -> void:
	enemigos.erase(enemigo)
	if por_jugador:
		marcador.derribo(int(enemigo.datos["puntaje"]))
		Efectos.numero_puntaje(enemigo.global_position, roundi(float(enemigo.datos["puntaje"]) * marcador.multiplicador()), marcador.combo)
		registrar_derrotado(enemigo.tipo)


## v1.1: suma 1 al registro de pilotaje de ese nivel (persecuciones, estrechos, dudas, rodeos, seguidos, choques, roces).
func anotar_pilotaje(nivel: StringName, clave: StringName) -> void:
	if nivel == &"":
		return
	if not pilotaje.has(String(nivel)):
		pilotaje[String(nivel)] = {}
	var ficha: Dictionary = pilotaje[String(nivel)]
	ficha[String(clave)] = int(ficha.get(String(clave), 0)) + 1


## v1.1: un enemigo se estrelló contra el terreno persiguiendo al jugador. El derribo ya contó (puntaje y cadena); aquí
## va el bono MANIOBRA, su número flotante y el aviso animado del HUD.
func registrar_maniobra(enemigo: Enemigo) -> void:
	maniobras += 1
	if enemigo is EnemigoCaza:
		anotar_pilotaje(enemigo.nivel_pilotaje(), &"choques")
	else:
		anotar_pilotaje(StringName("otros"), &"choques")
	marcador.bono(DatosPuntaje.MANIOBRA)
	Efectos.numero_flotante(enemigo.global_position + Vector3(0.0, 6.0, 0.0), tr("HUD_MANIOBRA_FLOTANTE") % DatosPuntaje.MANIOBRA,
		Paleta.VERDE_VITAL, 1.3)
	if hud != null:
		hud.maniobra(DatosPuntaje.MANIOBRA)


## v1.2: un perseguidor se pasó por delante al frenar el jugador (OVERSHOOT). `con_bono`: primera vez de ese enemigo (bono,
## número flotante y aviso del HUD); `perfecto`: frenazo en la franja perfecta (bono extra y cámara lenta breve del FOCO,
## sin gastar su medidor).
func registrar_overshoot(enemigo: Enemigo, perfecto: bool, con_bono: bool) -> void:
	Sonido.efecto(&"sobrepaso", enemigo.global_position)
	if perfecto and nave != null and nave.foco != null:
		nave.foco.pulso(DatosOvershoot.LENTA_ESCALA, DatosOvershoot.LENTA_T)
	if not con_bono:
		return
	var puntos: int = DatosPuntaje.OVERSHOOT + (DatosPuntaje.OVERSHOOT_PERFECTO if perfecto else 0)
	marcador.bono(puntos)
	Efectos.numero_flotante(enemigo.global_position + Vector3(0.0, 5.0, 0.0), tr("HUD_OVERSHOOT_FLOTANTE") % puntos,
		Paleta.CIAN_PULSO, 1.3)
	if hud != null:
		hud.overshoot(puntos, perfecto)


func registrar_derrotado(id: StringName) -> void:
	if DatosGaleria.FICHAS.has(id) and not String(id) in derrotados:
		derrotados.append(String(id))
	# Jefe derrotado: suelta el arma que guarda (DatosRareza "desbloqueo": {"derrotado": jN}).
	if DatosJefes.tiene(id) and not DatosMisionArenaJefe.es_arena(id_mision) and id_mision != &"prueba":
		for arma_id: StringName in DatosRareza.ORDEN:
			if String(DatosRareza.desbloqueo(arma_id).get("derrotado", "")) == String(id):
				hallar_arma(arma_id, nave.global_position if nave != null else Vector3.ZERO)


# --- Misiles ---------------------------------------------------------------------------------------------------

func _misil_jugador_detonado(misil: Misil, posicion: Vector3) -> void:
	if misil.perdido:
		Efectos.misil_fallado(posicion)
		return
	explosiones.crear(posicion, 3.5)
	var antes: int = marcador.derribos
	# Impacto directo (55) a lo que tocó o al blanco si detonó a su lado; daño de área (25) al resto dentro del radio.
	var directo: Enemigo = null
	if misil.tocado is Enemigo:
		directo = misil.tocado as Enemigo
	elif misil.blanco_valido() and misil.objetivo is Enemigo:
		var objetivo: Enemigo = misil.objetivo
		if objetivo.global_position.distance_to(posicion) <= misil.proximidad + float(objetivo.datos["radio"]):
			directo = objetivo
	for enemigo: Enemigo in enemigos.duplicate():
		if not is_instance_valid(enemigo) or not enemigo.vivo():
			continue
		var dano: float = 0.0
		if enemigo == directo:
			dano = misil.dano
		elif enemigo.global_position.distance_to(posicion) <= misil.radio_explosion + float(enemigo.datos["radio"]):
			# El área escala como el impacto directo: mejora de misiles, dano_factor de la secundaria y núcleo de daño
			# temporal (lo calcula Nave._actualizar_datos_misil; antes el enjambre hacía área completa por micromisil).
			dano = misil.dano_area
		if dano <= 0.0:
			continue
		var golpe: Golpe = Golpe.new(dano, Golpe.MISIL if enemigo == directo else Golpe.EXPLOSION, nave, posicion)
		golpe.bando = Capas.BANDO_JUGADOR
		golpe.perforante = misil.perforante and enemigo == directo
		enemigo.salud.recibir(golpe)
	_secundaria_especial(misil, posicion)
	var multiples: int = marcador.derribos - antes
	if multiples >= 2:
		marcador.bono(DatosPuntaje.BONO_MISIL_MULTIPLE * multiples)


func _misil_enemigo_detonado(misil: Misil, posicion: Vector3) -> void:
	if misil.perdido:
		Efectos.misil_fallado(posicion)
		return
	explosiones.crear(posicion, 3.0)
	var alcance: float = misil.proximidad + float(nave.datos["radio_colision"])
	if nave.activa and nave.global_position.distance_to(posicion) <= alcance:
		var golpe: Golpe = Golpe.new(misil.dano, Golpe.MISIL, misil.origen if is_instance_valid(misil.origen) else null, posicion)
		golpe.bando = Capas.BANDO_ENEMIGO
		nave.salud.recibir(golpe)


func _misil_enemigo_fallado(misil: Misil, motivo: StringName, posicion: Vector3) -> void:
	if misil.objetivo == nave:
		Efectos.misil_esquivado(posicion, motivo)
		if hud != null:
			hud.mostrar_esquivado()


func _misil_jugador_fallado(_misil: Misil, _motivo: StringName, posicion: Vector3) -> void:
	Efectos.misil_fallado(posicion)


## Secundarias por rareza (fase 9C): el torpedo iónico borra las balas enemigas de su radio; la mina de gravedad
## arrastra a los enemigos ligeros cercanos hacia el centro y los aplasta (implosión).
func _secundaria_especial(misil: Misil, posicion: Vector3) -> void:
	var def: Dictionary = DatosRareza.arma(misil.tipo_secundaria)
	match StringName(def.get("mecanica", &"estandar")):
		&"ion":
			if bool(def.get("borra_balas", false)):
				limpiar_proyectiles_cercanos(posicion, float(def.get("radio_explosion", 16.0)) * float(def.get("borra_balas_factor", 1.0)))
			Efectos.detonacion_emp(posicion, float(def.get("radio_explosion", 16.0)))
		&"gravedad":
			var radio: float = float(def.get("radio_gravedad", 34.0))
			var arrastre: float = float(def.get("arrastre", 0.6))
			var radio_ligero: float = float(def.get("radio_ligero", 8.0))
			Efectos.pozo_gravedad(posicion, radio)
			for enemigo: Enemigo in enemigos.duplicate():
				if not is_instance_valid(enemigo) or not enemigo.vivo():
					continue
				var hacia: Vector3 = posicion - enemigo.global_position
				if hacia.length() > radio + float(enemigo.datos["radio"]):
					continue
				# Las partes de jefe y los enemigos grandes no se mueven; solo reciben el golpe.
				if not enemigo is ParteJefe and float(enemigo.datos["radio"]) <= radio_ligero:
					enemigo.global_position += hacia * arrastre
				var golpe: Golpe = Golpe.new(float(def.get("dano_implosion", 30.0)), Golpe.EXPLOSION, nave, posicion)
				golpe.bando = Capas.BANDO_JUGADOR
				enemigo.salud.recibir(golpe)


## Efectos de las primarias por rareza al tocar (fase 9C; lo emite el pool del jugador): cadena eléctrica, explosión de
## área y crítico que recarga escudo. El rebote lo resuelve el propio pool con `_blanco_rebote`.
func _impacto_especial(tipo: StringName, posicion: Vector3, golpe: Golpe, colisionador: Object) -> void:
	if nave == null or golpe == null:
		return
	var def: Dictionary = nave.armas.arma_datos
	match tipo:
		&"cadena":
			if colisionador == null:
				return
			var saltos: int = int(def.get("cadena_saltos", 2))
			var radio: float = float(def.get("cadena_radio", 55.0))
			var dano: float = golpe.dano * float(def.get("cadena_factor", 0.55))
			var tocados: Array[Object] = [colisionador]
			var desde: Vector3 = posicion
			for _s: int in range(saltos):
				var siguiente: Enemigo = _enemigo_cercano(desde, radio, tocados)
				if siguiente == null:
					break
				tocados.append(siguiente)
				Efectos.cadena_electrica(desde, siguiente.global_position)
				var g: Golpe = Golpe.new(dano, Golpe.LASER, nave, siguiente.global_position)
				g.bando = Capas.BANDO_JUGADOR
				siguiente.salud.recibir(g)
				desde = siguiente.global_position
		&"explosivo":
			var radio_a: float = float(def.get("radio_area", 14.0))
			var dano_a: float = golpe.dano * float(def.get("dano_area_factor", 0.45))
			explosiones.crear(posicion, radio_a * 0.25)
			for enemigo: Enemigo in enemigos.duplicate():
				if not is_instance_valid(enemigo) or not enemigo.atacable() or enemigo == colisionador:
					continue
				if enemigo.global_position.distance_to(posicion) > radio_a + float(enemigo.datos["radio"]):
					continue
				var ga: Golpe = Golpe.new(dano_a, Golpe.EXPLOSION, nave, posicion)
				ga.bando = Capas.BANDO_JUGADOR
				enemigo.salud.recibir(ga)
		&"critico_combo":
			if colisionador != null and golpe.critico and nave.salud.viva():
				nave.salud.escudo = minf(nave.salud.escudo_max, nave.salud.escudo + float(def.get("escudo_por_critico", 2.5)))
				nave.salud.cambio.emit(nave.salud.vida, nave.salud.escudo)
				Efectos.numero_flotante(posicion, tr("HUD_CRITICO"), DatosRareza.color_rareza(&"legendaria"), 0.9)


## Siguiente blanco del pulso de rebote: el enemigo atacable más cercano (sin repetir el que tocó) en el radio del arma.
func _blanco_rebote(punto: Vector3, golpeado: Object) -> Vector3:
	var radio: float = float(nave.armas.arma_datos.get("radio_rebote", 110.0)) if nave != null else 110.0
	var siguiente: Enemigo = _enemigo_cercano(punto, radio, [golpeado])
	return siguiente.global_position if siguiente != null else Vector3.INF


func _enemigo_cercano(desde: Vector3, radio: float, excluir: Array[Object]) -> Enemigo:
	var mejor: Enemigo = null
	var mejor_d: float = radio
	for enemigo: Enemigo in enemigos:
		if not is_instance_valid(enemigo) or not enemigo.atacable() or enemigo in excluir:
			continue
		var d: float = enemigo.global_position.distance_to(desde)
		if d < mejor_d:
			mejor_d = d
			mejor = enemigo
	return mejor


## Apaga las balas enemigas a menos de `radio` m (habilidad de Valeria, torpedo iónico). Devuelve cuántas.
func limpiar_proyectiles_cercanos(centro: Vector3, radio: float) -> int:
	if pool_enemigos == null:
		return 0
	return pool_enemigos.limpiar_radio(centro, radio)


## Distancia del misil enemigo más cercano que persigue a la nave (INF si no hay).
func amenaza_misil() -> float:
	var minima: float = INF
	for misil: Misil in misiles_enemigos.misiles:
		if misil.activo and not misil.perdido and misil.objetivo == nave:
			minima = minf(minima, misil.global_position.distance_to(nave.global_position))
	return minima


func perseguidores_activos() -> int:
	var n: int = 0
	for enemigo: Enemigo in enemigos:
		if enemigo is EnemigoCaza and is_instance_valid(enemigo) and enemigo.vivo() and (enemigo as EnemigoCaza).persiguiendo():
			n += 1
	return n


func puede_lanzar_misil_enemigo() -> bool:
	if misiles_enemigos == null:
		return false
	var tope: int = int(DatosDificultad.nivel(Juego.dificultad).get("misiles_enemigos_max", 2))
	var activos_m: int = 0
	for misil: Misil in misiles_enemigos.misiles:
		if misil.activo and not misil.perdido:
			activos_m += 1
	return activos_m < tope


func estado_fijacion_enemiga() -> Dictionary:
	var mejor: float = 0.0
	var quien: Enemigo = null
	for enemigo: Enemigo in enemigos:
		if enemigo is EnemigoCaza and is_instance_valid(enemigo) and enemigo.vivo():
			var prog: float = (enemigo as EnemigoCaza).fijacion_progreso()
			if prog > mejor:
				mejor = prog
				quien = enemigo
	return {"activo": mejor > 0.0, "progreso": mejor, "enemigo": quien}


# --- Exploración (lo llaman los tramos) ---------------------------------------------------------------------

func agregar_coleccionable(indice: int, posicion: Vector3) -> void:
	var coleccionable: Coleccionable = Coleccionable.new()
	coleccionable.indice = indice
	coleccionable.name = "Nucleo_%d" % indice
	add_child(coleccionable)
	coleccionable.global_position = posicion
	coleccionables.append(coleccionable)


func coleccionable_pendiente(indice: int) -> Coleccionable:
	for coleccionable: Coleccionable in coleccionables:
		if coleccionable.indice == indice and not coleccionable.recogido:
			return coleccionable
	return null


func _recoger(coleccionable: Coleccionable) -> void:
	if coleccionable.indice in nucleos:
		return
	nucleos.append(coleccionable.indice)
	Eventos.coleccionable.emit(StringName("nucleo_%d" % coleccionable.indice))
	Efectos.recogida(coleccionable.global_position, Paleta.AMARILLO_BALIZA, true)
	cartel(tr("HUD_NUCLEO") % [nucleos.size(), DatosCampana.NUCLEOS_POR_MISION])
	if progreso_en_vivo:
		creditos_en_vivo += Progreso.cobrar_nucleo(Guardado.datos["progreso"], id_mision, coleccionable.indice)
		Guardado.guardar()


func secreto_encontrado(id: StringName, recompensa: Dictionary) -> void:
	if id in secretos:
		return
	secretos.append(id)
	if recompensa.has("creditos"):
		creditos_secretos[String(id)] = int(recompensa["creditos"])
	Eventos.secreto_encontrado.emit(id)
	cartel(tr("HUD_SECRETO"))
	if recompensa.has("recogible"):
		soltar_recogible(StringName(recompensa["recogible"]), recompensa.get("posicion", nave.global_position) as Vector3)
	# Fase 9C: el primer secreto de la partida guarda un arma (la de la misión o una al azar por rareza).
	if secretos.size() == 1 and modo_juego in [&"campana", &"vuelo_libre"]:
		var arma_id: StringName = DatosRareza.BOTIN_SECRETO.get(id_mision, &"") as StringName
		if arma_id == &"" or _arma_poseida(arma_id):
			arma_id = DatosRareza.elegir_por_rareza(Juego.rng, _armas_poseidas())
		hallar_arma(arma_id, recompensa.get("posicion", nave.global_position) as Vector3)


func _armas_poseidas() -> Array:
	var lista: Array = (cartera.get("armas", []) as Array).duplicate()
	lista.append_array(armas_halladas)
	return lista


func _arma_poseida(id: StringName) -> bool:
	return String(id) in _armas_poseidas()


## Arma encontrada en la partida (secreto, jefe): cartel con su rareza, destello del color y se guarda al cerrar la
## misión (Progreso.registrar con "armas_halladas"). Devuelve false si ya se tenía.
func hallar_arma(id: StringName, donde: Vector3) -> bool:
	# Arcade no guarda botín (Flujo no llama a Progreso.registrar): sin cartel de un arma que nunca llegaría (B-033).
	if modo_juego == &"arcade" or modo_juego == DatosRelevo.MODO or id == &"" or not DatosRareza.existe(id) or _arma_poseida(id):
		return false
	armas_halladas.append(String(id))
	var rareza_id: StringName = StringName(DatosRareza.arma(id).get("rareza", &"comun"))
	cartel(texto_arma_hallada(tr("HUD_ARMA_HALLADA"), tr(String(DatosRareza.arma(id)["nombre"])),
		tr(String(DatosRareza.rareza(rareza_id)["nombre"]))))
	Efectos.destello_rareza(donde, rareza_id)
	Sonido.efecto(&"contenedor_abre", donde)
	return true


## Cartel de arma encontrada. Si la plantilla no trae sus dos "%s" (traducción sin importar o sin la clave: tr()
## devuelve la clave), no se formatea con `%` (daba "String formatting error"): se añaden nombre y rareza al final.
static func texto_arma_hallada(plantilla: String, nombre: String, rareza: String) -> String:
	if plantilla.count("%s") == 2 and plantilla.count("%") == 2:
		return plantilla % [nombre, rareza]
	return "%s: %s (%s)" % [plantilla, nombre, rareza]


## Deja una cápsula de recogible (DatosRecogibles) en `posicion`; devuelve null si el tipo no existe.
func soltar_recogible(tipo: StringName, posicion: Vector3) -> Recogible:
	if not DatosRecogibles.existe(tipo):
		return null
	var capsula: Recogible = Recogible.new()
	capsula.tipo = tipo
	capsula.name = "Recogible_%s_%d" % [tipo, recogibles.size()]
	add_child(capsula)
	capsula.global_position = posicion
	recogibles.append(capsula)
	return capsula


func _avanzar_recogibles(delta: float, posicion: Vector3) -> void:
	for capsula: Recogible in recogibles.duplicate():
		if not capsula.avanzar(delta, posicion):
			_quitar_recogible(capsula)
		elif capsula.intentar(posicion):
			var efecto: Dictionary = nave.recoger(capsula.tipo)
			recogidos.append(String(capsula.tipo))
			cartel(DatosRecogibles.texto_cartel(capsula.tipo))
			if int(efecto["puntos"]) > 0:
				cartel(tr("HUD_REC_PUNTOS") % int(efecto["puntos"]))
			Sonido.efecto(&"recogible", capsula.global_position)
			Efectos.recogida(capsula.global_position, DatosRecogibles.tipo(capsula.tipo).get("color", Paleta.CIAN_PULSO) as Color, false)
			_quitar_recogible(capsula)


func _quitar_recogible(capsula: Recogible) -> void:
	recogibles.erase(capsula)
	if is_instance_valid(capsula):
		capsula.queue_free()


func desafio_completado(id: StringName) -> void:
	if id in desafios:
		return
	desafios.append(id)
	cartel(tr("HUD_DESAFIO_OK"))
	Sonido.efecto(&"rescate_ok", nave.global_position)
	if progreso_en_vivo:
		creditos_en_vivo += Progreso.cobrar_desafio(Guardado.datos["progreso"], id_mision, id)
		Guardado.guardar()


func objetivo_cumplido(id: StringName, opcional: bool) -> void:
	if opcional:
		if not id in opcionales:
			opcionales.append(id)
		cartel(tr("HUD_OPCIONAL"))
	else:
		cartel(tr("HUD_OBJETIVO"))


func rescate_completado(id: StringName) -> void:
	if id in rescates:
		return
	rescates.append(id)
	# Recompensa (GDD §7): recarga total de escudo (+ créditos al cerrar la misión).
	nave.salud.escudo = nave.salud.escudo_max
	Eventos.rescate.emit(id)
	cartel(tr("HUD_RESCATE"))


func rama_elegida(id: StringName, nombre: String) -> void:
	# Reintentar un tramo con bifurcación no repite la rama.
	if not id in ramas:
		ramas.append(id)
	cartel(nombre)


func cartel(texto: String) -> void:
	if hud != null and not texto.is_empty():
		hud.cartel(texto)


# --- Comerciante y tienda (fase 9C) ----------------------------------------------------------------------------

## Pone un comerciante en `donde` con ofertas sembradas por Juego.rng. `radio`: distancia a la que se abre la tienda.
func agregar_comerciante(donde: Vector3, radio: float, ronda: int = 1, con_pinturas: bool = true) -> Comerciante:
	var comerciante: Comerciante = Comerciante.new()
	comerciante.name = "Comerciante_%d" % comerciantes.size()
	comerciante.radio = radio
	comerciante.con_pinturas = con_pinturas
	comerciante.cartera = cartera
	comerciante.ronda_actual = ronda
	add_child(comerciante)
	comerciante.global_position = donde
	comerciantes.append(comerciante)
	cartel(tr("TIENDA_LLEGA"))
	return comerciante


func quitar_comerciante(comerciante: Comerciante) -> void:
	if comerciante == tienda_actual:
		tienda_actual = null
	comerciantes.erase(comerciante)
	if is_instance_valid(comerciante):
		comerciante.despedir()


func abrir_tienda(comerciante: Comerciante) -> bool:
	if tienda_actual != null or finalizada or not nave.activa:
		return false
	if tienda_abierta.get_connections().is_empty():
		comerciante.reiniciar_cooldown()
		return false
	tienda_actual = comerciante
	Sonido.efecto(&"ui_aceptar", comerciante.global_position)
	tienda_abierta.emit(comerciante)
	return true


## Compra la oferta `indice` de la tienda abierta con la cartera; equipa armas y aplica suministros a la nave.
## Devuelve {"ok": bool, "motivo": StringName}.
func comprar(indice: int) -> Dictionary:
	if tienda_actual == null or indice < 0 or indice >= tienda_actual.ofertas.size():
		return {"ok": false, "motivo": &"no_disponible"}
	var oferta: Dictionary = tienda_actual.ofertas[indice]
	var res: Dictionary = DatosTienda.comprar_oferta(cartera, oferta, nave)
	if bool(res["ok"]):
		Sonido.efecto(&"ui_comprar", nave.global_position)
		Efectos.destello_rareza(tienda_actual.global_position, StringName(oferta.get("rareza", &"comun")))
		if modo_extra != null:
			modo_extra.compras += 1
		elif is_same(cartera, Guardado.datos.get("progreso")):
			Guardado.guardar()
	else:
		Sonido.efecto(&"ui_error", nave.global_position)
	return res


func cerrar_tienda() -> void:
	if tienda_actual == null:
		return
	var comerciante: Comerciante = tienda_actual
	tienda_actual = null
	comerciante.reiniciar_cooldown()
	tienda_cerrada.emit(comerciante)


# --- Jugador ---------------------------------------------------------------------------------------------------

func jugador_derribado(golpe: Golpe) -> void:
	muertes += 1
	causas_muerte.append(String(golpe.tipo) if golpe != null else "desconocida")
	# Detalle para el balance (informe del bot): quién, en qué tramo y cuándo.
	var de: String = "?"
	if golpe != null and is_instance_valid(golpe.origen) and golpe.origen is Enemigo:
		de = String((golpe.origen as Enemigo).tipo)
	detalle_muertes.append({"tipo": String(golpe.tipo) if golpe != null else "desconocida", "de": de, "tramo": tramo,
		"t": snappedf(tiempo, 0.1)})
	marcador.romper_combo()
	if tramo_actual != null:
		tramo_actual.oleadas.marcar_superadas()
	explosiones.crear(nave.global_position, 7.0)
	naves_perdidas += 1
	if vidas > 0:
		vidas -= 1
	_revivir = DatosRelevo.ESPERA_MUERTE if modo_relevo != null else ESPERA_REVIVIR


func _revivir_nave() -> void:
	# B-034: la cuenta de la reaparición se apaga aquí; si no, "Reiniciar punto de control" durante los 1,5 s de
	# derribo revivía ya y la cuenta pendiente volvía a reiniciar el tramo segundos después.
	_revivir = -1.0
	if vidas == 0:
		# Campaña (v1.4): sin naves la misión no se cierra sola; hay derrota y se decide cómo seguir.
		if vidas_max > 0:
			_entrar_derrota()
		else:
			_terminar(false)
		return
	_reaparecer()


## Reaparece en el último punto de control: el tramo actual (o su punto intermedio) si la misión no declara los suyos.
func _reaparecer() -> void:
	reinicios += 1
	_limpiar_combate()
	if control_declarado() and tramo_control < tramo:
		_volver_a_tramo(tramo_control)
	else:
		tramo_actual.revivir()
	nave.reset_physics_interpolation()
	camara.ajustar_a_nave()
	# B-007: las rocas cercanas al punto de reaparición se activan ya, no medio segundo después.
	campo.activar_cerca(nave.global_position)
	if modo_extra != null:
		modo_extra.al_revivir()


func _anotar_dano(golpe: Golpe, dano: float) -> void:
	var de: String = "?"
	if is_instance_valid(golpe.origen) and golpe.origen is Enemigo:
		de = String((golpe.origen as Enemigo).tipo)
	var clave: String = "%s/%s" % [golpe.tipo, de]
	dano_fuentes[clave] = snappedf(float(dano_fuentes.get(clave, 0.0)) + dano, 0.1)


func registrar_evento(evento: StringName, posicion: Vector3) -> void:
	eventos[evento] = int(eventos.get(evento, 0)) + 1
	print("Evento de límites: ", evento, " en ", posicion, " (tramo ", tramo, ")")


## `avisar` = false: no se emite `terminada` (salir al hangar desde la derrota: no hay pantalla de resultados).
func _terminar(exito: bool, avisar: bool = true) -> void:
	finalizada = true
	completada = exito
	resultado = {
		"mision": String(id_mision),
		"modo": String(modo_juego),
		"dificultad": String(Juego.dificultad),
		"nave": String(Juego.nave_elegida),
		"completada": exito,
		"tiempo": snappedf(tiempo, 0.01),
		"muertes": muertes,
		"reinicios": reinicios,
		"causas_muerte": causas_muerte.duplicate(),
		"detalle_muertes": detalle_muertes.duplicate(true),
		"inicio_tramos": inicio_tramos.duplicate(),
		"dano_fuentes": dano_fuentes.duplicate(),
		"derribos": marcador.derribos,
		"puntaje_combate": marcador.puntos,
		"puntaje_jefe": puntaje_jefe,
		"combo_max": marcador.combo_max,
		"casco": snappedf(nave.salud.vida, 0.1),
		"casco_max": nave.salud.vida_max,
		"dano_casco": snappedf(dano_casco, 0.1),
		"dano_recibido": snappedf(nave.salud.dano_total, 0.1),
		"nucleos": nucleos.duplicate(),
		"secretos": _textos(secretos),
		"recogibles": recogidos.duplicate(),
		"opcionales": _textos(opcionales),
		"rescates": _textos(rescates),
		"desafios": _textos(desafios),
		"derrotados": derrotados.duplicate(),
		"ramas": _textos(ramas),
		"creditos_secretos": creditos_secretos.duplicate(),
		"choques": nave.choques,
		"maniobras": maniobras,
		"overshoots": overshoot.overshoots,
		"overshoot_intentos": overshoot.intentos,
		"pilotaje": pilotaje.duplicate(true),
		"fuera_volumen": int(eventos[&"fuera_volumen"]),
		"dentro_geometria": int(eventos[&"dentro_geometria"]),
		"tramo": tramo,
		"tramos": tramos.size(),
		"vidas": vidas,
		"vidas_max": vidas_max,
		"naves_perdidas": naves_perdidas,
		"derrotas": derrotas,
		"continuaciones": continuaciones,
		"creditos_en_vivo": creditos_en_vivo,
		"armas_halladas": armas_halladas.duplicate(),
		"piloto": String(nave.piloto_id),
		"arma_primaria": String(nave.armas.arma_id),
		"arma_secundaria": String(nave.arma_secundaria),
	}
	if vidas_max > 0:
		# v1.4: lo que cuestan las naves perdidas y haber seguido tras una derrota (Medallas y Progreso.registrar lo aplican).
		resultado["penalizacion_puntaje"] = DatosVidas.penalizacion_puntaje(Juego.dificultad, naves_perdidas)
		resultado["penalizacion_creditos"] = DatosVidas.penalizacion_creditos(Juego.dificultad, naves_perdidas, continuaciones)
		resultado["medalla_tope"] = String(DatosVidas.medalla_tope(continuaciones))
	var calculo: Dictionary = Medallas.calcular(resultado, id_mision, Juego.dificultad)
	if modo_juego == &"vuelo_libre":
		# Vuelo libre no da medallas (GDD §10.2): solo cuenta la exploración.
		calculo["medalla"] = &""
		calculo["insignias"] = []
	if modo_extra != null:
		resultado.merge(modo_extra.resumen(), true)
		calculo = modo_extra.calcular_puntaje(resultado)
	elif modo_relevo != null:
		resultado.merge(modo_relevo.resumen(), true)
		calculo["medalla"] = &""
		calculo["insignias"] = []
	resultado["desglose"] = calculo
	resultado["puntaje"] = int(calculo["total"])
	resultado["medalla"] = String(calculo["medalla"])
	resultado["insignias"] = _textos(calculo["insignias"])
	Eventos.mision_terminada.emit(resultado)
	if avisar:
		terminada.emit(resultado)


static func _textos(lista: Array) -> Array[String]:
	var salida: Array[String] = []
	for valor: Variant in lista:
		salida.append(String(valor))
	return salida
