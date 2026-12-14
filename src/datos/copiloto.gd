class_name DatosCopiloto
extends RefCounted
## v1.4 · Copiloto: el computador de a bordo del Albatros. Avisa con voz propia (líneas MUY cortas, pregeneradas con Piper:
## claves COP_V_* de i18n/textos.csv, personaje "copiloto" en tools/voces/voces.json) de lo que el piloto no alcanza a
## mirar: misil entrante con el lado y la distancia que se acorta, terreno al frente, daño por zona, escudo, munición,
## derribos y enemigos a la cola. Aquí viven TODOS sus números: prioridades, esperas por categoría, umbrales y líneas.
## La lógica pura está en ColaCopiloto y SensoresCopiloto (src/copiloto/); el nodo que oye y habla es el autoload Copiloto.

## Nivel de avisos (Opciones › Audio; Ajustes.copiloto_nivel()).
const NIVEL_APAGADO: int = 0
const NIVEL_ESENCIAL: int = 1
const NIVEL_COMPLETO: int = 2
const NIVELES: Array[String] = ["COP_NIVEL_APAGADO", "COP_NIVEL_ESENCIAL", "COP_NIVEL_COMPLETO"]
const NIVEL_DEFECTO: int = NIVEL_COMPLETO
const VOLUMEN_DEFECTO: float = 0.9
const BUS: StringName = &"Voces"

## Prioridades. Lo trivial solo sale si no hay nada más (ni cola ni radio); lo crítico corta a lo que valga menos; lo
## urgente ("¡rompe ya!") corta cualquier aviso del copiloto.
const PRIO_TRIVIAL: int = 0
const PRIO_NORMAL: int = 1
const PRIO_IMPORTANTE: int = 2
const PRIO_CRITICA: int = 3
const PRIO_URGENTE: int = 4

## Por categoría: prioridad, "espera" (s sin repetir la categoría después de decirla), "caduca" (s que un aviso aguanta en
## cola antes de quedar viejo) y si sale en el nivel "solo lo esencial".
const CATEGORIAS: Dictionary = {
	&"rompe": {"prio": PRIO_URGENTE, "espera": 6.0, "caduca": 0.5, "esencial": true},
	# "misil_aviso" = el aviso con el lado (uno por episodio de misiles); "misil" = los escalones de distancia que le siguen.
	&"misil_aviso": {"prio": PRIO_CRITICA, "espera": 8.0, "caduca": 0.7, "esencial": true},
	&"misil": {"prio": PRIO_CRITICA, "espera": 0.0, "caduca": 0.7, "esencial": true},
	&"terreno": {"prio": PRIO_CRITICA, "espera": 4.0, "caduca": 0.4, "esencial": true},
	&"fijando": {"prio": PRIO_IMPORTANTE, "espera": 25.0, "caduca": 1.5, "esencial": true},
	# v1.5: ataques de jefe que hay que esquivar ya (embestida, rayo, onda, salto...). Caduca pronto: un aviso tardío no sirve.
	&"jefe": {"prio": PRIO_CRITICA, "espera": 2.5, "caduca": 0.6, "esencial": true},
	&"casco": {"prio": PRIO_IMPORTANTE, "espera": 15.0, "caduca": 3.0, "esencial": true},
	&"escudo": {"prio": PRIO_IMPORTANTE, "espera": 8.0, "caduca": 2.5, "esencial": true},
	&"zona": {"prio": PRIO_IMPORTANTE, "espera": 1.0, "caduca": 4.0, "esencial": true},
	&"municion": {"prio": PRIO_NORMAL, "espera": 30.0, "caduca": 4.0, "esencial": false},
	&"detras": {"prio": PRIO_NORMAL, "espera": 25.0, "caduca": 1.5, "esencial": false},
	&"evadido": {"prio": PRIO_NORMAL, "espera": 20.0, "caduca": 1.5, "esencial": false},
	&"objetivo": {"prio": PRIO_NORMAL, "espera": 4.0, "caduca": 1.0, "esencial": false},
	&"contactos": {"prio": PRIO_TRIVIAL, "espera": 40.0, "caduca": 2.0, "esencial": false},
	&"despejado": {"prio": PRIO_TRIVIAL, "espera": 30.0, "caduca": 2.0, "esencial": false},
	&"derribo": {"prio": PRIO_TRIVIAL, "espera": 20.0, "caduca": 1.2, "esencial": false},
	&"canon": {"prio": PRIO_TRIVIAL, "espera": 20.0, "caduca": 1.0, "esencial": false},
	&"estado": {"prio": PRIO_TRIVIAL, "espera": 5.0, "caduca": 2.5, "esencial": false},
}
const COLA_MAX: int = 3
## Sin audio (headless) una línea "dura" esto: base + segundos por letra (para que la cola se pruebe igual).
const DURACION_BASE: float = 0.45
const DURACION_POR_LETRA: float = 0.035
## Respiro entre dos avisos seguidos (s).
const RESPIRO: float = 0.12

## Convivencia con la Radio: mientras suena una línea con esta prioridad o más (historia y jefe) el copiloto calla del
## todo; con una línea de ambiente solo pasa lo crítico. La Radio, a su vez, espera a que el copiloto termine su aviso
## (como mucho ESPERA_RADIO_MAX s) antes de empezar la línea siguiente.
const RADIO_BLOQUEA_TODO: int = DatosRadioGuion.PRIO_HISTORIA
const ESPERA_RADIO_MAX: float = 2.0

## Sensores: frecuencia de sondeo (Hz). Todo es O(enemigos) u O(misiles) por sondeo; 4 rayos como mucho.
const SONDEO_HZ: float = 8.0

## Misil entrante: se anuncia con el lado al entrar en este radio y luego se canta cada escalón de distancia (m) al
## cruzarlo (dos escalones: con cuatro, el bot oía 20 avisos por minuto en la Misión 1); "¡rompe ya!" cuando falta menos de ROMPE_TIEMPO s para el impacto o está a menos de ROMPE_DISTANCIA m.
const MISIL_RADIO: float = 450.0
const MISIL_ESCALONES: Array[int] = [300, 150]
const ROMPE_TIEMPO: float = 0.9
const ROMPE_DISTANCIA: float = 60.0
## Lado del misil respecto al morro: |coseno| con el eje longitudinal a partir del cual es "de frente" o "en cola".
const LADO_COS_FRENTE: float = 0.7
const LADO_COS_COLA: float = 0.6
## Episodio de misiles: desde que uno amenaza hasta que pasa MISIL_FIN_EPISODIO s sin ninguno. Por episodio se dice UN
## aviso con el lado (del más cercano), los escalones una vez y, al acabar sin que te dieran, "misil evadido". Medido con
## el bot: cantando cada misil por separado salían 24 avisos por minuto en la Misión 6 y más de 30 en la persecución.
const MISIL_FIN_EPISODIO: float = 1.0
## Fijación enemiga: progreso (0..1) a partir del cual avisa "te están fijando".
const FIJANDO_PROGRESO: float = 0.55

## Terreno al frente: rayo de TERRENO_TIEMPO s de vuelo (entre MIN y MAX m). Avisa si choca dos sondeos seguidos y
## acercándose; el lado libre se busca con rayos abiertos TERRENO_APERTURA (fracción hacia arriba/abajo/los lados).
const TERRENO_TIEMPO: float = 0.75
const TERRENO_MIN: float = 22.0
const TERRENO_MAX: float = 130.0
const TERRENO_APERTURA: float = 0.7
const TERRENO_VELOCIDAD_MIN: float = 12.0

## Escudo y casco (fracciones): avisa al bajar del umbral y se rearma al volver a subir del rearme.
const ESCUDO_BAJO: float = 0.25
const ESCUDO_REARME: float = 0.5
const CASCO_CRITICO: float = 0.25
const CASCO_REARME: float = 0.4

## Enemigo a la cola: a menos de DETRAS_DISTANCIA m, detrás (coseno) y apuntándote (coseno) durante DETRAS_TIEMPO s.
const DETRAS_DISTANCIA: float = 220.0
const DETRAS_COS: float = 0.75
const DETRAS_APUNTA_COS: float = 0.7
const DETRAS_TIEMPO: float = 1.5
## "Nuevos contactos": los enemigos vivos suben al menos esto entre dos sondeos.
const CONTACTOS_SALTO: int = 3

## Líneas (claves de texto y de voz).
const MISIL_LADO: Dictionary = {
	&"izquierda": "COP_V_MISIL_IZQ", &"derecha": "COP_V_MISIL_DER", &"cola": "COP_V_MISIL_COLA", &"frente": "COP_V_MISIL_FRENTE",
}
## v1.5 · Lo que canta de los jefes, por tipo de ataque (DatosJefes). Los disparos corrientes (abanico, cortina radial) no
## se cantan: solo lo que pide una maniobra distinta.
const JEFE_ATAQUES: Dictionary = {&"embestida": "COP_V_JEFE_EMBESTIDA", &"rayo": "COP_V_JEFE_RAYO", &"onda": "COP_V_JEFE_ONDA",
	&"misiles": "COP_V_JEFE_MISILES", &"salto": "COP_V_JEFE_SALTO", &"interceptables": "COP_V_JEFE_ROCAS",
	&"invocar": "COP_V_JEFE_REFUERZOS", &"nucleo": "COP_V_JEFE_NUCLEO"}
const ROMPE: String = "COP_V_ROMPE"
const EVADIDO: String = "COP_V_EVADIDO"
const FIJANDO: String = "COP_V_FIJANDO"
const TERRENO: Dictionary = {
	&"arriba": "COP_V_ARRIBA", &"abajo": "COP_V_ABAJO", &"izquierda": "COP_V_IZQUIERDA", &"derecha": "COP_V_DERECHA",
	&"pared": "COP_V_PARED",
}
## Orden en que se prefiere la salida libre.
const TERRENO_ORDEN: Array[StringName] = [&"arriba", &"izquierda", &"derecha", &"abajo"]
const ZONA_PREFIJO: Dictionary = {
	DatosDanoZonas.ALA_IZQ: "COP_V_ZONA_ALA_IZQ_", DatosDanoZonas.ALA_DER: "COP_V_ZONA_ALA_DER_",
	DatosDanoZonas.MOTOR: "COP_V_ZONA_MOTOR_", DatosDanoZonas.CABINA: "COP_V_ZONA_CABINA_",
	DatosDanoZonas.ARMAS: "COP_V_ZONA_ARMAS_",
}
const REPARADO: String = "COP_V_REPARADO"
const ESCUDO_BAJO_L: String = "COP_V_ESCUDO_BAJO"
const ESCUDO_CAIDO: String = "COP_V_ESCUDO_CAIDO"
const ESCUDO_OK: String = "COP_V_ESCUDO_OK"
const CASCO: String = "COP_V_CASCO"
const SIN_MISILES: String = "COP_V_SIN_MISILES"
const ULTIMO_MISIL: String = "COP_V_ULTIMO_MISIL"
const SIN_BENGALAS: String = "COP_V_SIN_BENGALAS"
const CANON: String = "COP_V_CANON"
const DERRIBOS: Array[String] = ["COP_V_DERRIBO_1", "COP_V_DERRIBO_2", "COP_V_DERRIBO_3"]
const OBJETIVO: String = "COP_V_OBJETIVO"
const DETRAS: String = "COP_V_DETRAS"
const CONTACTOS: String = "COP_V_CONTACTOS"
const DESPEJADO: String = "COP_V_DESPEJADO"
const HOVER: String = "COP_V_HOVER"
const LIMITE: String = "COP_V_LIMITE"
const OCULTO: String = "COP_V_OCULTO"
const DETECTADO: String = "COP_V_DETECTADO"
## Muestra al mover el volumen del copiloto en Opciones.
const MUESTRA_OPCIONES: String = "COP_V_MISIL_IZQ"

## Subtítulo: nombre y color del hablante (no es un personaje de la radio: no tiene retrato ni ficha).
const NOMBRE: String = "COP_NOMBRE"
const COLOR: Color = Color(0.62, 0.95, 0.78)
## Tamaño del subtítulo del copiloto respecto al de la radio (va encima de ella cuando coinciden).
const SUBT_FACTOR: float = 0.82


static func categoria(id: StringName) -> Dictionary:
	return CATEGORIAS.get(id, CATEGORIAS[&"estado"]) as Dictionary


static func escalon_distancia(escalon: int) -> String:
	return "COP_V_DIST_%d" % escalon


static func zona(id_zona: StringName, estado: int) -> String:
	if not ZONA_PREFIJO.has(id_zona) or estado < 1:
		return ""
	return String(ZONA_PREFIJO[id_zona]) + str(mini(estado, 3))


## Todas las claves habladas del copiloto (para las pruebas y el informe de voces).
static func claves() -> Array[String]:
	var salida: Array[String] = [ROMPE, EVADIDO, FIJANDO, REPARADO, ESCUDO_BAJO_L, ESCUDO_CAIDO, ESCUDO_OK, CASCO, SIN_MISILES,
		ULTIMO_MISIL, SIN_BENGALAS, CANON, OBJETIVO, DETRAS, CONTACTOS, DESPEJADO, HOVER, OCULTO, DETECTADO]
	salida.append_array(DERRIBOS)
	for valor: Variant in MISIL_LADO.values():
		salida.append(String(valor))
	for valor: Variant in TERRENO.values():
		salida.append(String(valor))
	for escalon: int in MISIL_ESCALONES:
		salida.append(escalon_distancia(escalon))
	for id_zona: StringName in DatosDanoZonas.ZONAS:
		for estado: int in [1, 2, 3]:
			salida.append(zona(id_zona, estado))
	return salida


static func duracion_estimada(texto: String) -> float:
	return DURACION_BASE + float(texto.length()) * DURACION_POR_LETRA