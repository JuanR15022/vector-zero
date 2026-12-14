class_name DatosCodigoPrueba
extends RefCounted
## Código de prueba (pedido de Juan): se escribe en la pausa, en plena misión, y da acceso total (naves, armas, mejoras al máximo,
## créditos y habilidades) en modo prueba. Mientras dura, la partida no registra récords, medallas, progreso ni logros; al
## desactivarlo todo vuelve EXACTAMENTE a como estaba (ModoPrueba). Aquí solo viven los datos y números.

## Código (se compara en minúsculas y solo con letras, así "JuanJose" o "JUAN JOSE" también valen).
const CODIGO: String = "juanjose"
## Letras del selector de mando (cruceta/stick): 26 letras + borrar + confirmar = 28 teclas, 4 filas de 7.
const ALFABETO: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const COLUMNAS_TECLADO: int = 7
const LARGO_MAXIMO: int = 16

## Créditos que da el modo prueba (en la cartera de la partida y en el progreso mientras dure).
const CREDITOS: int = 999999
## Clave dentro de la sección "progreso" del guardado: la foto exacta del estado anterior. Si el juego se cierra con el
## modo activo, Progreso.normalizar la ve al arrancar y restaura esa foto (nunca queda "con todo" por accidente).
const CLAVE_FOTO: String = "modo_prueba"
const VERSION_FOTO: int = 1

## Animación de activación (s). `impacto` = instante del estallido de luz, cuando se aplica todo; saltarla aplica al momento.
const ANIM: Dictionary = {
	"duracion": 5.4,
	"impacto": 3.7,
	"inverso_duracion": 1.9,
	"inverso_impacto": 0.65,
	"glifos": 120,
	"chispas": 90,
	"rayos": 28,
	"destello": 0.8,
	"icono_radio": 17.0,
	"creditos_iconos": 6,
}

const COLOR_ACTIVAR: Color = Color(0.0, 0.898, 1.0)
const COLOR_ACENTO: Color = Color(1.0, 0.83, 0.23)
const COLOR_REVERSA: Color = Color(1.0, 0.54, 0.12)

## Glifos del torrente de datos.
const GLIFOS: String = "0123456789ABCDEF<>/\\|+-=*"


## Texto del código en forma comparable: minúsculas y solo a-z.
static func normalizar(texto: String) -> String:
	var salida: String = ""
	for letra: String in texto.to_lower():
		if letra >= "a" and letra <= "z":
			salida += letra
	return salida


static func coincide(texto: String) -> bool:
	return normalizar(texto) == CODIGO
