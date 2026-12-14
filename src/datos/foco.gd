class_name DatosFoco
extends RefCounted
## v1.2 · FOCO: cámara lenta sutil al mantener la fijación de misiles (acción "misil" que lee ControlFuente.misil).
## Con la fijación en curso (hay un blanco en el cono) el tiempo baja a ESCALA_MIN con un leve tinte frío y el sonido
## amortiguado. Gasta un medidor limitado que se recarga después de un retardo, para que no se abuse. Todo el balance
## del foco vive aquí; el jugador lo regula (0 a 100 %) o lo apaga en Opciones > Accesibilidad ("foco_intensidad").

## Escala de tiempo con la intensidad al 100 % (0,75 = el juego va al 75 %). Con otra intensidad: 1 - (1 - ESCALA_MIN) × i.
const ESCALA_MIN: float = 0.75
## Segundos (reales) que dura el medidor lleno mientras se usa, retardo antes de recargar y segundos para llenarse.
## v1.4: casi siempre disponible: dura más, apenas espera al soltar y se recarga rápido (antes 3,2 / 1,0 / 7,0).
const DURACION: float = 4.0
const RETARDO: float = 0.25
const RECARGA: float = 3.0
## v1.4: se recarga más rápido con enemigos cerca (+RECARGA_POR_ENEMIGO por cada uno a menos de RECARGA_RADIO m, hasta
## × RECARGA_FACTOR_MAX) y cada derribo del jugador devuelve RECARGA_DERRIBO del medidor. Los enemigos se cuentan cada
## RECARGA_CONTEO s (un recorrido de la lista).
const RECARGA_POR_ENEMIGO: float = 0.3
const RECARGA_RADIO: float = 260.0
const RECARGA_FACTOR_MAX: float = 2.5
const RECARGA_DERRIBO: float = 0.3
const RECARGA_CONTEO: float = 0.25
## Tras agotarse el medidor, no se vuelve a entrar hasta recuperar esta fracción (evita el parpadeo en el límite).
const REENTRADA: float = 0.25
## Velocidad (1/s) a la que la escala y el efecto siguen a su objetivo: entrar rápido, salir un poco más suave.
const SUAVE_ENTRADA: float = 9.0
const SUAVE_SALIDA: float = 6.0
## v1.4: ya no hace falta tener un blanco en el cono (Juan no entendía cuándo entraba): basta mantener el botón de fijar con
## algún enemigo vivo en la misión. Sin enemigos no se gasta medidor.
const REQUIERE_BLANCO: bool = false
const REQUIERE_ENEMIGOS: bool = true
## v1.4 · Tutorial: la primera vez que hay un enemigo a menos de TUTORIAL_DISTANCIA m, el HUD enseña "MANTÉN [botón]:
## CÁMARA LENTA" TUTORIAL_T s. Se repite (con TUTORIAL_PAUSA s entre avisos) hasta que el jugador la usa TUTORIAL_USO s o
## se ha mostrado TUTORIAL_VECES veces; entonces queda visto en el guardado (Guardado.datos["tutoriales"][TUTORIAL_CLAVE]).
const TUTORIAL_CLAVE: String = "foco"
const TUTORIAL_DISTANCIA: float = 320.0
const TUTORIAL_T: float = 6.0
const TUTORIAL_PAUSA: float = 20.0
const TUTORIAL_VECES: int = 3
const TUTORIAL_USO: float = 0.5
## Intensidad por defecto (% en Ajustes) y paso del selector.
const INTENSIDAD_DEFECTO: float = 100.0
## Tinte de pantalla (opacidad máxima del viñeteado frío) y color; con "reducir destellos" va a la mitad.
const TINTE_ALFA: float = 0.30
const TINTE_COLOR: Color = Color(0.25, 0.62, 1.0)
const TINTE_REDUCIDO: float = 0.5
## Sonido amortiguado: corte (Hz) del filtro paso bajo de los buses con el efecto al máximo, y sin efecto.
const CORTE_HZ: float = 2600.0
const CORTE_LIBRE_HZ: float = 20500.0
const BUSES_AMORTIGUADOS: Array[StringName] = [&"Musica", &"Efectos"]
