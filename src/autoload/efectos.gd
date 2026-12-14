extends Node
## Efectos globales (autoload): trauma de cámara, hit-stop, cámara lenta, destellos/viñeta de pantalla,
## pool fijo de números flotantes y despacho central a EfectosMundo / FxNave / Sonido.
## Todo es no-op seguro en headless (y el time_scale nunca cambia en bot ni headless).

const TRAUMA_CAIDA: float = 2.2
const MAX_FLOTANTES: int = 32
const DESTELLO_MAX: float = 0.55
const DESTELLO_DURACION_MAX: float = 0.35
## La viñeta de daño se apaga en ~0,6 s desde el máximo.
const VINETA_CAIDA: float = 1.0 / 0.6

const PRESETS: Dictionary = {
	&"bajo": {"luces_max": 4, "ondas_max": 12, "escombros_max": 40, "chispas_max": 120, "humo_max": 72, "explosiones_max": 8, "polvo_max": 140, "particulas_factor": 0.5, "motion_blur": false},
	&"medio": {"luces_max": 10, "ondas_max": 20, "escombros_max": 96, "chispas_max": 240, "humo_max": 132, "explosiones_max": 12, "polvo_max": 260, "particulas_factor": 1.0, "motion_blur": true},
	&"alto": {"luces_max": 20, "ondas_max": 28, "escombros_max": 160, "chispas_max": 380, "humo_max": 200, "explosiones_max": 16, "polvo_max": 360, "particulas_factor": 1.6, "motion_blur": true},
}

var trauma: float = 0.0
var destello_color: Color = Color.WHITE
var destello_alfa: float = 0.0
var vineta_dano: float = 0.0
var flotantes: Array[Dictionary] = []

var mision_actual: Mision = null
var mundo: EfectosMundo = null
var fx_nave: FxNave = null
## v1.3: piezas sueltas que quedan unos segundos (null en headless).
var restos: RestosPersistentes = null

var _destello_vel: float = 2.0
## Nave del jugador registrada (modo asistido: se le pone el factor de daño y se actualiza si cambia el ajuste).
var _nave_jugador: WeakRef = null
var _flotante_idx: int = 0
var _escala_hasta_us: int = 0
var _mat_anillo_f2: StandardMaterial3D = null
var _mat_anillo_f3: StandardMaterial3D = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_inicializar_flotantes()
	Ajustes.cambiado.connect(_al_cambiar_ajuste)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _inicializar_flotantes() -> void:
	flotantes.clear()
	for _i: int in range(MAX_FLOTANTES):
		flotantes.append({
			"activo": false,
			"pos": Vector3.ZERO,
			"texto": "",
			"color": Color.WHITE,
			"edad": 0.0,
			"duracion": 0.9,
			"escala": 1.0,
		})


static func es_headless() -> bool:
	return DisplayServer.get_name() == "headless"


func limites_preset(nivel: StringName = &"") -> Dictionary:
	var clave: StringName = nivel if nivel != &"" else Ajustes.preset()
	if clave == &"ultra":
		clave = &"alto"
	return PRESETS.get(clave, PRESETS[&"medio"]) as Dictionary


func _es_bot() -> bool:
	if mision_actual != null and is_instance_valid(mision_actual) and mision_actual.control is ControlBot:
		return true
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--bot" or arg.begins_with("--jefe="):
			return true
	return false


## `cantidad` se escala con la sacudida de cámara de Accesibilidad (0 a 100 %).
func agregar_trauma(cantidad: float) -> void:
	trauma = clampf(trauma + cantidad * Ajustes.sacudida_camara(), 0.0, 1.0)


func hit_stop(duracion: float = 0.045) -> void:
	if es_headless() or _es_bot():
		return
	var d: float = clampf(duracion, 0.03, 0.08)
	Engine.time_scale = 0.06
	_escala_hasta_us = maxi(_escala_hasta_us, Time.get_ticks_usec() + int(d * 1000000.0))


func camara_lenta(escala_tiempo: float, duracion: float) -> void:
	if es_headless() or _es_bot():
		return
	Engine.time_scale = clampf(escala_tiempo, 0.15, 0.85)
	_escala_hasta_us = maxi(_escala_hasta_us, Time.get_ticks_usec() + int(maxf(duracion, 0.05) * 1000000.0))


func destello_pantalla(col: Color, intensidad: float = 0.35, duracion: float = 0.22) -> void:
	if es_headless():
		return
	# Destello corto: tope de opacidad y de duración para que nunca deje la pantalla lavada (la viñeta del HUD lo
	# concentra en los bordes).
	var ficha: Vector2 = parametros_destello(destello_alfa, intensidad, duracion, Ajustes.reducir_destellos())
	destello_color = col
	destello_alfa = ficha.x
	_destello_vel = ficha.y


## Opacidad y velocidad de caída (x, y) de un destello nuevo sobre uno en curso (`actual`). Con "reducir destellos"
## (Accesibilidad) son mucho menos opacos y algo más lentos, nunca bruscos.
static func parametros_destello(actual: float, intensidad: float, duracion: float, reducido: bool) -> Vector2:
	var tope: float = DESTELLO_MAX
	var lento: float = 1.0
	if reducido:
		intensidad *= DatosAccesibilidad.DESTELLO_REDUCIDO_FACTOR
		tope = DatosAccesibilidad.DESTELLO_REDUCIDO_MAX
		lento = DatosAccesibilidad.DESTELLO_REDUCIDO_DURACION
	var alfa: float = clampf(maxf(actual, intensidad), 0.0, tope)
	return Vector2(alfa, maxf(alfa / clampf(duracion * lento, 0.05, DESTELLO_DURACION_MAX * lento), 0.5))


func pulso_vineta(intensidad: float = 0.75) -> void:
	if es_headless():
		return
	vineta_dano = clampf(maxf(vineta_dano, intensidad), 0.0, 1.0)


func numero_flotante(pos: Vector3, texto: String, col: Color = Paleta.AMARILLO_BALIZA, escala: float = 1.0) -> void:
	if es_headless() or flotantes.is_empty():
		return
	var slot: Dictionary = flotantes[_flotante_idx]
	_flotante_idx = (_flotante_idx + 1) % MAX_FLOTANTES
	slot["activo"] = true
	slot["pos"] = pos
	slot["texto"] = texto
	slot["color"] = col
	slot["edad"] = 0.0
	slot["duracion"] = 1.1
	slot["escala"] = escala
	slot["combo"] = 0


func numero_puntaje(pos: Vector3, puntos: int, combo: int = 0) -> void:
	if puntos <= 0:
		return
	var col: Color = Paleta.AMARILLO_BALIZA if combo >= 10 else (Paleta.CIAN_PULSO if combo >= 3 else Color(0.95, 0.97, 1.0))
	var esc: float = 1.25 if combo >= 10 else (1.1 if combo >= 3 else 1.0)
	numero_flotante(pos + Vector3(0.0, 2.0, 0.0), "+%d" % puntos, col, esc)
	# Fase 13: el HUD muestra el multiplicador junto al número (×N).
	if not flotantes.is_empty():
		flotantes[(_flotante_idx - 1 + MAX_FLOTANTES) % MAX_FLOTANTES]["combo"] = combo


func registrar_mision(m: Mision) -> void:
	Engine.time_scale = 1.0
	_escala_hasta_us = 0
	trauma = 0.0
	destello_alfa = 0.0
	vineta_dano = 0.0
	for slot: Dictionary in flotantes:
		slot["activo"] = false
	mision_actual = m
	fx_nave = null
	mundo = null
	restos = null
	if es_headless():
		return
	restos = RestosPersistentes.new()
	restos.name = "RestosPersistentes"
	m.add_child(restos)
	mundo = EfectosMundo.new()
	mundo.mision = m
	mundo.name = "EfectosMundo"
	mundo.configurar(limites_preset())
	m.add_child(mundo)


func registrar_nave(n: Nave) -> void:
	if n != null and n.salud != null:
		# Modo asistido (Accesibilidad): la nave del jugador recibe menos daño (DatosAccesibilidad.ASISTIDO_FACTOR_DANO).
		n.salud.factor_recibido = Ajustes.factor_dano_recibido()
		_nave_jugador = weakref(n)
	if es_headless() or n == null:
		return
	fx_nave = FxNave.new()
	fx_nave.name = "FxNave"
	fx_nave.nave = n
	n.add_child(fx_nave)


func precalentar(punto: Vector3) -> void:
	if es_headless():
		return
	if is_instance_valid(mundo):
		mundo.precalentar(punto)
	if is_instance_valid(restos):
		restos.emitir(punto, Vector3.ZERO, 1, 0.6, Paleta.TITANIO)


func limpiar_precalentado() -> void:
	if es_headless():
		return
	if is_instance_valid(mundo):
		mundo.limpiar_precalentado()
	if is_instance_valid(restos):
		restos.limpiar()


func registrar_enemigo(e: Enemigo) -> void:
	if mundo == null or not is_instance_valid(mundo) or e == null:
		return
	mundo.registrar_enemigo(e)
	if not e is ParteJefe:
		mundo.aparicion(e.global_position, float(e.datos.get("radio", 3.0)))


func registrar_portal(portal: MeshInstance3D) -> void:
	if mundo != null and is_instance_valid(mundo):
		mundo.registrar_portal(portal)


# --- Acciones de combate y mundo --------------------------------------------------------------------------------

func disparo_laser(origen: Transform3D, haces: int, separacion: float, nivel: Dictionary) -> void:
	if fx_nave != null and is_instance_valid(fx_nave):
		fx_nave.notificar_disparo()
	if mundo == null or not is_instance_valid(mundo):
		return
	var es_hiper: bool = haces >= 3
	var col: Color = Color(0.75, 1.0, 1.0) if es_hiper else Paleta.CIAN_PULSO
	var ancho: float = separacion + float(nivel.get("ancho", 0.0))
	var centro_boca: Vector3 = origen * Vector3(0.0, -0.15, -2.8)
	var frente_dir: Vector3 = -origen.basis.z.normalized()
	var cada: int = maxi(1, roundi(6.0 / float(maxi(1, haces))))
	for k: int in range(haces):
		var lado: float = -1.0 + 2.0 * float(k) / float(maxi(1, haces - 1))
		var boca: Vector3 = origen * Vector3(ancho * lado, -0.15, -2.7)
		mundo.chispas_dir(boca, frente_dir * 18.0, cada, col, 0.14, 0.55)
	mundo.luz(centro_boca, col, 2.2, 16.0, 0.05)


func lanzar_misil(pos: Vector3, _base_nave: Basis) -> void:
	Sonido.efecto(&"misil_lanzamiento", pos)
	if mundo == null or not is_instance_valid(mundo):
		return
	mundo.chispas(pos, 8, Paleta.AMBAR_CONTENEDOR, 16.0, 0.28, 0.7)
	mundo.luz(pos, Paleta.AMBAR_CONTENEDOR, 3.6, 20.0, 0.10)


func soltar_bengalas(pos: Vector3, base: Basis, bando: int) -> void:
	Sonido.efecto(&"bengalas", pos)
	if bando == Capas.BANDO_JUGADOR:
		Dispositivos.vibrar(&"bengalas")
		destello_pantalla(Paleta.AMARILLO_BALIZA, 0.10, 0.12)
	if mundo == null or not is_instance_valid(mundo):
		return
	mundo.luz(pos, Paleta.AMARILLO_BALIZA, 6.0, 34.0, 0.20)
	mundo.chispas_dir(pos, base.z * 16.0, 14, Paleta.AMARILLO_BALIZA, 0.35, 0.9)
	mundo.emitir_humo(pos + base.z * 2.0, base.z * 5.0, 1.8, 0.65, Color(0.92, 0.88, 0.78, 0.55))


func misil_fallado(pos: Vector3) -> void:
	Sonido.efecto(&"misil_falla", pos)
	if mundo == null or not is_instance_valid(mundo):
		return
	mundo.chispas(pos, 12, Paleta.NARANJA_AVISO, 24.0, 0.32, 0.85)
	mundo.onda(pos, Vector3.ZERO, 0.8, 4.5, 0.25, Paleta.NARANJA_AVISO, 0.6)
	mundo.luz(pos, Paleta.NARANJA_AVISO, 4.0, 22.0, 0.14)


## El texto "¡ESQUIVADO!" lo pone el HUD (hud.mostrar_esquivado) y la vibración el silbido del misil al pasar cerca
## (Misil._revisar_silbido): aquí solo sonido y destello, para no duplicar avisos.
func misil_esquivado(pos: Vector3, motivo: StringName) -> void:
	Sonido.efecto(&"esquivado", pos)
	var col: Color = Paleta.AMARILLO_BALIZA if motivo == &"bengala" else Paleta.CIAN_PULSO
	destello_pantalla(col, 0.22, 0.18)


func turbo_inicio(nave: Nave) -> void:
	if not is_instance_valid(mundo) or nave.estela == null:
		return
	var cola: Transform3D = nave.estela.global_transform
	var escape: Vector3 = cola.basis.z.normalized()
	var centro: Vector3 = cola.origin + escape * 1.4
	destello_pantalla(Paleta.LUZ_FRIA, 0.12, 0.16)
	mundo.luz(centro, Paleta.LUZ_FRIA, 4.5, 26.0, 0.14)
	mundo.onda(centro, escape, 0.65, 6.0, 0.34, Paleta.CIAN_PULSO)
	mundo.chispas_dir(centro, escape * 24.0, 14, Paleta.LUZ_FRIA, 0.34, 0.62)


func barrel_roll(n: Nave, _direccion_roll: int) -> void:
	if n == null:
		return
	Sonido.efecto(&"barrel_roll", n.global_position)
	if mundo == null or not is_instance_valid(mundo):
		return
	mundo.onda(n.global_position, n.frente(), 2.2, 7.5, 0.32, Paleta.CIAN_PULSO)
	mundo.luz(n.global_position, Paleta.CIAN_PULSO, 3.2, 22.0, 0.16)
	var radio_onda: float = float(n.datos.get("onda_radio", 0.0))
	if radio_onda > 0.0:
		mundo.onda(n.global_position, Vector3.UP, 3.0, radio_onda, 0.38, Paleta.CIAN_PULSO)


func desvio_perfecto(pos: Vector3) -> void:
	Sonido.efecto(&"desvio_perfecto", pos)
	hit_stop(0.035)
	destello_pantalla(Paleta.AMARILLO_BALIZA, 0.18, 0.16)
	numero_flotante(pos + Vector3(0.0, 2.5, 0.0), tr("HUD_DESVIO"), Paleta.AMARILLO_BALIZA, 1.2)
	if mundo == null or not is_instance_valid(mundo):
		return
	mundo.chispas(pos, 18, Paleta.AMARILLO_BALIZA, 28.0, 0.4, 1.0)
	mundo.onda(pos, Vector3.UP, 1.5, 7.0, 0.3, Paleta.AMARILLO_BALIZA)
	mundo.luz(pos, Paleta.AMARILLO_BALIZA, 5.5, 30.0, 0.18)


func impacto_proyectil(pos: Vector3, golpe: Golpe, _recibido: float) -> void:
	if mundo == null or not is_instance_valid(mundo):
		return
	if golpe == null:
		mundo.chispas(pos, 5, Paleta.NARANJA_AVISO, 18.0, 0.22, 0.6)
		return
	if golpe.bando == Capas.BANDO_JUGADOR:
		mundo.chispas(pos, 6, Paleta.CIAN_PULSO, 20.0, 0.22, 0.65)


func golpe_nave(n: Nave, golpe: Golpe, _dano: float) -> void:
	if n == null or golpe == null:
		return
	if fx_nave != null and is_instance_valid(fx_nave) and n.salud != null and n.salud.escudo > 0.0:
		fx_nave.notificar_golpe_escudo(golpe.posicion, false)


func reparto_nave(n: Nave, al_escudo: float, al_casco: float) -> void:
	if n == null:
		return
	if al_escudo > 0.0:
		if fx_nave != null and is_instance_valid(fx_nave):
			fx_nave.notificar_golpe_escudo(n.global_position - n.frente() * 2.0, n.salud.escudo <= 0.0)
		if mundo != null and is_instance_valid(mundo):
			mundo.chispas(n.global_position, 10, Paleta.AZUL_ESCUDO, 20.0, 0.28, 0.85)
			mundo.onda(n.global_position, n.frente(), 2.4, 5.5, 0.2, Paleta.AZUL_ESCUDO)
			mundo.luz(n.global_position, Paleta.AZUL_ESCUDO, 4.5, 24.0, 0.12)
	if al_casco > 0.0:
		pulso_vineta(clampf(0.55 + al_casco / maxf(n.salud.vida_max, 1.0) * 4.0, 0.55, 1.0))
		destello_pantalla(Paleta.ROJO_AMENAZA, 0.1, 0.12)
		if mundo != null and is_instance_valid(mundo):
			mundo.chispas(n.global_position, 14, Paleta.NARANJA_AVISO, 26.0, 0.35, 1.0)
			mundo.escombros(n.global_position, 4, 0.45, Paleta.TITANIO, 18.0, false)
			mundo.luz(n.global_position, Paleta.NARANJA_AVISO, 4.5, 24.0, 0.12)


func muerte_nave(n: Nave) -> void:
	if n == null:
		return
	agregar_trauma(0.55)
	destello_pantalla(Paleta.ROJO_AMENAZA, 0.3, 0.25)
	pulso_vineta(1.0)
	if mundo != null and is_instance_valid(mundo):
		mundo.iniciar_muerte_nave(n.global_position, n.global_basis, n.velocidad_mundo)


# --- v1.3: colisiones con lógica, daño localizado y restos --------------------------------------------------------

## Choque de la nave contra el terreno según su clase (roce | medio | frontal): sacudida, sonido, chispas que salen de la
## pared y, si es fuerte, escombros, destello rojo y un hit-stop corto (no-op en bot y headless).
func choque_nave(n: Nave, clase: StringName, punto: Vector3, normal: Vector3, trauma_choque: float, chispas_n: int) -> void:
	if n == null:
		return
	agregar_trauma(trauma_choque)
	Sonido.efecto(&"choque_terreno" if clase == &"frontal" else &"raspado", punto)
	if clase == &"frontal":
		hit_stop(0.05)
		destello_pantalla(Paleta.ROJO_AMENAZA, 0.18, 0.18)
		pulso_vineta(0.6)
	if mundo == null or not is_instance_valid(mundo):
		return
	var fuera: Vector3 = normal.normalized() if normal.length_squared() > 0.0001 else Vector3.UP
	mundo.chispas_dir(punto, fuera * 16.0 + n.velocidad_mundo * 0.3, chispas_n, Paleta.AMARILLO_BALIZA, 0.35, 0.8)
	if clase != &"roce":
		mundo.chispas(punto, chispas_n / 2, Paleta.NARANJA_AVISO, 24.0, 0.4, 0.9)
		mundo.escombros(punto + fuera * 0.6, 3 if clase == &"medio" else 7, 0.35, Paleta.TITANIO, 18.0, clase == &"frontal")
		mundo.luz(punto + fuera * 1.5, Paleta.NARANJA_AVISO, 5.0, 30.0, 0.16)


## La nave se desatasca sola de una pared: chispas hacia fuera y un chirrido corto.
func liberar_nave(n: Nave, normal: Vector3) -> void:
	if n == null:
		return
	Sonido.efecto(&"roce_terreno", n.global_position)
	if mundo != null and is_instance_valid(mundo):
		mundo.chispas_dir(n.global_position, normal.normalized() * 20.0, 12, Paleta.AMARILLO_BALIZA, 0.3, 0.8)


## El cañón se atasca (cabina dañada): chispas en la boca de los cañones.
func fallo_arma(n: Nave) -> void:
	if n == null:
		return
	Sonido.efecto(&"misil_falla", n.global_position)
	if mundo != null and is_instance_valid(mundo):
		mundo.chispas_dir(n.global_position + n.frente() * 2.2, n.frente() * 6.0, 8, Paleta.NARANJA_AVISO, 0.3, 0.7)


## v1.4: el motor dañado tose (golpe sordo grave, chispas en la tobera y una sacudida corta). Sin pantalla: solo el sonido lógico.
func tos_motor(n: Nave) -> void:
	if n == null:
		return
	Sonido.efecto(&"motor_tos", n.global_position, 0.6)
	if es_headless():
		return
	agregar_trauma(0.12)
	if mundo != null and is_instance_valid(mundo):
		var cola: Vector3 = n.global_transform * (DatosDanoZonas.PUNTOS[DatosDanoZonas.MOTOR] as Vector3)
		mundo.chispas_dir(cola, -n.frente() * 8.0, 6, Paleta.NARANJA_AVISO, 0.3, 0.6)


## Se reparan las zonas (Célula de Reparación, habilidad de piloto).
func reparacion_nave(n: Nave) -> void:
	if n == null:
		return
	Sonido.efecto(&"rescate_ok", n.global_position)
	numero_flotante(n.global_position + Vector3(0.0, 2.6, 0.0), tr("AVISO_ZONAS_REPARADAS"), Paleta.VERDE_VITAL, 1.1)
	if mundo != null and is_instance_valid(mundo):
		mundo.onda(n.global_position, n.frente(), 2.0, 9.0, 0.4, Paleta.VERDE_VITAL)
		mundo.chispas(n.global_position, 14, Paleta.VERDE_VITAL, 20.0, 0.4, 0.8)


## Aviso al subir una zona al estado de fuego (2) o destruida (3).
func aviso_zona(n: Nave, zona: StringName, estado: int) -> void:
	if n == null or estado < 2:
		return
	var clave: String = "AVISO_ZONA_DESTRUIDA" if estado >= 3 else "AVISO_ZONA_DANADA"
	numero_flotante(n.global_position + Vector3(0.0, 2.4, 0.0), tr(clave) % tr(String(DatosDanoZonas.NOMBRES[zona])),
		DatosDanoZonas.color_estado(estado), 1.15)
	Sonido.efecto(&"ui_error")


## Pieza que se desprende de la nave del jugador (zona destruida): chispas, escombros y restos que quedan un rato.
func pieza_nave(n: Nave, zona: StringName) -> void:
	if n == null:
		return
	var punto: Vector3 = n.global_transform * (DatosDanoZonas.PUNTOS[zona] as Vector3)
	Sonido.efecto(&"choque_terreno", punto)
	agregar_trauma(0.3)
	var lado: Vector3 = n.global_basis.x * (-1.0 if zona == DatosDanoZonas.ALA_IZQ else 1.0)
	emitir_restos(punto, lado * 7.0 + n.velocidad_mundo * 0.6, 4, 0.8, Paleta.TITANIO)
	if mundo != null and is_instance_valid(mundo):
		mundo.chispas(punto, 16, Paleta.NARANJA_AVISO, 28.0, 0.4, 1.0)
		mundo.escombros(punto, 5, 0.5, Paleta.TITANIO, 16.0, true)
		mundo.luz(punto, Paleta.NARANJA_AVISO, 6.0, 30.0, 0.2)


## Restos que persisten unos segundos (RestosPersistentes). No-op en headless.
func emitir_restos(pos: Vector3, vel: Vector3, cantidad: int, tam: float, col: Color) -> void:
	if restos != null and is_instance_valid(restos):
		restos.emitir(pos, vel, cantidad, tam, col)


## Humo (o llama, con `fuego`) de una pieza dañada: usa el anillo de humo de motor para no pisar las explosiones.
func humo_dano(pos: Vector3, vel: Vector3, tam: float, fuego: bool) -> void:
	if mundo == null or not is_instance_valid(mundo):
		return
	if fuego:
		# v1.3 M: llama de verdad (shader de fuego) y humo oscuro detrás; antes era una bocanada naranja opaca que con la luz
		# del entorno se veía como una nube beis.
		mundo.llama_dano(pos, vel, tam)
		mundo.emitir_humo(pos + vel * 0.05, vel, tam * 0.85, 0.75, Color(0.13, 0.12, 0.12, 0.5), true, 0.3)
		mundo.chispas_dir(pos, vel + Vector3(0.0, 4.0, 0.0), 1, Paleta.NARANJA_AVISO, 0.25, 0.4)
	else:
		mundo.emitir_humo(pos, vel, tam, 0.8, Color(0.22, 0.21, 0.23, 0.55), true)


func golpe_enemigo(e: Enemigo, golpe: Golpe, _dano: float) -> void:
	if e == null:
		return
	var pos: Vector3 = golpe.posicion if golpe != null else e.global_position
	Sonido.efecto(&"impacto_enemigo", pos)
	if mundo == null or not is_instance_valid(mundo):
		return
	mundo.golpe_enemigo(e)
	var en_escudo: bool = e.salud != null and e.salud.escudo > 0.0
	var col: Color = Paleta.AZUL_ESCUDO if en_escudo else Paleta.NARANJA_AVISO
	mundo.chispas(pos, 7, col, 20.0, 0.24, 0.75)


func aviso_enemigo(e: Enemigo) -> void:
	if mundo != null and is_instance_valid(mundo):
		mundo.aviso_ataque(e)


func muerte_enemigo(e: Enemigo, por_jugador: bool) -> void:
	if e == null:
		return
	if por_jugador and e.tipo in [&"fragata", &"espectro", &"canonera", &"vesper", &"ariete"]:
		hit_stop(0.035)


## v1.1: un perseguidor se estrella contra una roca o una pared: crujido metálico, chorro de chispas que sale de la
## pared, escombros con humo, destello de luz y un golpe de cámara si pasa cerca de la nave.
func choque_terreno(e: Enemigo, punto: Vector3, normal: Vector3) -> void:
	if e == null:
		return
	Sonido.efecto(&"choque_terreno", punto)
	if mision_actual != null and is_instance_valid(mision_actual) and mision_actual.nave != null:
		var lejos: float = mision_actual.nave.global_position.distance_to(punto)
		if lejos < DatosAudio.CHOQUE_TEMBLOR_DISTANCIA:
			agregar_trauma(0.3 * (1.0 - lejos / DatosAudio.CHOQUE_TEMBLOR_DISTANCIA))
	if mundo == null or not is_instance_valid(mundo):
		return
	var fuera: Vector3 = normal.normalized() if normal.length_squared() > 0.0001 else Vector3.UP
	var radio: float = float(e.datos.get("radio", 3.0))
	mundo.chispas_dir(punto, fuera * 34.0 + e.velocidad_mundo * 0.25, 28, Paleta.NARANJA_AVISO, 0.5, 1.2)
	mundo.chispas(punto, 14, Paleta.AMARILLO_BALIZA, 22.0, 0.4, 0.9)
	mundo.escombros(punto + fuera * radio * 0.5, 9, radio * 0.32, Paleta.GRAFITO, 30.0, true)
	mundo.luz(punto + fuera * 2.0, Paleta.NARANJA_AVISO, 7.0, 46.0, 0.35)


## v1.1: roce contra el terreno (el perseguidor no se estrella): chispas a ras de la pared y chirrido corto.
func roce_terreno(punto: Vector3, normal: Vector3, velocidad: Vector3) -> void:
	Sonido.efecto(&"roce_terreno", punto)
	if mundo == null or not is_instance_valid(mundo):
		return
	mundo.chispas_dir(punto, normal * 12.0 + velocidad * 0.45, 10, Paleta.AMARILLO_BALIZA, 0.28, 0.7)


func parte_jefe_destruida(parte: ParteJefe) -> void:
	if parte == null:
		return
	hit_stop(0.05)
	numero_flotante(parte.global_position + Vector3(0.0, 3.0, 0.0), "+%d" % DatosPuntaje.PARTE_JEFE, Paleta.AMARILLO_BALIZA, 1.35)


func jefe_cambio_fase(jefe: Jefe, donde: Vector3, nueva_fase: int) -> void:
	hit_stop(0.06)
	destello_pantalla(Paleta.NARANJA_AVISO, 0.28, 0.25)
	if not es_headless() and jefe != null and is_instance_valid(jefe) and jefe.rotor != null:
		var mat_rotor: StandardMaterial3D = _material_fase(nueva_fase)
		for hijo: Node in jefe.rotor.get_children():
			if hijo is MeshInstance3D and not hijo is ParteJefe:
				(hijo as MeshInstance3D).material_override = mat_rotor
	if mundo != null and is_instance_valid(mundo):
		mundo.onda(donde, Vector3.UP, 6.0, 48.0, 0.65, Paleta.ROJO_AMENAZA if nueva_fase >= 3 else Paleta.NARANJA_AVISO)
		mundo.luz(donde, Paleta.ROJO_AMENAZA, 10.0, 90.0, 0.35)


func _material_fase(fase: int) -> StandardMaterial3D:
	if fase >= 3:
		if _mat_anillo_f3 == null:
			_mat_anillo_f3 = StandardMaterial3D.new()
			_mat_anillo_f3.albedo_color = Paleta.ROJO_AMENAZA
			_mat_anillo_f3.emission_enabled = true
			_mat_anillo_f3.emission = Color(1.0, 0.18, 0.22)
			_mat_anillo_f3.emission_energy_multiplier = 5.5
		return _mat_anillo_f3
	if _mat_anillo_f2 == null:
		_mat_anillo_f2 = StandardMaterial3D.new()
		_mat_anillo_f2.albedo_color = Paleta.NARANJA_AVISO
		_mat_anillo_f2.emission_enabled = true
		_mat_anillo_f2.emission = Color(1.0, 0.48, 0.12)
		_mat_anillo_f2.emission_energy_multiplier = 4.5
	return _mat_anillo_f2


func muerte_jefe(jefe: Jefe) -> void:
	if jefe == null:
		return
	agregar_trauma(1.0)
	camara_lenta(0.35, 0.55)
	destello_pantalla(Color.WHITE, 0.55, 0.45)
	if mundo != null and is_instance_valid(mundo):
		mundo.iniciar_cadena_jefe(jefe.global_position, 42.0)


func detonacion_emp(centro: Vector3, radio: float) -> void:
	hit_stop(0.04)
	agregar_trauma(0.5)
	destello_pantalla(Paleta.CIAN_PULSO, 0.3, 0.25)
	if mundo == null or not is_instance_valid(mundo):
		return
	mundo.onda(centro, Vector3.UP, 3.0, radio, 0.45, Paleta.CIAN_PULSO)
	mundo.onda(centro, Vector3.FORWARD, 3.0, radio * 0.85, 0.4, Color(0.8, 1.0, 1.0))
	mundo.chispas(centro, 28, Paleta.CIAN_PULSO, 42.0, 0.48, 1.4)
	mundo.luz(centro, Paleta.CIAN_PULSO, 11.0, radio * 2.2, 0.32)


func recogida(pos: Vector3, col: Color, es_nucleo: bool) -> void:
	destello_pantalla(col, 0.14 if es_nucleo else 0.08, 0.18)
	if mundo == null or not is_instance_valid(mundo):
		return
	mundo.espiral(pos, col, 20 if es_nucleo else 14)
	mundo.onda(pos, Vector3.UP, 1.5, 11.0 if es_nucleo else 8.0, 0.35, col)
	mundo.luz(pos, col, 6.0, 32.0, 0.25)


func abrir_contenedor(pos: Vector3) -> void:
	Sonido.efecto(&"contenedor_abre", pos)
	if mundo == null or not is_instance_valid(mundo):
		return
	mundo.tapa_salta(pos)
	mundo.chispas(pos, 18, Paleta.AMARILLO_BALIZA, 24.0, 0.45, 1.1)
	mundo.onda(pos, Vector3.UP, 2.0, 12.0, 0.38, Paleta.AMBAR_CONTENEDOR)
	mundo.luz(pos, Paleta.AMARILLO_BALIZA, 7.0, 38.0, 0.28)


func secreto(pos: Vector3) -> void:
	if mundo == null or not is_instance_valid(mundo):
		return
	mundo.onda(pos, Vector3.UP, 2.5, 16.0, 0.45, Paleta.AMARILLO_BALIZA)
	mundo.chispas(pos, 16, Paleta.AMARILLO_BALIZA, 20.0, 0.45, 1.0)
	mundo.luz(pos, Paleta.AMARILLO_BALIZA, 6.5, 40.0, 0.28)


func rescate_aliado(pos: Vector3) -> void:
	Sonido.efecto(&"rescate_ok", pos)
	destello_pantalla(Paleta.VERDE_VITAL, 0.16, 0.24)
	if mundo != null and is_instance_valid(mundo):
		mundo.haz_rescate(pos)


func explosion(pos: Vector3, tamano: float, col_escombros: Color = Paleta.GRAFITO) -> void:
	if mundo == null or not is_instance_valid(mundo):
		return
	mundo.explosion(pos, tamano, col_escombros)


func destello_rareza(pos: Vector3, rareza: StringName) -> void:
	var col: Color = DatosRareza.color_rareza(rareza)
	destello_pantalla(col, 0.16, 0.20)
	if mundo == null or not is_instance_valid(mundo):
		return
	mundo.onda(pos, Vector3.UP, 1.5, 13.0, 0.38, col)
	mundo.chispas(pos, 18, col, 24.0, 0.42, 0.95)
	mundo.luz(pos, col, 7.0, 32.0, 0.25)


func comerciante_aparece(pos: Vector3) -> void:
	Sonido.efecto(&"rescate_ok", pos)
	if mundo == null or not is_instance_valid(mundo):
		return
	mundo.onda(pos, Vector3.UP, 2.5, 22.0, 0.55, Paleta.AMARILLO_BALIZA)
	mundo.chispas(pos, 18, Paleta.AMARILLO_BALIZA, 26.0, 0.48, 1.0)
	mundo.luz(pos, Paleta.AMARILLO_BALIZA, 8.0, 42.0, 0.35)


func cadena_electrica(desde: Vector3, hasta: Vector3) -> void:
	if mundo == null or not is_instance_valid(mundo):
		return
	var medio: Vector3 = (desde + hasta) * 0.5
	var dir: Vector3 = (hasta - desde)
	if dir.length_squared() > 0.01:
		mundo.chispas_dir(desde, dir.normalized() * 34.0, 10, Paleta.CIAN_PULSO, 0.22, 0.8)
	mundo.luz(medio, Paleta.CIAN_PULSO, 5.5, 26.0, 0.14)


func pozo_gravedad(pos: Vector3, radio: float) -> void:
	if mundo == null or not is_instance_valid(mundo):
		return
	var col: Color = DatosRareza.color_rareza(&"legendaria")
	mundo.onda(pos, Vector3.UP, radio * 0.65, 2.5, 0.42, col)
	mundo.chispas(pos, 22, col, 28.0, 0.45, 1.1)
	mundo.luz(pos, col, 8.5, radio * 1.4, 0.28)


func habilidad_piloto(pos: Vector3, col: Color) -> void:
	destello_pantalla(col, 0.14, 0.18)
	if mundo == null or not is_instance_valid(mundo):
		return
	mundo.onda(pos, Vector3.UP, 2.0, 14.0, 0.38, col)
	mundo.chispas(pos, 16, col, 24.0, 0.38, 0.9)
	mundo.luz(pos, col, 6.5, 30.0, 0.24)


func _al_cambiar_ajuste(clave: String) -> void:
	if clave != "modo_asistido" or _nave_jugador == null:
		return
	var nave: Nave = _nave_jugador.get_ref() as Nave
	if nave != null and nave.salud != null:
		nave.salud.factor_recibido = Ajustes.factor_dano_recibido()


func _process(delta: float) -> void:
	if _escala_hasta_us > 0 and Time.get_ticks_usec() >= _escala_hasta_us:
		Engine.time_scale = 1.0
		_escala_hasta_us = 0
	var dt_real: float = delta / maxf(Engine.time_scale, 0.05) if Engine.time_scale < 0.99 else delta
	trauma = maxf(0.0, trauma - TRAUMA_CAIDA * dt_real)
	destello_alfa = maxf(0.0, destello_alfa - _destello_vel * dt_real)
	vineta_dano = maxf(0.0, vineta_dano - VINETA_CAIDA * dt_real)
	for slot: Dictionary in flotantes:
		if not bool(slot["activo"]):
			continue
		slot["edad"] = float(slot["edad"]) + dt_real
		if float(slot["edad"]) >= float(slot["duracion"]):
			slot["activo"] = false
