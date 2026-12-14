class_name DatosMisionPrueba
extends RefCounted
## Escena de prueba de la fase 1: tramo de raíl (~60 s) por un campo de asteroides que desemboca en una arena libre
## donde las oleadas siguen al despejar la anterior. Formato común de misión: ver datos/misiones/m1.gd.

const SEMILLA_MUNDO: int = 7

## Límite de tiempo del bot por partida (s de juego).
const BOT_TIEMPO_MAX: float = 420.0

const ENTORNO: Dictionary = {
	"cielo_arriba": Color(0.07, 0.08, 0.12),
	"cielo_horizonte": Color(0.22, 0.24, 0.3),
	"suelo": Color(0.03, 0.03, 0.05),
	"luz_color": Color(1.0, 0.96, 0.9),
	"luz_energia": 1.6,
	"luz_rotacion": Vector3(-35.0, 140.0, 0.0),
	"niebla_color": Color(0.3, 0.32, 0.38),
	"niebla_densidad": 0.0012,
	"glow_intensidad": 0.9,
}

const RAIL: Dictionary = {
	"tipo": &"rail",
	"nombre": "HUD_TRAMO_RAIL",
	# Puntos del camino (m, locales a la entrada del tramo). Tangentes tipo Catmull-Rom. Largo ~2950 m = ~60 s a 48 m/s.
	"puntos": [Vector3(0, 0, 0), Vector3(0, 0, -450), Vector3(120, 22, -950), Vector3(105, 40, -1500),
		Vector3(-95, 8, -2050), Vector3(-80, -18, -2550), Vector3(0, 0, -2900)],
	# Carril (GDD §2.2): 48 m/s; el turbo lo sube a 82 (x1,708) y el freno lo baja a 24 (x0,5).
	"velocidad": 48.0,
	"factor_turbo": 1.708,
	"factor_freno": 0.5,
	# Asteroides: fuera del corredor (decorado con colisión) y dentro (obstáculos a esquivar).
	"asteroides_fuera": 170,
	"asteroides_dentro": 26,
	"radio_fuera": Vector2(8.0, 30.0),
	"radio_dentro": Vector2(2.5, 5.0),
	"distancia_fuera": Vector2(45.0, 160.0),
	"inicio_obstaculos": 220.0,
	# Oleadas por distancia recorrida: aparecen `adelanto` m por delante del carril.
	"adelanto": 300.0,
	"oleadas": [
		{"d": 120.0, "grupos": [{"tipo": &"caza", "cantidad": 3}]},
		{"d": 500.0, "grupos": [{"tipo": &"torreta", "cantidad": 2}]},
		{"d": 800.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 3}]},
		{"d": 1100.0, "grupos": [{"tipo": &"caza", "cantidad": 4}]},
		{"d": 1450.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}]},
		{"d": 1750.0, "grupos": [{"tipo": &"caza", "cantidad": 3}]},
		{"d": 2050.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 4}]},
		{"d": 2350.0, "grupos": [{"tipo": &"caza", "cantidad": 5}]},
	],
	# Los enemigos del raíl que se quedan atrás más de esto se retiran (no cuentan como derribo).
	"retirar_atras": 140.0,
}

const ARENA: Dictionary = {
	"tipo": &"arena",
	"nombre": "HUD_TRAMO_ARENA",
	# B-002: la entrada (y el punto de reaparición) queda dentro del radio de aviso (230 < 300 × 0,85).
	"distancia_entrada": 230.0,
	"forma": &"esfera",
	"radio": 300.0,
	"aviso_limite": 0.85,
	"limite_duro": 1.35,
	"asteroides": 110,
	"radio_asteroide": Vector2(6.0, 26.0),
	"hueco_centro": 70.0,
	# Las rocas pueden quedar algo fuera del radio (decorado del borde).
	"rocas_fuera": 1.25,
	# Termina al lanzar todas las oleadas y no quedar enemigos.
	"fin": &"oleadas",
	"oleadas": [
		{"cuando": &"inicio", "retraso": 1.5, "grupos": [{"tipo": &"caza", "cantidad": 4}]},
		{"cuando": &"despejada", "retraso": 2.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}, {"tipo": &"kamikaze", "cantidad": 4}]},
		{"cuando": &"despejada", "retraso": 2.0, "grupos": [{"tipo": &"caza", "cantidad": 6}, {"tipo": &"kamikaze", "cantidad": 2}]},
		# v1.2 · Arena de pruebas con enemigos nuevos (paquete P): una Hidra y un Bloqueador.
		{"cuando": &"despejada", "retraso": 2.0, "grupos": [{"tipo": &"divisor", "cantidad": 1}, {"tipo": &"bloqueador", "cantidad": 1}]},
	],
}

const DEFINICION: Dictionary = {
	"id": &"prueba",
	"nombre": "MISION_PRUEBA",
	"entorno": ENTORNO,
	"tiempo_max_bot": BOT_TIEMPO_MAX,
	"tramos": [RAIL, ARENA],
}
