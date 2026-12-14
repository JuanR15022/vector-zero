class_name DatosOvershoot
extends RefCounted
## v1.2 · OVERSHOOT ("frenar para que te pasen", como en Top Gun). Si un enemigo te sigue de cerca y frenas fuerte en el
## momento justo, se pasa por delante y queda en tu mira unos segundos. Funciona en raíl y en vuelo libre y es genérico:
## vale para cualquier enemigo con nivel de pilotaje (DatosPilotaje) o que pueda perseguir ("puede_perseguir"), también los
## tipos nuevos. Lógica: src/mision/overshoot.gd (detector, uno por misión) y src/enemigos/sobrepaso.gd (la pasada).
## Todo el balance vive aquí; los bonos de puntaje en DatosPuntaje (OVERSHOOT, OVERSHOOT_PERFECTO).

## Frecuencia (Hz) del barrido barato que busca al perseguidor más cercano (un recorrido de la lista de enemigos).
const HZ: float = 10.0
## Ventana (m detrás de la nave). Más lejos que VENTANA_MAX = frenaste pronto (no pasa nada); más cerca que VENTANA_MIN =
## tarde (ya lo tienes encima). Dentro de [PERFECTO_MIN, PERFECTO_MAX] el frenazo es perfecto (cámara lenta breve).
const VENTANA_MIN: float = 12.0
const VENTANA_MAX: float = 95.0
const PERFECTO_MIN: float = 20.0
const PERFECTO_MAX: float = 55.0
## Cono trasero: coseno mínimo entre (enemigo - nave) y la cola de la nave. Rumbo: coseno mínimo entre el movimiento del
## enemigo y el frente de la nave (te sigue, no se cruza). Velocidad mínima del enemigo para contar como perseguidor (m/s).
const CONO_DETRAS: float = 0.72
const RUMBO_MIN: float = 0.45
const VELOCIDAD_MIN: float = 15.0
## "Frenar fuerte": el freno tiene que mantenerse al menos esto (s) desde que se pisa; un toque más corto no cuenta.
const FRENO_SOSTENIDO: float = 0.15
## v1.4 (freno libre): un frenazo solo cuenta si la nave iba al menos a esta fracción de su velocidad de crucero al pisar el
## freno (bombear el freno ya casi parada, o desde el sobrevuelo, no engaña a nadie).
const FRENAZO_VELOCIDAD: float = 0.6
## Segundos que un enemigo no vuelve a reaccionar a otro frenazo tras un intento sobre él.
const REINTENTO: float = 4.0
## Nivel que se da a un enemigo que persigue pero no tiene nivel de pilotaje (tipos nuevos sin ficha).
const NIVEL_DEFECTO: StringName = &"medio"
## Probabilidad de que se pase por delante, por nivel (normal / con el frenazo perfecto). Los ases lo leen y frenan también.
const FICHAS: Dictionary = {
	&"novato": {"prob_pasa": 0.78, "prob_pasa_perfecto": 0.95},
	&"medio": {"prob_pasa": 0.40, "prob_pasa_perfecto": 0.62},
	&"as": {"prob_pasa": 0.06, "prob_pasa_perfecto": 0.14},
}
## La pasada: segundos en adelantarse, distancia por delante a la que queda (m), altura sobre la línea de mira (m), cuánto
## conserva de su desvío lateral (0 = justo en la mira), segundos que queda expuesto en la mira y deriva hacia delante
## mientras tanto (m/s, relativa a la nave). Al terminar vuelve a su IA normal.
const PASADA_T: float = 0.75
const PASADA_DELANTE: float = 34.0
const PASADA_ALTO: float = 2.5
const PASADA_LATERAL: float = 0.25
const EXPUESTO_T: float = 1.9
const EXPUESTO_DERIVA: float = 9.0
const EXPUESTO_VAIVEN: float = 1.2
## El que lee el frenazo frena también: se queda pegado a tu cola estos segundos (luego sigue su IA).
const LEIDO_T: float = 1.0
## Cámara lenta del frenazo perfecto (reutiliza la escala de tiempo del FOCO sin gastar su medidor): escala y segundos reales.
const LENTA_ESCALA: float = 0.45
const LENTA_T: float = 0.55
## Tutorial: el aviso "¡FRENA!" sale la primera vez que se abre la ventana (persistente en el guardado) y dura esto (s).
const TUTORIAL_T: float = 1.6
const TUTORIAL_CLAVE: String = "overshoot"

## Cola en el raíl (EnemigoCaza con "puede_perseguir"): un caza que quedó detrás del jugador se le pega a la cola con esta
## probabilidad (si no, lo vuelve a pensar a los `reintento` s) si está a menos de `entrada_max` m y al menos `detras_min` m
## por detrás del carril. Se queda a `distancia` m (`alto` m por encima), cierra a ganancia × lo que le falta (m/s, entre
## cierre_min y cierre_max sobre la velocidad del carril), dispara a menos de `disparo_max` m y lo deja a los
## `duracion_max` s. Tope: perseguidores_max de la dificultad. Emboscada: en cada grupo de 2 o más perseguidores que sale
## en el raíl, con `emboscada_prob` el primero aparece `emboscada_atras` m por detrás del carril (así hay colas que romper).
const COLA_RAIL: Dictionary = {"prob": 0.55, "reintento": 2.5, "entrada_max": 150.0, "detras_min": 10.0, "distancia": 32.0,
	"alto": 3.0, "ganancia": 0.7, "cierre_min": -10.0, "cierre_max": 20.0, "disparo_max": 70.0, "duracion_max": 7.0,
	"emboscada_prob": 0.4, "emboscada_atras": 105.0}

## Bot (src/bot/control_bot.gd): frena con el perseguidor dentro de la franja perfecta, mantiene el freno estos segundos y
## no lo vuelve a intentar hasta pasado BOT_ESPERA s. BOT_CADA: lo intenta una de cada N ventanas (para que sea "a veces").
const BOT_FRENO_T: float = 0.55
const BOT_ESPERA: float = 5.0
const BOT_CADA: int = 2

## Comprobación del bot (DirectorBot.veredicto_overshoot): con al menos `intentos_min` intentos por nivel, la fracción de
## intentos que acaba en overshoot debe quedar en estos márgenes (útil con novatos, a veces con medios, casi nunca con ases).
const QA: Dictionary = {"intentos_min": 4, "novato_min": 0.6, "medio_min": 0.15, "medio_max": 0.8, "as_max": 0.3}


static func ficha(nivel: StringName) -> Dictionary:
	return FICHAS.get(nivel, FICHAS[NIVEL_DEFECTO])
