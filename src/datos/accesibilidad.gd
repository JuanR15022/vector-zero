class_name DatosAccesibilidad
extends RefCounted
## v1.2 · Datos de la pestaña Accesibilidad de Opciones: tamaños de texto y de subtítulos, colores de bando por modo de
## daltonismo, atenuación de destellos, sacudida de cámara y modo asistido. Todo el balance de accesibilidad vive aquí.

## Tamaño de texto de la interfaz (factor; el menú muestra el porcentaje).
const TEXTO_ESCALAS: Array[float] = [1.0, 1.15, 1.3]
## Tamaño de los subtítulos (factor sobre el texto base: subtítulos grandes de DatosVoces, texto de cinemáticas y, hasta
## 1,3, el texto del panel de radio).
const SUBTITULOS_ESCALAS: Array[float] = [1.0, 1.15, 1.3, 1.5]
## Fondo opaco del panel de radio (fondo de los subtítulos): color detrás del texto.
const SUBTITULOS_FONDO: Color = Color(0.015, 0.03, 0.06, 0.97)

## Modos de daltonismo: ninguno + los tres tipos habituales.
const DALTONISMO_MODOS: Array[StringName] = [&"ninguno", &"protanopia", &"deuteranopia", &"tritanopia"]
const BANDOS: Array[StringName] = [&"enemigo", &"aliado", &"objetivo", &"peligro"]

## Color de cada bando por modo. "ninguno" es el de siempre (radar y marcadores). Los demás se eligieron buscando la mayor
## distancia mínima entre los cuatro colores tal como los ve cada tipo de daltonismo (matrices de Machado 2009, severidad
## 1,0; tests/test_accesibilidad.gd repite la comprobación): protanopia y deuteranopia separan el enemigo (magenta) del
## aliado (celeste) y del objetivo (amarillo); tritanopia mantiene el enemigo rojizo y aclara el aliado y el objetivo.
const COLORES_BANDO: Dictionary = {
	&"ninguno": {&"enemigo": Color("#FF2E3B"), &"aliado": Color("#2EE68B"), &"objetivo": Color("#FFD43B"), &"peligro": Color("#FF8A1E")},
	&"protanopia": {&"enemigo": Color("#E040C8"), &"aliado": Color("#8FE3FF"), &"objetivo": Color("#FFF04D"), &"peligro": Color("#D55E00")},
	&"deuteranopia": {&"enemigo": Color("#D62FB8"), &"aliado": Color("#8FE3FF"), &"objetivo": Color("#FFFF66"), &"peligro": Color("#D55E00")},
	&"tritanopia": {&"enemigo": Color("#E6007A"), &"aliado": Color("#8FE3FF"), &"objetivo": Color("#FFFF66"), &"peligro": Color("#FF9A1A")},
}

## Reducir destellos: tope de opacidad de los destellos de pantalla y multiplicador de su intensidad (con destello atenuado
## nunca se pasa de ese tope) y de la duración mínima (los destellos son más lentos, no más secos).
const DESTELLO_REDUCIDO_FACTOR: float = 0.3
const DESTELLO_REDUCIDO_MAX: float = 0.14
const DESTELLO_REDUCIDO_DURACION: float = 1.4

## Sacudida de cámara: factor aplicado al trauma que se agrega (0 = cámara quieta).
const SACUDIDA_DEFECTO: float = 1.0

## Modo asistido: el daño que recibe la nave del jugador se multiplica por este factor.
const ASISTIDO_FACTOR_DANO: float = 0.5


static func color_bando(modo: StringName, bando: StringName) -> Color:
	var tabla: Dictionary = COLORES_BANDO.get(modo, COLORES_BANDO[&"ninguno"]) as Dictionary
	return tabla.get(bando, Color.WHITE) as Color
