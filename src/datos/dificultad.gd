class_name DatosDificultad
extends RefCounted
## Multiplicadores por dificultad (GDD §9). `curacion_tramo` = fracción del casco que se cura al empezar cada tramo;
## `creditos` multiplica el pago base y el bono por puntaje. Pesadilla se desbloquea al completar M6 en Difícil.
## `misil_vel_factor` / `misil_giro_factor` escalan TODOS los misiles enemigos (torreta, Espectro y persecución): en
## Normal valen 1,0 para no cambiar el balance de las misiones; la lentitud del misil de persecución en Normal ya está
## en sus datos (DatosEnemigos: sale lento y acelera). `bengala_enemiga_prob` en Normal 0,30 → 0,15 (B-029): los cazas
## que esquivan o despistan tus misiles alargaban las zonas de m6 (bot, 20 semillas: 115 → 106 muertes, 58 → 43 por misil).

## v1.3 colisiones y daño localizado (ver DatosColisiones y DatosDanoZonas): `choque_dano` multiplica el daño de los golpes
## frontales; `choque_tope` es la fracción máxima de (casco + escudo) máximos que un solo choque puede quitar;
## `choque_letal` permite que un choque mate a una nave sana (solo Pesadilla: el caso extremo); `choque_aturdimiento`
## alarga el aturdimiento; `dano_zonas` acelera el daño de las zonas y `reparacion_tramo` es la fracción de ese daño que
## se arregla al empezar cada tramo.

## v1.4: FÁCIL (más perdón: enemigos más blandos y lentos, más naves por misión en DatosVidas; paga y puntúa menos).
const ORDEN: Array[StringName] = [&"facil", &"normal", &"dificil", &"pesadilla"]

const NIVELES: Dictionary = {
	&"facil": {"vida": 0.85, "dano": 0.7, "velocidad_bala": 0.9, "cadencia": 0.85, "espera_escudo": 0.8, "puntaje": 0.8,
		"creditos": 0.8, "curacion_tramo": 0.5, "nombre": "DIF_FACIL",
		"perseguidores_max": 1, "misiles_enemigos_max": 1, "fijacion_enemiga_factor": 1.5,
		"misil_vel_factor": 0.9, "misil_giro_factor": 0.9, "bengala_enemiga_prob": 0.05,
		"choque_dano": 0.75, "choque_tope": 0.25, "choque_letal": false, "choque_aturdimiento": 0.8,
		"dano_zonas": 0.7, "reparacion_tramo": 0.75},
	&"normal": {"vida": 1.0, "dano": 1.0, "velocidad_bala": 1.0, "cadencia": 1.0, "espera_escudo": 1.0, "puntaje": 1.0,
		"creditos": 1.0, "curacion_tramo": 0.35, "nombre": "DIF_NORMAL",
		"perseguidores_max": 1, "misiles_enemigos_max": 2, "fijacion_enemiga_factor": 1.25,
		"misil_vel_factor": 1.0, "misil_giro_factor": 1.0, "bengala_enemiga_prob": 0.15,
		"choque_dano": 1.0, "choque_tope": 0.35, "choque_letal": false, "choque_aturdimiento": 1.0,
		"dano_zonas": 1.0, "reparacion_tramo": 0.5},
	&"dificil": {"vida": 1.35, "dano": 1.45, "velocidad_bala": 1.18, "cadencia": 1.2, "espera_escudo": 1.2, "puntaje": 1.25,
		"creditos": 1.35, "curacion_tramo": 0.15, "nombre": "DIF_DIFICIL",
		"perseguidores_max": 2, "misiles_enemigos_max": 3, "fijacion_enemiga_factor": 0.95,
		"misil_vel_factor": 1.05, "misil_giro_factor": 1.05, "bengala_enemiga_prob": 0.55,
		"choque_dano": 1.25, "choque_tope": 0.5, "choque_letal": false, "choque_aturdimiento": 1.15,
		"dano_zonas": 1.25, "reparacion_tramo": 0.25},
	&"pesadilla": {"vida": 1.75, "dano": 2.0, "velocidad_bala": 1.32, "cadencia": 1.35, "espera_escudo": 1.45, "puntaje": 1.6,
		"creditos": 1.75, "curacion_tramo": 0.0, "nombre": "DIF_PESADILLA",
		"perseguidores_max": 3, "misiles_enemigos_max": 4, "fijacion_enemiga_factor": 0.72,
		"misil_vel_factor": 1.20, "misil_giro_factor": 1.20, "bengala_enemiga_prob": 0.80,
		"choque_dano": 1.5, "choque_tope": 0.7, "choque_letal": true, "choque_aturdimiento": 1.3,
		"dano_zonas": 1.5, "reparacion_tramo": 0.0},
}

## Condición de desbloqueo: {} = desde el inicio; {"mision": id, "dificultad": d} = completar esa misión en esa dificultad.
const DESBLOQUEO: Dictionary = {
	&"facil": {},
	&"normal": {},
	&"dificil": {},
	&"pesadilla": {"mision": "m6", "dificultad": "dificil"},
}


static var _completos: Dictionary = {}


## Ficha de la dificultad. Una clave que le falte a un nivel (p. ej. una nueva que solo se añadió a los demás) vale lo
## que en Normal: ninguna dificultad se queda sin un número.
static func nivel(id: StringName) -> Dictionary:
	if not NIVELES.has(id):
		id = &"normal"
	if not _completos.has(id):
		var ficha: Dictionary = (NIVELES[&"normal"] as Dictionary).duplicate()
		ficha.merge(NIVELES[id] as Dictionary, true)
		_completos[id] = ficha
	return _completos[id]
