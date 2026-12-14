class_name PartidaRelevo
extends RefCounted
## Estado puro de una sesión de Relevo (2 jugadores por turnos):
## gestiona nombres, naves, rondas, alternancia de turnos, repetición o subida de nivel,
## rachas, marcador, ganador y revancha sin tocar el guardado de campaña.

var nombres: Array[String] = ["Jugador 1", "Jugador 2"]
var naves: Array[StringName] = [&"vector", &"vector"]
var rondas_total: int = DatosRelevo.RONDAS_DEFECTO
var modo_entrada: StringName = DatosRelevo.ENTRADA_COMPARTIDO
var mandos: Array[int] = [0, 1]

var ronda_actual: int = 1
var jugador_actual: int = 0
var turno_global: int = 0
var nivel_dificultad: int = 1
var nivel_maximo: int = 1
var indice_reto: int = 0
var fallos_reto: int = 0
var mision_actual: Dictionary = {}
var jugadores: Array[Dictionary] = []
var ultimo_turno: Dictionary = {}
var terminada: bool = false
var semilla_partida: int = 1

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func limpiar_nombre(texto: String, defecto: String) -> String:
	var limpio: String = texto.strip_edges()
	if limpio.length() > DatosRelevo.NOMBRE_MAX_LARGO:
		limpio = limpio.left(DatosRelevo.NOMBRE_MAX_LARGO).strip_edges()
	return limpio if not limpio.is_empty() else defecto


func configurar(p_nombres: Array[String], p_naves: Array[StringName], p_rondas: int,
		p_modo_entrada: StringName, p_mandos: Array[int], p_semilla: int = -1) -> void:
	var def1: String = TranslationServer.translate("RELEVO_J1_DEFECTO")
	var def2: String = TranslationServer.translate("RELEVO_J2_DEFECTO")
	if def1 == "RELEVO_J1_DEFECTO":
		def1 = "Jugador 1"
	if def2 == "RELEVO_J2_DEFECTO":
		def2 = "Jugador 2"
	var n1: String = limpiar_nombre(p_nombres[0] if p_nombres.size() > 0 else "", def1)
	var n2: String = limpiar_nombre(p_nombres[1] if p_nombres.size() > 1 else "", def2)
	nombres = [n1, n2]
	var nav1: StringName = p_naves[0] if p_naves.size() > 0 and p_naves[0] in DatosRelevo.NAVES else &"vector"
	var nav2: StringName = p_naves[1] if p_naves.size() > 1 and p_naves[1] in DatosRelevo.NAVES else &"vector"
	naves = [nav1, nav2]
	rondas_total = clampi(p_rondas, 1, 20)
	modo_entrada = p_modo_entrada if p_modo_entrada in DatosRelevo.MODOS_ENTRADA else DatosRelevo.ENTRADA_COMPARTIDO
	var m0: int = p_mandos[0] if p_mandos.size() > 0 else 0
	var m1: int = p_mandos[1] if p_mandos.size() > 1 else 1
	mandos = [maxi(0, m0), maxi(0, m1)]
	_reiniciar_estado(p_semilla)


func _reiniciar_estado(p_semilla: int = -1) -> void:
	semilla_partida = p_semilla if p_semilla >= 0 else maxi(1, int(Juego.rng.randi() & 0x7FFFFFFF))
	_rng.seed = semilla_partida
	ronda_actual = 1
	jugador_actual = 0
	turno_global = 0
	nivel_dificultad = 1
	nivel_maximo = 1
	indice_reto = 0
	fallos_reto = 0
	terminada = false
	ultimo_turno = {}
	jugadores = [_nuevo_marcador(), _nuevo_marcador()]
	mision_actual = DatosRelevo.generar_mision(nivel_dificultad, indice_reto, _rng)


static func _nuevo_marcador() -> Dictionary:
	return {
		"puntos": 0,
		"superadas": 0,
		"racha_actual": 0,
		"mejor_racha": 0,
		"derribos": 0,
		"turnos_jugados": 0,
	}


func nave_actual() -> StringName:
	return naves[jugador_actual]


func nombre_actual() -> String:
	return nombres[jugador_actual]


func mando_de_jugador(idx: int) -> int:
	if modo_entrada != DatosRelevo.ENTRADA_DOS_MANDOS:
		return -1
	return mandos[clampi(idx, 0, 1)]


func mando_activo() -> int:
	return mando_de_jugador(jugador_actual)


func info_turno_actual() -> Dictionary:
	return {
		"reto": mision_actual.duplicate(true),
		"jugador_indice": jugador_actual,
		"jugador_nombre": nombres[jugador_actual],
		"ronda": ronda_actual,
		"rondas_total": rondas_total,
	}


func registrar_turno(resultado: Dictionary) -> Dictionary:
	if terminada:
		return ultimo_turno
	var idx: int = jugador_actual
	var ficha: Dictionary = jugadores[idx]
	var completada: bool = bool(resultado.get("completada", false))
	var derribos: int = maxi(0, int(resultado.get("derribos", 0)))
	var combate: int = maxi(0, int(resultado.get("puntaje_combate", 0)) + int(resultado.get("puntaje_jefe", 0)))
	var restante: float = maxf(0.0, float(resultado.get("relevo_restante", 0.0)))
	var nivel_jugado: int = nivel_dificultad
	var tipo_jugado: StringName = StringName(mision_actual.get("tipo", &"sobrevivir"))

	ficha["turnos_jugados"] = int(ficha["turnos_jugados"]) + 1
	ficha["derribos"] = int(ficha["derribos"]) + derribos

	var puntos_turno: int = combate
	var subio_nivel: bool = false
	var repite_reto: bool = false

	if completada:
		var racha: int = int(ficha["racha_actual"]) + 1
		ficha["racha_actual"] = racha
		ficha["mejor_racha"] = maxi(int(ficha["mejor_racha"]), racha)
		ficha["superadas"] = int(ficha["superadas"]) + 1
		var bono_base: int = int(mision_actual.get("bono_base", 1800))
		var bono_nivel: int = DatosRelevo.BONO_NIVEL * (nivel_jugado - 1)
		var bono_racha: int = DatosRelevo.BONO_RACHA * maxi(0, racha - 1)
		var bono_tiempo: int = roundi(restante) * DatosRelevo.BONO_SEGUNDO if tipo_jugado != &"sobrevivir" else 0
		puntos_turno += bono_base + bono_nivel + bono_racha + bono_tiempo
		nivel_dificultad += 1
		nivel_maximo = maxi(nivel_maximo, nivel_dificultad)
		subio_nivel = true
		fallos_reto = 0
		indice_reto += 1
	else:
		ficha["racha_actual"] = 0
		fallos_reto += 1
		if fallos_reto >= DatosRelevo.MAX_FALLOS_MISMO_RETO:
			fallos_reto = 0
			indice_reto += 1
		else:
			repite_reto = true

	ficha["puntos"] = int(ficha["puntos"]) + puntos_turno
	ultimo_turno = {
		"jugador": idx,
		"nombre": nombres[idx],
		"completada": completada,
		"puntos": puntos_turno,
		"derribos": derribos,
		"nivel": nivel_jugado,
		"nivel_nuevo": nivel_dificultad,
		"subio_nivel": subio_nivel,
		"repite_reto": repite_reto,
		"motivo": StringName(resultado.get("relevo_motivo", &"derribo" if not completada else &"completada")),
	}

	turno_global += 1
	if turno_global >= rondas_total * 2:
		terminada = true
	else:
		jugador_actual = 1 - jugador_actual
		ronda_actual = int(floorf(float(turno_global) / 2.0)) + 1
		if not repite_reto:
			mision_actual = DatosRelevo.generar_mision(nivel_dificultad, indice_reto, _rng)

	return ultimo_turno


func ganador() -> Dictionary:
	var j0: Dictionary = jugadores[0]
	var j1: Dictionary = jugadores[1]
	var p0: int = int(j0["puntos"])
	var p1: int = int(j1["puntos"])
	if p0 != p1:
		return {"indice": 0 if p0 > p1 else 1, "empate": false, "motivo": &"puntos"}
	var s0: int = int(j0["superadas"])
	var s1: int = int(j1["superadas"])
	if s0 != s1:
		return {"indice": 0 if s0 > s1 else 1, "empate": false, "motivo": &"superadas"}
	var r0: int = int(j0["mejor_racha"])
	var r1: int = int(j1["mejor_racha"])
	if r0 != r1:
		return {"indice": 0 if r0 > r1 else 1, "empate": false, "motivo": &"racha"}
	return {"indice": -1, "empate": true, "motivo": &"empate"}


func revancha(p_semilla: int = -1) -> void:
	_reiniciar_estado(p_semilla)
