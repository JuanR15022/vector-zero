class_name DatosArmas
extends RefCounted
## Armas del jugador y proyectiles (GDD §3). Daño en puntos, cadencia en disparos/s, velocidades en m/s.
## El daño y la cadencia del láser base dependen de la nave (datos/naves.gd).

const LASER: Dictionary = {
	"velocidad": 240.0,
	"alcance": 260.0,
	# Láser gemelo: dos haces a la vez separados en x.
	"separacion": 1.1,
	# Asistencia de puntería suave (GDD: "autoasistido suave"): si un enemigo está dentro de este cono (rad)
	# y alcance, el disparo se curva hacia su punto de intercepción.
	"asistencia_cono": 0.07,
	"asistencia_alcance": 280.0,
}

## Escalones temporales del láser (GDD §3.1-3.2): 0 base, 1 reforzado (recogible A), 2 hiperplasma triple (recogible B).
## `dano` multiplica el daño por haz de la nave (Albatros: 14 -> 18 -> 15,5), `haces` paralelos por disparo, `ancho` =
## separación extra entre haces (m), `velocidad`/`alcance` del proyectil. Baja 1 escalón si el daño llega al casco y,
## pasado `duracion` s (0 = sin límite), vuelve a base. `hud` = clave tr del indicador (BASE / REF / HIPER).
const LASER_NIVELES: Array[Dictionary] = [
	{"dano": 1.0, "haces": 2, "ancho": 0.0, "velocidad": 240.0, "alcance": 260.0, "duracion": 0.0, "hud": "HUD_LASER_BASE"},
	{"dano": 1.2857, "haces": 2, "ancho": 0.25, "velocidad": 250.0, "alcance": 275.0, "duracion": 60.0, "hud": "HUD_LASER_REF"},
	{"dano": 1.1071, "haces": 3, "ancho": 0.5, "velocidad": 260.0, "alcance": 290.0, "duracion": 45.0, "hud": "HUD_LASER_HIPER"},
]

## Bomba de Pulso EMP (GDD §3.1): cargas por nave (`emp_max`), sale a 95 m/s y estalla al llegar a `alcance` m, al
## pasar junto a un enemigo o al pulsar otra vez; daña en `radio`, borra las balas enemigas del radio y aturde torretas.
const EMP: Dictionary = {
	"iniciales": 1,
	"enfriamiento": 4.0,
	"velocidad": 95.0,
	"alcance": 90.0,
	"proximidad": 8.0,
	"radio": 38.0,
	"dano": 160.0,
	"dano_jefe": 90.0,
	"aturdir": 2.5,
	"aturde": [&"torreta", &"torreta_fragata", &"canonera"],
}

const MISIL: Dictionary = {
	# GDD: 55 de impacto + 25 de área (r = 9 m), 155 m/s, giro 210°/s, recarga 1,6 s por misil.
	"dano": 55.0,
	"dano_area": 25.0,
	"radio_explosion": 9.0,
	"velocidad": 110.0,
	"velocidad_max": 155.0,
	"aceleracion": 150.0,
	"giro": 3.6651914,
	"vida": 4.0,
	"proximidad": 4.0,
	"recarga": 1.6,
	"maximo_vivos": 24,
	"salida_entre": 0.06,
}

const FIJACION: Dictionary = {
	# GDD: fija 1 blanco cada 0,20 s. Cono de pantalla y alcance no fijados por el GDD.
	"cono": 0.22,
	"alcance": 420.0,
	"intervalo": 0.20,
	# Fijación sostenida en cono frontal / cola (fase 10).
	"cono_cola": 0.26,
	"alcance_cola": 340.0,
	"tiempo_cola": 1.15,
	"bonus_cola": 1.35,
}

## Bengalas / contramedidas del jugador (fase 10).
const CONTRAMEDIDAS: Dictionary = {
	"cargas_max": 4,
	"recarga": 5.5,
	"enfriamiento": 0.9,
	"rafaga": 4,
	"vida_senuelo": 3.2,
	"velocidad_salida": 22.0,
	"freno_aire": 1.8,
	"radio_atraccion": 140.0,
	"cono_senuelo": 1.15,
}

## Parámetros de esquiva de misiles con habilidad (fase 10).
const ESQUIVA_MISIL: Dictionary = {
	"inercia_giro": 5.5,
	"ventana_distancia": 55.0,
	"ventana_tiempo": 0.85,
	# Giro brusco en libre: ~90 % del giro máximo de la nave base (1,66 rad/s); volar normal no basta.
	"giro_brusco_min": 1.5,
	# Raíl: velocidad lateral alta Y cambio de rumbo (diferencia con la lateral filtrada a ~0,35 s).
	"rail_brusco_min": 26.0,
	"rail_cambio_min": 14.0,
	"rail_cambio_tau": 0.35,
	"turbo_perp_dot_max": 0.55,
	"vida_perdido": 0.85,
	"distancia_silbido": 26.0,
}

const POOL: Dictionary = {
	# GDD §13.1: 240 láseres en total.
	"capacidad_jugador": 120,
	"capacidad_enemigos": 120,
	"vida_enemiga": 2.2,
}
