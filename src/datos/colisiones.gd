class_name DatosColisiones
extends RefCounted
## Colisiones con lógica de la nave (v1.3): la respuesta depende del ÁNGULO y la VELOCIDAD del choque.
##   roce rasante  (cos < ROCE_COS): raspa y desvía a lo largo de la pared, chispas y una sacudida leve.
##   golpe medio   (entre medias): rebote y pérdida de velocidad como hasta ahora (datos de la nave: rebote, choque_velocidad).
##   golpe frontal (cos >= FRONTAL_COS y velocidad contra la pared >= FRONTAL_VN_MIN): casi se detiene, rebota, daño grande
##                 y aturdimiento breve (controles al 30 %, sin turbo ni barrel; disparar sí se puede).
## `cos` = |velocidad · normal| / |velocidad| (0 = paralelo a la pared, 1 = de frente). El daño nunca mata de un golpe a una
## nave sana salvo que la dificultad lo permita (DatosDificultad `choque_letal`): ver `SANA`.
## Los multiplicadores por dificultad (`choque_dano`, `choque_tope`, `choque_letal`, `choque_aturdimiento`) viven en
## DatosDificultad. Los daños de roce/medio parten de `dano_raspado` de la nave (DatosNaves).

const ROCE_COS: float = 0.38
const FRONTAL_COS: float = 0.72
## Velocidad (m/s) contra la pared a partir de la cual un golpe de frente es "fuerte".
const FRONTAL_VN_MIN: float = 30.0

const CLASES: Dictionary = {
	# dano_factor: multiplica `dano_raspado`. velocidad: fracción que queda (-1 = `choque_velocidad` de la nave).
	# rebote: -1 = `rebote` de la nave. trauma: sacudida de cámara. chispas: cantidad.
	&"roce": {"dano_factor": 1.0, "velocidad": 0.88, "rebote": 0.5, "trauma": 0.12, "aturdir": 0.0, "chispas": 8},
	&"medio": {"dano_factor": 1.5, "velocidad": -1.0, "rebote": -1.0, "trauma": 0.32, "aturdir": 0.0, "chispas": 14},
	# dano = dano_base + dano_por_ms * (velocidad contra la pared - FRONTAL_VN_MIN), antes del multiplicador de dificultad.
	&"frontal": {"dano_base": 14.0, "dano_por_ms": 0.55, "velocidad": 0.2, "rebote": 0.7, "trauma": 0.65, "aturdir": 0.5,
		"chispas": 26},
}

## Separación (m) que se aleja la nave de la pared tras un golpe medio o frontal (no queda pegada ni encajada).
const SEPARACION: float = 0.18
## Espera (s) entre dos golpes frontales que hacen daño.
const FRONTAL_ESPERA: float = 0.8
## Aturdimiento: factor de los ejes mientras dura.
const ATURDIDO_CONTROL: float = 0.3
## En raíl el daño frontal vale este factor (el corredor ya avanza solo) y la nave retrocede `RAIL_RETROCESO` m.
const RAIL_DANO_FACTOR: float = 0.7
const RAIL_RETROCESO: float = 3.0
## Si la nave tiene más de esta fracción de (casco + escudo) máximos, un choque no la deja por debajo de 1 de casco
## (salvo dificultad con `choque_letal`): un golpe fuerte no acaba la partida de un solo toque.
const SANA: float = 0.3

## v1.3 M (pasada con ventana): las rocas se ven como se chocan. Su colisión es la envolvente convexa de su malla (antes
## una esfera de radio r: la nave chocaba contra el aire en las hendiduras y atravesaba los salientes) y su malla nunca
## sobresale más de ROCA_VISUAL_MAX * r del centro (la lógica del mundo —apariciones, corredor del raíl— reparte esferas de
## radio r). Mallas con colisión fiel: las que empiezan por estos prefijos.
const ROCA_VISUAL_MAX: float = 1.2
const MALLAS_FIELES: Array[String] = ["roca_", "bloque_", "octaedro"]

## Golpe frontal y medio en vuelo libre (v1.3 M): en vez de girar la nave en el acto hacia fuera (se veía como un salto de
## 180°), el morro se desvía como mucho GIRO_MAX_* rad y la nave sale despedida hacia atrás con un empuje que se apaga
## solo: velocidad contra la pared * REBOTE_EMPUJE, frenada por REBOTE_FRENADA (1/s).
const GIRO_MAX_FRONTAL: float = 0.9
const GIRO_MAX_MEDIO: float = 0.9
const REBOTE_EMPUJE: float = 0.7
const REBOTE_FRENADA: float = 3.0
## Mientras dura el aturdimiento de un golpe frontal el motor no pasa de esta fracción de la velocidad de crucero (si no,
## con 150 m/s² de aceleración volvía a meter el morro contra la pared en 0,3 s y la nave quedaba pegada, raspando).
const ATURDIDO_VELOCIDAD: float = 0.4

## v1.5 · Casco sólido de los jefes (Jefe._crear_casco): mallas del modelo con menos caras que esto no cuentan (la llama del
## motor); iteraciones de separación por tick cuando el jefe se echa encima; espera (s) entre sacudidas de ese empuje.
const CASCO_JEFE_CARAS_MIN: int = 200
const CASCO_JEFE_ITERACIONES: int = 3
const CASCO_JEFE_ESPERA: float = 0.25

## Atasco: contacto continuo durante TRABADO_T s -> se libera sola alejándose de la pared.
const TRABADO_T: float = 0.45
const LIBERAR_DISTANCIA: float = 1.3
## Velocidad mínima tras liberarse (fracción de la de crucero) y aturdimiento corto.
const LIBERAR_VELOCIDAD: float = 0.5
const LIBERAR_ATURDIR: float = 0.2

## Detalles de realismo (v1.3). Todo visual o de sensación; el manejo no cambia.
const REALISMO: Dictionary = {
	# Derrape visual al girar fuerte: el modelo (no la trayectoria ni los disparos) gira un poco más hacia dentro del giro.
	"derrape_ganancia": 0.045, "derrape_max": 0.07, "derrape_respuesta": 7.0,
	# Estela de vapor en las puntas de ala en giros cerrados: carga = velocidad * velocidad angular (m/s·rad/s).
	"vapor_carga_min": 62.0, "vapor_cada": 0.05, "vapor_vida": 0.55, "vapor_tam": 0.55,
	# Sacudida de estrés (0..1, ya al cuadrado en la cámara): turbo, casco bajo, motor dañado, aturdimiento.
	"estres_turbo": 0.14, "estres_casco": 0.2, "estres_casco_umbral": 0.3, "estres_motor": 0.18, "estres_aturdido": 0.5,
	# Restos que persisten en el aire/suelo un rato (s) y máximo de piezas vivas.
	"restos_vida": 6.0, "restos_max": 28, "restos_arrastre": 0.7, "restos_gravedad": 5.0,
}
