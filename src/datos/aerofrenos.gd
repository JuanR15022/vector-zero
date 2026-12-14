class_name DatosAerofrenos
extends RefCounted
## v1.2 · AEROFRENOS: paneles articulados que se abren al frenar (src/arte/fx/aerofrenos.gd), su turbulencia, la vibración
## leve de la cámara, el sonido de aire y el indicador del HUD (src/ui/hud/indicador_freno.gd). Todo el balance visual vive aquí.

## Ángulo máximo de apertura de cada panel (rad). Son paneles partidos tipo "cocodrilo": uno abre hacia arriba y otro hacia
## abajo en cada ala.
const ANGULO_MAX: float = 0.87  # 50° (v1.3 M: a 62° se veían como cajas de pie)
## Resorte de la animación (rigidez 1/s y amortiguación < 1 = un pequeño rebote mecánico al abrirse del todo).
const RIGIDEZ_ABRIR: float = 26.0
const RIGIDEZ_CERRAR: float = 18.0
const AMORTIGUACION: float = 0.72
## Por debajo de esto el panel se da por cerrado (se ocultan las mallas y no se dibuja nada).
const CERRADO: float = 0.015
## Colocación sobre la silueta de cada nave, en fracciones de su semitamaño (meta "mitad" del visual): bisagra en x (desde el
## eje), z (desde el centro hacia la cola), alto sobre/bajo el casco; tamaño del panel (ancho en x, largo en z) y grosor (m).
const BISAGRA_X: float = 0.50
const BISAGRA_Z: float = 0.30
const BISAGRA_Y: float = 0.22
const PANEL_ANCHO: float = 0.28
const PANEL_LARGO: float = 0.3
const PANEL_GROSOR: float = 0.07
## v1.3 M: ancho del borde de salida (fracción del de la bisagra: placa afilada), pistón (grosor m, apoyo en el casco y
## anclaje en el panel en fracciones del largo) y brillo de la cara interior a apertura completa.
const PANEL_PUNTA: float = 0.62
const PISTON_GROSOR: float = 0.07
const PISTON_APOYO: float = 0.78
const PISTON_ANCLA: float = 0.5
const INTERIOR_ENERGIA: float = 0.12
const PANEL_COLOR: Color = Color(0.8, 0.82, 0.86)
## Semitamaño por defecto si el visual no lo trae (m).
const MITAD_DEFECTO: Vector3 = Vector3(2.8, 0.6, 2.2)
## Borde de neón: grosor (m), energía de emisión cerrado / abierto y color (abierto: ámbar; con la ventana de overshoot, cian).
const NEON_GROSOR: float = 0.05
const NEON_ENERGIA_MIN: float = 0.4
const NEON_ENERGIA_MAX: float = 2.8
const NEON_COLOR: Color = Color("#FFA928")
const NEON_COLOR_VENTANA: Color = Color("#00E5FF")
## Turbulencia: cada cuánto (s) suelta una voluta de aire por borde con los paneles abiertos más de TURBULENCIA_MIN, su
## tamaño, vida, velocidad hacia atrás (m/s) y color.
const TURBULENCIA_MIN: float = 0.35
const TURBULENCIA_CADA: float = 0.06
const TURBULENCIA_TAM: float = 0.7
const TURBULENCIA_VIDA: float = 0.3
const TURBULENCIA_VEL: float = 7.0
const TURBULENCIA_COLOR: Color = Color(0.85, 0.95, 1.0, 0.07)
## v1.3 M: hilos de viento (estelas finas del pool de chispas) que salen del borde de salida: color, vida (s) y tamaño.
const HILOS_COLOR: Color = Color(0.55, 0.75, 0.95)
const HILOS_VIDA: float = 0.22
const HILOS_TAM: float = 0.35
## Vibración de cámara (estrés de la nave, respeta la sacudida de Accesibilidad) con los paneles del todo abiertos.
const VIBRACION: float = 0.16
## Indicador del HUD: segundos para aparecer/desaparecer y segmentos de la barra de apertura.
const HUD_FUNDIDO: float = 0.18
const HUD_SEGMENTOS: int = 10
