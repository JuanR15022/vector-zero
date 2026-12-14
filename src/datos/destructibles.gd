class_name DatosDestructibles
extends RefCounted
## v1.2 · Obstáculos destructibles: rocas flotantes, asteroides chicos, restos y estructuras débiles que se rompen a tiros
## (y con misiles o explosiones) para abrir paso en línea recta. Los pone el generador de mundo (GeneradorMundo) con su
## propio azar (no toca Juego.rng ni la geometría de siempre) y los dibuja/maneja CampoAsteroides (Destructible).
## Nunca están en la ruta obligatoria: el corredor del raíl, las rutas del bot, los blancos, Núcleos, rescate y portal
## quedan libres de ellos igual que de cualquier pieza. Se reconocen de lejos por el material agrietado con brillo que
## late (shader mundo_destructible) y por su color de grieta propio de cada mundo.

## Misiones sin destructibles (la pista de persecución mide el pilotaje contra el terreno; la escena de prueba es mínima).
const EXCLUIDAS: Array[StringName] = [&"persecucion", &"prueba"]

# --- Cuántos hay -------------------------------------------------------------------------------------------------
## Fracción de las rocas pequeñas del mundo (las que ya pone el generador y las sueltas de la zona) que se pueden romper.
const FRACCION_ROCAS: float = 0.15
## Solo se rompen las rocas con radio dentro de este rango (m): las grandes son macizos y siguen siendo terreno.
const RADIO_MIN_ROCA: float = 4.0
const RADIO_MAX_ROCA: float = 15.0
## Destructibles extra por zona abierta (flotando en espacio libre) y probabilidad por paso del raíl (PASO_RAIL = 36 m)
## de que haya uno al lado del camino (solo en tramos abiertos y troncos; nunca en grietas, túneles ni paredes).
const EXTRAS_ZONA: int = 10
const PROBABILIDAD_RAIL: float = 0.09
## Distancia lateral al eje del raíl (m), altura y holgura a lo largo (m) de los del raíl: fuera del corredor y de la banda
## de torretas (el generador además descarta lo que lo invada).
const RAIL_X: Vector2 = Vector2(70.0, 190.0)
const RAIL_Y: float = 70.0
const RAIL_Z: float = 14.0
## Probabilidad de que un pasaje estrecho cerrado (túnel, arco, desfiladero) lleve un tapón agrietado en una boca.
const PROBABILIDAD_TAPON: float = 0.6
const TAPON_GROSOR: float = 9.0
const TAPON_FORMAS: Array[StringName] = [&"tunel", &"arco", &"desfiladero"]
## Tope por misión (nodos): primero los tapones, luego los extra y al final las rocas que se convierten.
const MAX_POR_MISION: int = 100

# --- Resistencia, puntaje y escombros ------------------------------------------------------------------------------
## Vida = VIDA_BASE + VIDA_POR_METRO × radio (o medio lado mayor). El láser base hace ~14 por haz y el misil 55.
const VIDA_BASE: float = 26.0
const VIDA_POR_METRO: float = 6.5
const VIDA_TAPON: float = 140.0
## Puntos (sin combo) al romperlo con un disparo del jugador, y la flotante que se ve.
const PUNTOS: int = 25
const PUNTOS_TAPON: int = 60
## Fragmentos al romperse = clamp(radio × FRAGMENTOS_POR_METRO, MIN, MAX); al agrietarse (cada cuarto de vida) salen CHISPAS_TRAMO.
const FRAGMENTOS_POR_METRO: float = 0.9
const FRAGMENTOS_MIN: int = 5
const FRAGMENTOS_MAX_POR_ROCA: int = 12
const FRAGMENTOS_GRIETA: int = 2
const FRAGMENTOS_RAPIDEZ: float = 26.0
const FRAGMENTOS_DURACION: float = 2.6
const FRAGMENTOS_ARRASTRE: float = 0.55
## Tope de fragmentos vivos a la vez por preset gráfico (se reciclan los más viejos) y su tamaño relativo al radio.
const FRAGMENTOS_MAX: Dictionary = {&"bajo": 48, &"medio": 96, &"alto": 160}
const FRAGMENTO_TAMANO: Vector2 = Vector2(0.14, 0.32)
## v1.3 M: brillo (energía de emisión) del color de grieta en los trozos y cuánto se oscurece su color respecto a la roca.
const FRAGMENTO_BRILLO: float = 0.15
const FRAGMENTO_OSCURECER: float = 0.5
## Escombros que dañan: alcance (m) = ESCOMBROS_ALCANCE_BASE + radio × ESCOMBROS_ALCANCE_RADIO; daño a quien está pegado
## (baja con la distancia hasta el ESCOMBROS_DANO_MIN de la fracción del borde); llegan a ESCOMBROS_VELOCIDAD m/s.
const ESCOMBROS_ALCANCE_BASE: float = 14.0
const ESCOMBROS_ALCANCE_RADIO: float = 1.4
const ESCOMBROS_DANO: float = 34.0
const ESCOMBROS_DANO_MIN: float = 0.35
const ESCOMBROS_VELOCIDAD: float = 38.0
const ESCOMBROS_MAX_PENDIENTES: int = 24
## Al jugador solo le cae algo si está encima: dentro de (radio + ESCOMBROS_JUGADOR_MARGEN) m y solo si lo rompió él.
const ESCOMBROS_JUGADOR_MARGEN: float = 7.0
const ESCOMBROS_JUGADOR_DANO: float = 6.0
## Los destructibles vecinos reciben esta fracción del daño de escombros (reacción en cadena corta).
const ESCOMBROS_CADENA: float = 0.4
## Daño de una explosión grande (Explosiones.crear) a los destructibles: tamaño de la explosión × este factor, hasta
## radio = tamaño × ALCANCE. Solo cuentan las de tamaño >= EXPLOSION_MIN (los misiles ya golpean directo).
const EXPLOSION_FACTOR: float = 7.0
const EXPLOSION_ALCANCE: float = 1.4
const EXPLOSION_MIN: float = 6.0
## Radio mínimo (m) con el que un misil del jugador daña en área a los destructibles al detonar.
const MISIL_RADIO_MIN: float = 7.0

# --- Bot de QA ------------------------------------------------------------------------------------------------------
## El bot rompe a tiros lo que le tapa el camino recto hacia su destino si lo alcanza a romper antes de llegar: daño por
## segundo que cuenta (conservador), segundos extra para apuntar, cono (rad) entre su rumbo y el destino y alcance de tiro (m).
const BOT_DPS: float = 80.0
const BOT_APUNTAR: float = 0.45
const BOT_CONO: float = 0.45
const BOT_ALCANCE_TIRO: float = 200.0

# --- Aspecto por mundo --------------------------------------------------------------------------------------------
## Cada mundo: formas de los extra (malla, material, "esfera" o "caja", tamaño), malla de los fragmentos y color de grieta
## (HDR: late). El material base es el del propio mundo, así el destructible parece del mundo pero agrietado.
const ESTILO: Dictionary = {
	&"asteroides": {"mallas": [&"roca_0", &"roca_1", &"roca_2"], "material": &"roca_ceniza", "forma": &"esfera", "tamano": Vector2(5.0, 13.0),
		"fragmento": &"roca_1", "grieta": Color(0.45, 0.9, 1.0), "gravedad": 0.0},
	&"canon": {"mallas": [&"bloque_0", &"bloque_1", &"bloque_2"], "material": &"arenisca_clara", "forma": &"caja", "tamano": Vector2(9.0, 20.0),
		"fragmento": &"bloque_1", "grieta": Color(0.4, 0.95, 1.0), "gravedad": 7.0},
	&"estacion": {"mallas": [&"caja"], "material": &"estacion_blanco", "forma": &"caja", "tamano": Vector2(7.0, 15.0),
		"fragmento": &"caja", "grieta": Color(1.0, 0.6, 0.15), "gravedad": 0.0},
	&"tormenta": {"mallas": [&"roca_0", &"roca_1", &"roca_2"], "material": &"isla_roca", "forma": &"esfera", "tamano": Vector2(6.0, 14.0),
		"fragmento": &"roca_2", "grieta": Color(1.0, 0.7, 0.2), "gravedad": 5.0},
	&"nodriza": {"mallas": [&"caja", &"bloque_2"], "material": &"torre_metal", "forma": &"caja", "tamano": Vector2(8.0, 16.0),
		"fragmento": &"bloque_2", "grieta": Color(0.4, 0.9, 1.0), "gravedad": 0.0},
	&"final": {"mallas": [&"octaedro"], "material": &"poliedro_negro", "forma": &"esfera", "tamano": Vector2(5.0, 11.0),
		"fragmento": &"octaedro", "grieta": Color(0.5, 0.95, 1.0), "gravedad": 0.0},
}
## Material del tapón de los pasajes (todos los mundos usan su propio material de masa más un bloque).
const MALLAS_TAPON: Array[StringName] = [&"bloque_0", &"bloque_1", &"bloque_2"]
## Latido de las grietas (periodo en s) y cuánto más brillan al límite de la rotura (0 = sin daño, 1 = a punto de romperse).
const LATIDO: float = 1.7
const BRILLO_DANO: float = 1.8


static func estilo(id_mundo: StringName) -> Dictionary:
	return ESTILO.get(id_mundo, {})


static func color_grieta(id_mundo: StringName) -> Color:
	return (estilo(id_mundo).get("grieta", Color(0.45, 0.9, 1.0)) as Color)


static func vida_de(tamano: float) -> float:
	return VIDA_BASE + VIDA_POR_METRO * tamano


static func activa_en(id_mision: StringName) -> bool:
	return not id_mision in EXCLUIDAS


static func fragmentos_max() -> int:
	var preset: StringName = Ajustes.preset()
	if preset == &"ultra":
		preset = &"alto"
	return int(FRAGMENTOS_MAX.get(preset, FRAGMENTOS_MAX[&"medio"]))
