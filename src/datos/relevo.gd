class_name DatosRelevo
extends RefCounted
## Datos y balance del modo Relevo (2 jugadores por turnos en el mismo PC).
## Todos los números del modo viven aquí: tipos de misión corta (30-90 s), escalado rápido de dificultad,
## recompensas de puntaje y parámetros de entrada.

const MODO: StringName = &"relevo"
const ENTRADA_COMPARTIDO: StringName = &"compartido"
const ENTRADA_DOS_MANDOS: StringName = &"dos_mandos"
const ENTRADA_TECLADO: StringName = &"teclado"
const MODOS_ENTRADA: Array[StringName] = [ENTRADA_COMPARTIDO, ENTRADA_DOS_MANDOS, ENTRADA_TECLADO]

const RONDAS_OPCIONES: Array[int] = [3, 5, 7, 10]
const RONDAS_DEFECTO: int = 5
const NAVES: Array[StringName] = [&"vector", &"cernicalo", &"bastion"]
const COLORES_JUGADOR: Array[Color] = [Paleta.CIAN_PULSO, Paleta.NARANJA_AVISO]
const NOMBRE_MAX_LARGO: int = 16

const ESPERA_TURNO: float = 2.6
const GRACIA_SALTO_TURNO: float = 0.35
const ESPERA_MUERTE: float = 0.85
const MAX_FALLOS_MISMO_RETO: int = 2
const MAX_ENEMIGOS_ACTIVOS: int = 30

const TIPOS_MISION: Array[StringName] = [&"sobrevivir", &"destruir", &"punto", &"jefe"]
const MUNDOS: Array[StringName] = [&"m1", &"m2", &"m3", &"m4", &"m5", &"m6"]
const JEFES: Array[StringName] = [&"j1", &"j2", &"j3", &"j4", &"j5", &"j6"]

const ARENA_RADIO: float = 560.0
const ARENA_HUECO: float = 220.0
const ARENA_ASTEROIDES: int = 26

const BONO_NIVEL: int = 350
const BONO_RACHA: int = 300
const BONO_SEGUNDO: int = 25

const PARAMETROS_MISION: Dictionary = {
	&"sobrevivir": {
		"tiempo_base": 34.0,
		"tiempo_por_nivel": 3.0,
		"tiempo_max": 52.0,
		"intervalo_base": 10.5,
		"intervalo_paso": 0.55,
		"intervalo_min": 6.5,
		"bono_base": 1800,
	},
	&"destruir": {
		"meta_base": 6,
		"meta_max": 14,
		"tiempo_base": 60.0,
		"tiempo_por_nivel": 2.5,
		"tiempo_min": 55.0,
		"tiempo_max": 82.0,
		"intervalo_refuerzo": 7.5,
		"min_vivos": 3,
		"bono_base": 2000,
	},
	&"punto": {
		"distancia_base": 430.0,
		"distancia_por_nivel": 18.0,
		"distancia_min": 420.0,
		"distancia_max": 510.0,
		"radio_meta": 40.0,
		"tiempo_base": 50.0,
		"tiempo_paso": 1.5,
		"tiempo_min": 34.0,
		"bono_base": 1900,
	},
	&"jefe": {
		"tiempo_base": 75.0,
		"tiempo_por_nivel": 2.0,
		"tiempo_min": 70.0,
		"tiempo_max": 90.0,
		"bono_base": 2800,
	},
}

const ESCALADO_LIMITES: Dictionary = {
	"vida_enemigo_base": 1.0,
	"vida_enemigo_paso": 0.18,
	"vida_enemigo_max": 2.6,
	"dano_enemigo_base": 1.65,
	"dano_enemigo_paso": 0.28,
	"dano_enemigo_max": 3.6,
	"vel_enemigo_base": 1.0,
	"vel_enemigo_paso": 0.12,
	"vel_enemigo_max": 1.85,
	"cad_enemigo_base": 1.0,
	"cad_enemigo_paso": 0.15,
	"cad_enemigo_max": 2.2,
	"aviso_min": 0.40,
	"cant_base": 1.0,
	"cant_paso": 0.22,
	"cant_max": 2.4,
	"vida_jugador_base": 0.78,
	"vida_jugador_paso": 0.07,
	"vida_jugador_min": 0.35,
	"escudo_jugador_base": 0.72,
	"escudo_jugador_paso": 0.08,
	"escudo_jugador_min": 0.25,
	"espera_escudo_base": 1.30,
	"espera_escudo_paso": 0.10,
	"espera_escudo_max": 2.0,
	"jefe_vida_base": 0.36,
	"jefe_vida_paso": 0.05,
	"jefe_vida_max": 0.75,
}


## Factores de dificultad para el nivel `nivel` (1 = inicial, ya letal; cada misión superada sube el nivel).
static func escalado(nivel: int) -> Dictionary:
	var n: float = float(maxi(1, nivel) - 1)
	return {
		"nivel": maxi(1, nivel),
		"vida_enemigo": minf(float(ESCALADO_LIMITES["vida_enemigo_max"]),
			float(ESCALADO_LIMITES["vida_enemigo_base"]) + float(ESCALADO_LIMITES["vida_enemigo_paso"]) * n),
		"dano_enemigo": minf(float(ESCALADO_LIMITES["dano_enemigo_max"]),
			float(ESCALADO_LIMITES["dano_enemigo_base"]) + float(ESCALADO_LIMITES["dano_enemigo_paso"]) * n),
		"velocidad_enemigo": minf(float(ESCALADO_LIMITES["vel_enemigo_max"]),
			float(ESCALADO_LIMITES["vel_enemigo_base"]) + float(ESCALADO_LIMITES["vel_enemigo_paso"]) * n),
		"cadencia_enemigo": minf(float(ESCALADO_LIMITES["cad_enemigo_max"]),
			float(ESCALADO_LIMITES["cad_enemigo_base"]) + float(ESCALADO_LIMITES["cad_enemigo_paso"]) * n),
		"cantidad_factor": minf(float(ESCALADO_LIMITES["cant_max"]),
			float(ESCALADO_LIMITES["cant_base"]) + float(ESCALADO_LIMITES["cant_paso"]) * n),
		"vida_jugador": maxf(float(ESCALADO_LIMITES["vida_jugador_min"]),
			float(ESCALADO_LIMITES["vida_jugador_base"]) - float(ESCALADO_LIMITES["vida_jugador_paso"]) * n),
		"escudo_jugador": maxf(float(ESCALADO_LIMITES["escudo_jugador_min"]),
			float(ESCALADO_LIMITES["escudo_jugador_base"]) - float(ESCALADO_LIMITES["escudo_jugador_paso"]) * n),
		"escudo_espera_factor": minf(float(ESCALADO_LIMITES["espera_escudo_max"]),
			float(ESCALADO_LIMITES["espera_escudo_base"]) + float(ESCALADO_LIMITES["espera_escudo_paso"]) * n),
		"jefe_vida_factor": clampf(
			float(ESCALADO_LIMITES["jefe_vida_base"]) + float(ESCALADO_LIMITES["jefe_vida_paso"]) * n,
			float(ESCALADO_LIMITES["jefe_vida_base"]), float(ESCALADO_LIMITES["jefe_vida_max"])),
	}


## Genera un reto corto y determinista a partir de nivel, índice de reto y RNG.
static func generar_mision(nivel: int, indice_reto: int, rng: RandomNumberGenerator) -> Dictionary:
	var n_nivel: int = maxi(1, nivel)
	var n: int = n_nivel - 1
	var tipo: StringName = TIPOS_MISION[posmod(indice_reto, TIPOS_MISION.size())]
	var mundo: StringName = MUNDOS[posmod(indice_reto + rng.randi_range(0, MUNDOS.size() - 1), MUNDOS.size())]
	var semilla: int = maxi(1, int(rng.randi() & 0x7FFFFFFF))
	var esc: Dictionary = escalado(n_nivel)
	var ficha: Dictionary = {
		"tipo": tipo,
		"mundo": mundo,
		"nivel": n_nivel,
		"indice_reto": indice_reto,
		"semilla": semilla,
		"escalado": esc,
	}
	var p: Dictionary = PARAMETROS_MISION[tipo] as Dictionary
	match tipo:
		&"sobrevivir":
			ficha["tiempo_limite"] = minf(float(p["tiempo_max"]), float(p["tiempo_base"]) + float(p["tiempo_por_nivel"]) * float(n))
			ficha["intervalo_oleada"] = maxf(float(p["intervalo_min"]), float(p["intervalo_base"]) - float(p["intervalo_paso"]) * float(n))
			ficha["bono_base"] = int(p["bono_base"])
		&"destruir":
			ficha["meta"] = mini(int(p["meta_max"]), int(p["meta_base"]) + n)
			ficha["tiempo_limite"] = clampf(float(p["tiempo_base"]) + float(p["tiempo_por_nivel"]) * float(n),
				float(p["tiempo_min"]), float(p["tiempo_max"]))
			ficha["intervalo_oleada"] = float(p["intervalo_refuerzo"])
			ficha["min_vivos"] = int(p["min_vivos"])
			ficha["bono_base"] = int(p["bono_base"])
		&"punto":
			ficha["distancia"] = clampf(float(p["distancia_base"]) + float(p["distancia_por_nivel"]) * float(n),
				float(p["distancia_min"]), float(p["distancia_max"]))
			ficha["radio_meta"] = float(p["radio_meta"])
			ficha["tiempo_limite"] = maxf(float(p["tiempo_min"]), float(p["tiempo_base"]) - float(p["tiempo_paso"]) * float(n))
			ficha["bono_base"] = int(p["bono_base"])
		&"jefe":
			ficha["jefe_id"] = JEFES[posmod(int(floorf(float(indice_reto) / float(TIPOS_MISION.size()))), JEFES.size())]
			ficha["tiempo_limite"] = clampf(float(p["tiempo_base"]) + float(p["tiempo_por_nivel"]) * float(n),
				float(p["tiempo_min"]), float(p["tiempo_max"]))
			ficha["bono_base"] = int(p["bono_base"])
	return ficha


## Entorno del mundo elegido para la arena del modo Relevo.
static func entorno_mundo(mundo_id: StringName) -> Dictionary:
	var base: Dictionary
	match mundo_id:
		&"m1":
			base = DatosMisionM1.ENTORNO.duplicate(true)
		&"m2":
			base = DatosMisionM2.ENTORNO.duplicate(true)
		&"m4":
			base = DatosMisionM4.ENTORNO.duplicate(true)
		&"m5":
			base = DatosMisionM5.ENTORNO.duplicate(true)
		&"m6":
			base = DatosMisionM6.ENTORNO.duplicate(true)
		_:
			base = DatosMisionM3.ENTORNO.duplicate(true)
	base["luz_sombras"] = true
	return base


## Definición de arena única (sin historia, fin controlado por ModoRelevo).
static func definicion_mision(mundo_id: StringName = &"m3") -> Dictionary:
	var arena: Dictionary = {
		"tipo": &"arena",
		"nombre": "MENU_RELEVO",
		"distancia_entrada": 360.0,
		"forma": &"esfera",
		"radio": ARENA_RADIO,
		"aviso_limite": 0.85,
		"limite_duro": 1.35,
		"asteroides": ARENA_ASTEROIDES,
		"radio_asteroide": Vector2(7.0, 22.0),
		"hueco_centro": ARENA_HUECO,
		"mundo": &"",
		"rocas_fuera": 1.15,
		"fin": &"externo",
		"oleadas": [],
	}
	return {
		"id": MODO,
		"nombre": "MENU_RELEVO",
		"entorno": entorno_mundo(mundo_id),
		"tiempo_max_bot": 180.0,
		"tramos": [arena],
	}


## Grupos enemigos de una oleada según el nivel y tipo de misión.
static func grupos_oleada(nivel: int, tipo_mision: StringName, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var grupos: Array[Dictionary] = []
	var factor: float = float(escalado(nivel)["cantidad_factor"])
	if tipo_mision == &"punto":
		var n_cazas: int = clampi(roundi(3.0 * factor), 2, 7)
		var n_kami: int = clampi(roundi(2.0 * factor), 1, 5)
		grupos.append({"tipo": &"caza", "cantidad": n_cazas})
		grupos.append({"tipo": &"kamikaze", "cantidad": n_kami})
		if nivel >= 2:
			grupos.append({"tipo": &"interceptor", "cantidad": mini(3, 1 + int(nivel / 2))})
		if nivel >= 4:
			grupos.append({"tipo": &"espectro", "cantidad": 1})
		return grupos
	if tipo_mision == &"jefe":
		if nivel >= 3:
			grupos.append({"tipo": &"caza", "cantidad": mini(4, 1 + int((nivel - 2) / 2))})
		if nivel >= 5:
			grupos.append({"tipo": &"kamikaze", "cantidad": 2})
		return grupos
	var cazas: int = clampi(roundi(3.0 * factor), 3, 8)
	grupos.append({"tipo": &"caza", "cantidad": cazas})
	var kamis: int = clampi(roundi(2.0 * factor), 1, 5)
	grupos.append({"tipo": &"kamikaze", "cantidad": kamis})
	if nivel >= 2:
		var medios: Array[StringName] = [&"interceptor", &"divisor", &"minador", &"portador", &"bloqueador"]
		var m_tipo: StringName = medios[rng.randi_range(0, medios.size() - 1)]
		grupos.append({"tipo": m_tipo, "cantidad": mini(3, 1 + int(nivel / 2))})
	if nivel >= 3:
		var pesados: Array[StringName] = [&"espectro", &"francotirador", &"ariete", &"canonera"]
		var p_tipo: StringName = pesados[rng.randi_range(0, pesados.size() - 1)]
		grupos.append({"tipo": p_tipo, "cantidad": mini(3, 1 + int((nivel - 2) / 2))})
	if nivel >= 4:
		grupos.append({"tipo": &"enjambre", "cantidad": mini(7, 4 + nivel)})
	return grupos


static func clave_tipo_mision(tipo: StringName) -> String:
	match tipo:
		&"sobrevivir":
			return "RELEVO_TIPO_SOBREVIVIR"
		&"destruir":
			return "RELEVO_TIPO_DESTRUIR"
		&"punto":
			return "RELEVO_TIPO_PUNTO"
		&"jefe":
			return "RELEVO_TIPO_JEFE"
	return "RELEVO_TIPO_SOBREVIVIR"


static func clave_entrada(modo: StringName) -> String:
	match modo:
		ENTRADA_DOS_MANDOS:
			return "RELEVO_ENTRADA_DOS_MANDOS"
		ENTRADA_TECLADO:
			return "RELEVO_ENTRADA_TECLADO"
		_:
			return "RELEVO_ENTRADA_COMPARTIDO"
