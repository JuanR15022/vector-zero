class_name DatosVoces
extends RefCounted
## v1.2 · Voces habladas de la radio y las cinemáticas (TTS local: tools/voces/generar_voces.py, detalle en docs/VOCES.md)
## y subtítulos grandes. La voz de una línea es res://assets/voces/es/<clave en minúsculas>.ogg; si no existe, la línea
## sigue como siempre (solo texto y "beeps"). Con el idioma en inglés la voz queda en español y el subtítulo en inglés.
## Todo el balance de voces, ducking y subtítulos vive aquí.

const RUTA: String = "res://assets/voces/es/"
## v1.5 · Muestra de voces mejor dirigidas (Kokoro, tools/voces/muestra_kokoro.py): con `-- --voces=muestra` las
## líneas que tengan archivo aquí suenan con esa versión; las demás siguen con el catálogo. Sin el argumento no cambia nada.
const RUTA_MUESTRA: String = "res://assets/voces/muestra_v15/"
const ARGUMENTO_MUESTRA: String = "--voces=muestra"
## v1.6 · Muestra de ElevenLabs (tools/voces/muestra_elevenlabs.py --instalar-muestra): igual, con `-- --voces=elevenlabs`.
## Va en su carpeta para no pisar la de Kokoro y poder comparar las dos jugando.
const RUTA_MUESTRA_V16: String = "res://assets/voces/muestra_v16/"
const ARGUMENTO_MUESTRA_V16: String = "--voces=elevenlabs"
const EXTENSION: String = ".ogg"
const BUS: StringName = &"Voces"
const VOLUMEN_DB: float = 0.0

## Ducking: mientras suena una voz, la música y los efectos bajan estos dB (efecto Amplify en su bus, aparte del
## volumen que elige el jugador). Rampa de entrada y de salida en segundos.
const DUCKING_DB: Dictionary = {&"Musica": -9.0, &"Efectos": -5.0}
const DUCKING_ENTRADA: float = 0.2
const DUCKING_SALIDA: float = 0.7

## Línea de radio con voz: queda en pantalla lo que dura el audio más esta cola (y nunca menos que el mínimo).
const COLA_PANTALLA: float = 0.6
const MINIMO_PANTALLA: float = 1.8
## La máquina de escribir termina un poco antes que la voz (fracción de la duración del audio).
const FRACCION_TEXTO: float = 0.9
## Cinemáticas: un subtítulo con voz dura al menos el audio más esta cola (el plano se alarga si hace falta).
const COLA_CINE: float = 0.35
## Línea de muestra al probar el volumen de voces en Opciones (si tiene archivo; si no, suena el beep de siempre).
const MUESTRA_OPCIONES: String = "RADIO_M1_002"

## Subtítulos del HUD (abajo al centro), medidas a 1080p y tamaño 100 %.
const SUBT_FUENTE: int = 30
const SUBT_FUENTE_MIN: int = 14
const SUBT_NOMBRE_FACTOR: float = 0.85
const SUBT_CONTORNO: int = 7
const SUBT_MARGEN_CAJA: Vector2 = Vector2(22.0, 10.0)
const SUBT_FONDO: Color = Color(0.015, 0.03, 0.06, 0.82)
const SUBT_TEXTO: Color = Color(0.97, 0.98, 1.0)
const SUBT_FUNDIDO: float = 0.18
## Cinemáticas: tamaño del texto del subtítulo a 1080p y 100 %.
const CINE_FUENTE: int = 22
const CINE_NOMBRE: int = 18
## Personajes de cinemática sin ficha de radio.
const PERSONAJES_EXTRA: Array[StringName] = [&"narrador"]
## Claves de radio que el código calcula (no están en el guion): prefijo -> personaje (Caceria y presas).
const PREFIJOS_RADIO: Dictionary = {"RADIO_PRESA_": &"clara"}


## -1 = sin leer los argumentos todavía; 0 = catálogo; 1 = muestra v1.5; 2 = muestra v1.6 (ElevenLabs).
## Las pruebas lo fijan con usar_muestra().
static var _muestra: int = -1


static func ruta(clave: String) -> String:
	if muestra_activa():
		var carpeta: String = RUTA_MUESTRA_V16 if _muestra == 2 else RUTA_MUESTRA
		var de_muestra: String = carpeta + clave.to_lower() + EXTENSION
		if ResourceLoader.exists(de_muestra):
			return de_muestra
	return RUTA + clave.to_lower() + EXTENSION


static func muestra_activa() -> bool:
	if _muestra < 0:
		var argumentos: PackedStringArray = OS.get_cmdline_user_args()
		if ARGUMENTO_MUESTRA_V16 in argumentos:
			_muestra = 2
		elif ARGUMENTO_MUESTRA in argumentos:
			_muestra = 1
		else:
			_muestra = 0
	return _muestra > 0


## Para pruebas y escaparates: activa o apaga la muestra sin argumentos (version 15 = Kokoro, 16 = ElevenLabs).
static func usar_muestra(activa: bool, version: int = 15) -> void:
	if not activa:
		_muestra = 0
	else:
		_muestra = 2 if version == 16 else 1


static func existe(clave: String) -> bool:
	return not clave.is_empty() and ResourceLoader.exists(ruta(clave))


## Stream de la voz de una línea, o null si no tiene (nunca da error por faltar).
static func cargar(clave: String) -> AudioStream:
	if not existe(clave):
		return null
	return ResourceLoader.load(ruta(clave)) as AudioStream


## Nombre corto para el subtítulo: "Subtte. Clara Ríos · Cero-2" -> "Subtte. Clara Ríos".
static func nombre_corto(personaje: StringName) -> String:
	if not DatosRadioGuion.PERSONAJES.has(personaje):
		return ""
	var nombre: String = TranslationServer.translate(String(DatosRadioGuion.personaje(personaje)["nombre"]))
	return nombre.get_slice(" · ", 0)


## Todas las líneas habladas que el juego conoce: {"clave", "personaje", "tipo" (radio|cine|archivo)}. La usan las
## pruebas para el informe de voces que faltan (tools/voces/generar_voces.py las descubre por su cuenta en el código).
static func lineas_habladas(claves_csv: Array = []) -> Array[Dictionary]:
	var salida: Array[Dictionary] = []
	var vistas: Dictionary = {}
	for entrada: Dictionary in DatosRadioGuion.todas_las_lineas():
		_agregar(salida, vistas, String(entrada["clave"]), StringName(entrada["personaje"]), &"radio")
		var variante: Dictionary = DatosRadioGuion.variante_tras_final(StringName(entrada["id"]))
		if not variante.is_empty():
			_agregar(salida, vistas, String(variante["clave"]), StringName(variante.get("personaje", entrada["personaje"])), &"radio")
	for id_cine: StringName in DatosCinematicas.ORDEN_TODAS:
		for completa: bool in [false, true]:
			var datos: Dictionary = DatosCinematicas.obtener(id_cine, completa)
			for plano: Variant in (datos.get("planos", []) as Array):
				for sub: Variant in ((plano as Dictionary).get("subtitulos", []) as Array):
					var d: Dictionary = sub as Dictionary
					for campo: String in ["clave", "clave_tras_final"]:
						if d.has(campo):
							_agregar(salida, vistas, String(d[campo]), StringName(d.get("personaje", &"mateo")), &"cine")
	for id_frag: StringName in DatosArchivo.ids():
		_agregar(salida, vistas, DatosArchivo.clave_texto(id_frag), &"registro", &"archivo")
	for clave: Variant in claves_csv:
		for prefijo: String in PREFIJOS_RADIO:
			if String(clave).begins_with(prefijo):
				_agregar(salida, vistas, String(clave), PREFIJOS_RADIO[prefijo] as StringName, &"radio")
	return salida


static func _agregar(salida: Array[Dictionary], vistas: Dictionary, clave: String, personaje: StringName, tipo: StringName) -> void:
	if clave.is_empty() or vistas.has(clave):
		return
	vistas[clave] = true
	salida.append({"clave": clave, "personaje": personaje, "tipo": tipo})


## Alarga los subtítulos (y el plano) de una cinemática para que cada voz quepa entera: un subtítulo con voz dura al
## menos lo que el audio + COLA_CINE y lo que viene después en el plano se corre lo mismo. Si la misma clave sigue al
## empezar el plano siguiente (briefings: un texto largo sobre dos planos), la voz continúa allí y lo que sobra se
## reparte entre los dos planos. `duraciones`: clave -> segundos. Pura (sin nodos): la cinemática la aplica solo cuando
## hay audio de verdad.
static func ajustar_planos(planos: Array, duraciones: Dictionary, tras_final: bool) -> Array:
	var salida: Array = []
	var clave_viva: String = ""
	var resto_vivo: float = 0.0
	for i: int in range(planos.size()):
		var plano: Dictionary = (planos[i] as Dictionary).duplicate(true)
		var subs: Array = plano.get("subtitulos", []) as Array
		var siguiente: Dictionary = _primer_subtitulo(planos, i + 1)
		var corrimiento: float = 0.0
		var fin_voz: float = -1.0
		var ultima_clave: String = ""
		for j: int in range(subs.size()):
			var sub: Dictionary = subs[j] as Dictionary
			var t0: float = float(sub.get("t0", 0.0)) + corrimiento
			var t1: float = float(sub.get("t1", 0.0)) + corrimiento
			var clave: String = clave_subtitulo(sub, tras_final)
			var necesario: float = -1.0
			if clave == clave_viva and resto_vivo > 0.0:
				necesario = t0 + resto_vivo + COLA_CINE
			elif duraciones.has(clave):
				necesario = t0 + float(duraciones[clave]) + COLA_CINE
			var continua: bool = j == subs.size() - 1 and not siguiente.is_empty() and clave_subtitulo(siguiente, tras_final) == clave
			if necesario > t1:
				var extra: float = necesario - t1
				if continua:
					var ventana_sig: float = float(siguiente.get("t1", 0.0)) - float(siguiente.get("t0", 0.0))
					extra = maxf(0.0, (extra - ventana_sig) * 0.5)
				corrimiento += extra
				t1 += extra
			sub["t0"] = t0
			sub["t1"] = t1
			if necesario >= 0.0:
				ultima_clave = clave
				fin_voz = necesario - COLA_CINE
		var duracion: float = float(plano.get("duracion", 1.0)) + corrimiento
		for sub_v: Variant in subs:
			var fin_sub: float = float((sub_v as Dictionary)["t1"])
			if fin_sub + 0.2 > duracion and corrimiento > 0.0:
				duracion = fin_sub + 0.2
		plano["duracion"] = duracion
		clave_viva = ultima_clave
		resto_vivo = maxf(0.0, fin_voz - duracion)
		salida.append(plano)
	return salida


## Clave que se ve (y suena) de un subtítulo de cinemática: su variante "clave_tras_final" en la segunda partida.
static func clave_subtitulo(sub: Dictionary, tras_final: bool) -> String:
	if tras_final and sub.has("clave_tras_final"):
		return String(sub["clave_tras_final"])
	return String(sub.get("clave", ""))


static func _primer_subtitulo(planos: Array, indice: int) -> Dictionary:
	if indice >= planos.size():
		return {}
	var subs: Array = (planos[indice] as Dictionary).get("subtitulos", []) as Array
	return subs[0] as Dictionary if not subs.is_empty() else {}
