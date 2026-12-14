class_name DatosPuntaje
extends RefCounted
## Puntaje y combo (GDD §3.3 y §8.1).

## Ventana de la cadena: 4,5 s en tramos guiados y 6,0 s en arenas.
const VENTANA_RAIL: float = 4.5
const VENTANA_ARENA: float = 6.0
## Escalones: [bajas mínimas, multiplicador].
const ESCALONES: Array[Vector2] = [Vector2(0, 1.0), Vector2(3, 1.5), Vector2(6, 2.0), Vector2(10, 3.0), Vector2(15, 4.0), Vector2(22, 5.0)]
## Desvío perfecto: +2 a la cadena y 100 pts base.
const DESVIO_CADENA: int = 2
const DESVIO_PUNTOS: int = 100
## Perder solo escudo acorta el temporizador; daño al casco divide la cadena a la mitad.
const RECORTE_ESCUDO: float = 1.5
## Fase 1 (no está en el GDD): bono por derribar 2+ enemigos con una misma salva.
const BONO_MISIL_MULTIPLE: int = 50
## v1.1: bono (sin multiplicador) por cada perseguidor que se estrella contra el terreno por una maniobra del jugador;
## el derribo en sí puntúa y suma a la cadena como cualquier otro.
const MANIOBRA: int = 250
## v1.2: bono (sin multiplicador) cuando un perseguidor se pasa por delante al frenar (OVERSHOOT, una vez por enemigo) y
## extra si el frenazo fue perfecto.
const OVERSHOOT: int = 200
const OVERSHOOT_PERFECTO: int = 100

## Fórmula de puntaje final (GDD §8.1).
const JEFE: int = 2500
const PARTE_JEFE: int = 400
const TIEMPO: int = 3000
## Puntos que se pierden por segundo por encima del tiempo objetivo (llega a 0 a los +5 min).
const TIEMPO_DECAE: int = 10
const SALUD: int = 2000
const SIN_DANO: int = 1500
const NUCLEO: int = 500
const NUCLEO_MAX: int = 2500
const SECRETO: int = 400
const SECRETO_MAX: int = 1200
const OPCIONAL: int = 1000
const RESCATE: int = 800
