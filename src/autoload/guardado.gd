extends Node
## Guardado en JSON con versión, escritura atómica (tmp + rename) y copia .bak (ARQUITECTURA §2).
## Si un archivo está dañado (o es de una versión futura) se aparta como .corrupto y se lee su .bak.
##
## v1.4 (versión 6) · VARIAS CAMPAÑAS. El guardado se parte en dos:
##   · user://vector_zero.save → GLOBAL: ajustes, tutoriales, logros, cacerías, versión y "ranura" (la última campaña
##     normal usada: la que carga "Continuar").
##   · user://ranuras/ranura_<id>.save → una por campaña (ids "1".."4") + "prueba" (la del MODO PRUEBA):
##     {version, ranura, progreso, meta: {creada, fecha (Unix), tiempo (s jugados)}}. Cada una con su .bak.
## En memoria nada cambia para el resto del juego: datos["progreso"] es el progreso de la ranura ACTIVA y
## datos["ajustes"] los ajustes globales; guardar() escribe los dos archivos (solo si cambiaron).
## Reglas que no se rompen:
##   · Nunca se destruye un dato del jugador: borrar o pisar una ranura MUEVE su archivo a ranuras/papelera/ con fecha.
##   · El MODO PRUEBA (código de la pausa) nunca llega al archivo de una campaña: mientras dura, la ranura normal guarda
##     la foto real de antes. Lo "con todo" solo vive en la ranura PRUEBA, que jamás es la que abre "Continuar".
##   · Migración v1..v5 → v6: antes de tocar nada queda una copia intacta (vector_zero.save.v<N>); el progreso pasa a la
##     primera ranura libre (la 1) por la cadena de migraciones de siempre.
## Migración por versión del progreso: v1 → v2 (Progreso.nuevo()) → v3 (Progreso.normalizar) → v5 (campaña lineal).
## Autoguardado: al terminar misión, comprar en el hangar, cambiar ajustes y recoger un Núcleo en vuelo libre.

const RUTA: String = "user://vector_zero.save"
const ARCHIVO: String = "vector_zero.save"
const VERSION: int = 6
const RENOMBRAR_INTENTOS: int = 3
const RENOMBRAR_ESPERA_MS: int = 30
## Ranuras de campaña y la ranura aparte del MODO PRUEBA.
const RANURAS: Array[String] = ["1", "2", "3", "4"]
const RANURA_PRUEBA: String = "prueba"
const CARPETA_RANURAS: String = "ranuras"
const CARPETA_PAPELERA: String = "ranuras/papelera"

signal guardado(ruta: String)
## Cambió la ranura activa (cargar, crear, copiar encima o borrar la activa).
signal ranura_cambiada(id: String)

var datos: Dictionary = {}
## En modo bot y en pruebas no se lee ni se escribe el disco del jugador (las ranuras viven en memoria).
var persistir: bool = true
## Carpeta de los archivos (las pruebas la cambian a una propia dentro de user://pruebas).
var raiz: String = "user://"
## Ranura cuyo progreso está en datos["progreso"] y última campaña NORMAL usada (nunca "prueba").
var ranura: String = "1"
var ranura_campana: String = "1"
## Ficha de la ranura activa: {creada, fecha, tiempo}.
var meta: Dictionary = {}
## v1.2: de dónde salió el último guardado leído: &"principal", &"bak" (el principal estaba dañado o faltaba y se
## recuperó la copia) o &"nuevo" (no había nada que leer: primer arranque).
var ultima_lectura: StringName = &"nuevo"
## v1.2: el guardado de esta sesión se recuperó de la copia .bak (Ajustes lo avisa con un cartel al arrancar).
var recuperado_de_bak: bool = false
## v1.2: no había ningún guardado (ni .bak) al arrancar: Ajustes detecta el preset gráfico solo esta vez.
var primer_arranque: bool = false
## v1.5: ranuras cuyo archivo estaba dañado en esta sesión. `danadas`: tampoco servía la copia (los archivos quedan
## apartados como .corrupto y la ranura, libre); `recuperadas`: se abrió desde la copia .bak. El selector lo avisa.
var ranuras_danadas: Array[String] = []
var ranuras_recuperadas: Array[String] = []

## Versión que traía el último archivo leído con leer() (0 = ninguno) y de qué archivo salió.
var _version_leida: int = 0
var _fuente_leida: String = ""
## Ranuras en memoria cuando no se persiste ({id: {progreso, meta}}) y lo que se "borró" en esa sesión.
var _memoria: Dictionary = {}
var _papelera_memoria: Array[Dictionary] = []
## La ranura activa se creó a propósito (aunque aún no tenga progreso que merezca archivo).
var _creada: bool = false
## Último contenido escrito por archivo: no se reescribe lo que no cambió.
var _huellas: Dictionary = {}


func _ready() -> void:
	var argumentos: PackedStringArray = OS.get_cmdline_user_args()
	persistir = not ("--bot" in argumentos or "--perf" in argumentos)
	cargar()
	recuperado_de_bak = persistir and ultima_lectura == &"bak"
	primer_arranque = persistir and ultima_lectura == &"nuevo"


func nuevo() -> Dictionary:
	return {
		"version": VERSION,
		"progreso": Progreso.nuevo(),
		"ajustes": {"vol_master": 0.8, "vol_musica": 0.7, "vol_efectos": 0.9, "vol_voces": 0.9,
			"preset": "medio", "sensibilidad": 1.0, "invertir_y": false, "idioma": "es", "teclas": {},
			# v1.1: pantalla completa sin bordes a la resolución nativa por defecto (también para los guardados de la v1).
			"modo_ventana": "sin_bordes", "resolucion": "nativa"},
	}


# --- Rutas ---------------------------------------------------------------------------------------------------------

func ruta_global() -> String:
	return raiz.path_join(ARCHIVO)


func ruta_ranura(id: String) -> String:
	return raiz.path_join(CARPETA_RANURAS).path_join("ranura_%s.save" % id)


func ruta_papelera() -> String:
	return raiz.path_join(CARPETA_PAPELERA)


static func es_ranura(id: String) -> bool:
	return id in RANURAS or id == RANURA_PRUEBA


# --- Arranque: global + ranura activa (y migración a v6) -------------------------------------------------------------

## Lee todo desde el disco (o empieza en memoria si no se persiste). Es lo que pasa al abrir el juego.
func cargar() -> void:
	ranuras_danadas.clear()
	ranuras_recuperadas.clear()
	_huellas.clear()
	_memoria.clear()
	_papelera_memoria.clear()
	_creada = false
	ModoPrueba.olvidar()
	if not persistir:
		datos = nuevo()
		ranura = RANURAS[0]
		ranura_campana = RANURAS[0]
		meta = _meta_nueva()
		ultima_lectura = &"nuevo"
		return
	var ruta: String = ruta_global()
	datos = leer(ruta)
	var pedida: String = String(datos.get("ranura", RANURAS[0]))
	ranura_campana = pedida if pedida in RANURAS else RANURAS[0]
	ranura = ranura_campana
	if _version_leida >= 1 and _version_leida < 6:
		_migrar_a_ranuras(ruta)
		return
	_cargar_ranura_activa()


## v1..v5 → v6: copia intacta del archivo viejo y el progreso (ya migrado por la cadena) a la primera ranura libre.
func _migrar_a_ranuras(ruta: String) -> void:
	var copia: String = "%s.v%d" % [ruta, _version_leida]
	if FileAccess.file_exists(copia):
		# Ya se migró una vez (p. ej. se está leyendo un .bak viejo tras dañarse el principal): las ranuras mandan.
		_cargar_ranura_activa()
		return
	var hecha: bool = DirAccess.copy_absolute(_fuente_leida, copia) == OK
	var destino: String = RANURAS[0]
	for id: String in RANURAS:
		if not _almacen_existe(id):
			destino = id
			break
	ranura = destino
	ranura_campana = destino
	meta = _meta_nueva()
	meta["fecha"] = int(FileAccess.get_modified_time(_fuente_leida))
	meta["creada"] = int(meta["fecha"])
	_creada = true
	if not hecha:
		# Sin copia de seguridad no se reescribe nada todavía: el progreso sigue en memoria y en el archivo viejo.
		return
	if _almacen_existe(destino):
		_almacen_tirar(destino)
	if _escribir_ranura_activa(true) == OK:
		_escribir_global()


func _cargar_ranura_activa() -> void:
	var leida: Dictionary = _almacen_leer(ranura)
	_creada = not leida.is_empty()
	if leida.is_empty():
		datos["progreso"] = Progreso.normalizar(Progreso.nuevo())
		meta = _meta_nueva()
	else:
		datos["progreso"] = leida["progreso"]
		meta = leida["meta"]
		_huellas[ruta_ranura(ranura)] = _huella_ranura(leida["progreso"] as Dictionary, meta)


static func _meta_nueva() -> Dictionary:
	return {"creada": 0, "fecha": 0, "tiempo": 0.0}


static func _meta_normal(valor: Variant) -> Dictionary:
	var m: Dictionary = _meta_nueva()
	if valor is Dictionary:
		for clave: String in ["creada", "fecha"]:
			var v: Variant = (valor as Dictionary).get(clave)
			if v is int or v is float:
				m[clave] = maxi(0, int(v))
		var t: Variant = (valor as Dictionary).get("tiempo")
		if t is int or t is float:
			m["tiempo"] = maxf(0.0, float(t))
	return m


# --- Archivo global (y guardados completos de versiones anteriores) --------------------------------------------------

## Lee un guardado (el global v6 o uno completo anterior); si el principal falta o está dañado, prueba el .bak; si
## tampoco sirve, empieza de cero. Devuelve siempre {version, progreso, ajustes, ...} ya migrado.
func leer(ruta: String = RUTA) -> Dictionary:
	# v1.5: una sola lectura completa (como la v1.4); decide con ella y, si no sirve, se aparta y se prueba el .bak.
	var leidos: Dictionary = _valido_o_vacio(_json_de_texto(_texto_leido(ruta)), _es_guardado)
	ultima_lectura = &"principal"
	_fuente_leida = ruta
	if leidos.is_empty():
		_apartar_principal(ruta, _es_guardado)
		leidos = _valido_o_vacio(_json_de_texto(_texto_leido(ruta + ".bak")), _es_guardado)
		ultima_lectura = &"bak"
		_fuente_leida = ruta + ".bak"
	if leidos.is_empty():
		ultima_lectura = &"nuevo"
		_version_leida = 0
		_fuente_leida = ""
		return nuevo()
	_version_leida = int(leidos.get("version", 1))
	return migrar(leidos)


## Se APARTA el archivo dañado (se mueve, no se copia): así la próxima escritura no lo copia encima del .bak bueno.
## Devuelve cierto si el archivo ya no está o quedó archivado (movido o copiado a un .corrupto).
func _apartar_si_danado(ruta: String) -> bool:
	if not FileAccess.file_exists(ruta):
		return true
	# v1.5 (revisión Codex): nunca se destruye nada. Si ya hay un .corrupto, el nuevo va a .corrupto.2, .3...; si no se
	# puede mover, se copia y se borra el original solo si la copia salió bien.
	var destino: String = _destino_corrupto(ruta)
	if DirAccess.rename_absolute(ruta, destino) == OK:
		return true
	if DirAccess.copy_absolute(ruta, destino) != OK:
		return false
	DirAccess.remove_absolute(ruta)
	return true


## Primer nombre libre para archivar: .corrupto, .corrupto.2, .corrupto.3...
static func _destino_corrupto(ruta: String) -> String:
	var destino: String = ruta + ".corrupto"
	var n: int = 2
	while FileAccess.file_exists(destino):
		destino = "%s.corrupto.%d" % [ruta, n]
		n += 1
	return destino


## v1.5: texto del archivo leído ENTERO en una sola lectura. "" si no existe o no se pudo leer. Lo que se carga es ESTA
## lectura (una sola, como en la v1.4).
func _texto_leido(ruta: String) -> String:
	var texto: Variant = _texto_completo(ruta)
	return String(texto) if texto != null else ""


static func _valido_o_vacio(leidos: Dictionary, valido: Callable) -> Dictionary:
	return leidos if bool(valido.call(leidos)) else {}


## v1.5 (revisión Codex): lee el archivo ENTERO una sola vez y decide con esa misma lectura: solo si salió completa
## y su contenido no es válido (`valido` sobre el JSON) se archiva. Un bloqueo (también por rango de bytes) o un
## desbloqueo entre dos lecturas nunca hace pasar por dañado un archivo bueno. Devuelve cierto si lo archivó.
func _archivar_si_sigue_danado(ruta: String, valido: Callable) -> bool:
	var texto: Variant = _texto_completo(ruta)
	if texto == null:
		return false
	if bool(valido.call(_json_de_texto(String(texto)))):
		return false
	var destino: String = _destino_corrupto(ruta)
	if DirAccess.rename_absolute(ruta, destino) != OK:
		return false
	# Comprobación después de moverlo: si lo movido es válido (otro programa, p. ej. la nube, lo reemplazó entre la
	# lectura y el renombrado), vuelve a su sitio. Archivar nunca esconde un archivo bueno.
	var movido: Variant = _texto_completo(destino)
	if movido != null and bool(valido.call(_json_de_texto(String(movido)))) and not FileAccess.file_exists(ruta):
		DirAccess.rename_absolute(destino, ruta)
		return false
	return true


## Al cargar, un principal que no sirvió (dañado, o bloqueado por otro programa) se aparta igual que en la v1.4, para
## que nada lo pise mientras se juega desde el .bak o en blanco. La v1.4 además lo borraba si no podía moverlo; la v1.5
## nunca borra y numera los .corrupto. (`_valido` queda por simetría con _archivar_si_sigue_danado.)
func _apartar_principal(ruta: String, _valido: Callable) -> void:
	_apartar_si_danado(ruta)


## Texto del archivo si se pudo leer entero; null si no existe o no se pudo (bloqueado).
static func _texto_completo(ruta: String) -> Variant:
	if not FileAccess.file_exists(ruta):
		return null
	var f: FileAccess = FileAccess.open(ruta, FileAccess.READ)
	if f == null:
		return null
	var largo: int = f.get_length()
	var bytes: PackedByteArray = f.get_buffer(largo)
	var error: Error = f.get_error()
	f.close()
	if bytes.size() != largo or (error != OK and error != ERR_FILE_EOF):
		return null
	return bytes.get_string_from_utf8()


## JSON del archivo si es un diccionario con versión válida; si no, {}.
func _leer_json(ruta: String) -> Dictionary:
	if not FileAccess.file_exists(ruta):
		return {}
	return _json_de_texto(FileAccess.get_file_as_string(ruta))


static func _json_de_texto(texto: String) -> Dictionary:
	var json: JSON = JSON.new()
	if json.parse(texto) != OK or not json.data is Dictionary:
		return {}
	var leidos: Dictionary = json.data
	var version: Variant = leidos.get("version")
	if not (version is int or version is float) or int(version) < 1 or int(version) > VERSION:
		return {}
	return leidos


## Contenido válido del archivo o {} (no existe, JSON roto, sin versión, versión futura o sin sus secciones).
func _leer_archivo(ruta: String) -> Dictionary:
	var leidos: Dictionary = _leer_json(ruta)
	return leidos if _es_guardado(leidos) else {}


## Un JSON válido pero truncado (p. ej. {"version": 2}) no vale. Desde la v6 el global ya no lleva el progreso.
static func _es_guardado(d: Dictionary) -> bool:
	if d.is_empty() or not d.get("ajustes") is Dictionary:
		return false
	return d.get("progreso") is Dictionary or int(d.get("version", 1)) >= 6


static func _es_archivo_ranura(d: Dictionary) -> bool:
	return not d.is_empty() and d.get("progreso") is Dictionary


## Escribe un guardado completo (progreso + ajustes) en `ruta`: lo usan las pruebas y las herramientas con archivos
## propios. El juego guarda con guardar().
func escribir(contenido: Dictionary, ruta: String = RUTA) -> Error:
	if not contenido.get("progreso") is Dictionary or not contenido.get("ajustes") is Dictionary:
		return ERR_INVALID_DATA
	var resultado: Error = _escribir_atomico(contenido, ruta, _es_guardado)
	if resultado == OK:
		guardado.emit(ruta)
	return resultado


## Escritura atómica: temporal completo en disco → el archivo anterior (si es válido) pasa a .bak → renombrado.
func _escribir_atomico(contenido: Dictionary, ruta: String, valido: Callable) -> Error:
	DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	var temporal: String = ruta + ".tmp"
	var archivo: FileAccess = FileAccess.open(temporal, FileAccess.WRITE)
	if archivo == null:
		return FileAccess.get_open_error()
	archivo.store_string(JSON.stringify(contenido, "\t", true, true))
	archivo.flush()
	var resultado: Error = archivo.get_error()
	archivo.close()
	if resultado != OK:
		DirAccess.remove_absolute(temporal)
		return resultado
	# El temporal ya está completo en disco: solo ahora el principal (si es válido) pasa a .bak. Uno dañado nunca pisa
	# el .bak bueno.
	if bool(valido.call(_leer_json(ruta))):
		DirAccess.copy_absolute(ruta, ruta + ".bak")
	else:
		# v1.5 (revisión Codex): uno que se lee entero y está dañado se archiva (.corrupto) en vez de perderse al
		# escribir encima. Si no se puede leer entero (bloqueado) o archivar, se sigue como en la v1.4.
		_archivar_si_sigue_danado(ruta, valido)
	# En Windows el renombrado falla si otro programa tiene el archivo abierto (antivirus, nube): se reintenta.
	for intento: int in range(RENOMBRAR_INTENTOS):
		if intento > 0:
			OS.delay_msec(RENOMBRAR_ESPERA_MS)
		resultado = DirAccess.rename_absolute(temporal, ruta)
		if resultado == OK:
			break
	if resultado != OK:
		DirAccess.remove_absolute(temporal)
	return resultado


## Guarda la ranura activa y el archivo global (cada uno solo si cambió).
func guardar() -> Error:
	if not persistir:
		return OK
	var resultado: Error = _escribir_ranura_activa(false)
	var global: Error = _escribir_global()
	if resultado == OK:
		resultado = global
	if resultado == OK:
		guardado.emit(ruta_global())
	return resultado


func _escribir_global() -> Error:
	var contenido: Dictionary = {}
	for clave: Variant in datos:
		if String(clave) != "progreso":
			contenido[clave] = datos[clave]
	contenido["version"] = VERSION
	contenido["ranura"] = ranura_campana
	if not contenido.get("ajustes") is Dictionary:
		return ERR_INVALID_DATA
	var ruta: String = ruta_global()
	var huella: String = JSON.stringify(contenido, "", true, true)
	if String(_huellas.get(ruta, "")) == huella and FileAccess.file_exists(ruta):
		return OK
	var resultado: Error = _escribir_atomico(contenido, ruta, _es_guardado)
	if resultado == OK:
		_huellas[ruta] = huella
	return resultado


## Progreso que va al archivo de la ranura. En una campaña normal con el MODO PRUEBA activo es la FOTO real de antes
## (lo "con todo" nunca toca la campaña); en la ranura PRUEBA va tal cual.
static func progreso_real(p: Dictionary, id: String) -> Dictionary:
	if id == RANURA_PRUEBA or not ModoPrueba.en_progreso(p):
		return p
	var foto: Variant = (p[DatosCodigoPrueba.CLAVE_FOTO] as Dictionary).get("foto")
	if foto is Dictionary:
		return foto as Dictionary
	var limpio: Dictionary = p.duplicate(true)
	limpio.erase(DatosCodigoPrueba.CLAVE_FOTO)
	return limpio


static func _huella_ranura(p: Dictionary, m: Dictionary) -> String:
	return JSON.stringify({"p": p, "t": int(float(m.get("tiempo", 0.0)))}, "", true, true)


func _escribir_ranura_activa(forzar: bool) -> Error:
	var p: Variant = datos.get("progreso")
	if not p is Dictionary:
		return ERR_INVALID_DATA
	var real: Dictionary = progreso_real(p as Dictionary, ranura)
	var ruta: String = ruta_ranura(ranura)
	var existe: bool = FileAccess.file_exists(ruta)
	# Una ranura sin crear no gana archivo hasta que haya algo que guardar (el menú la sigue enseñando vacía).
	if not existe and not forzar and not _creada and ranura != RANURA_PRUEBA and not tiene_progreso(real):
		return OK
	var huella: String = _huella_ranura(real, meta)
	if existe and not forzar and String(_huellas.get(ruta, "")) == huella:
		return OK
	var ahora: int = int(Time.get_unix_time_from_system())
	if int(meta.get("creada", 0)) <= 0:
		meta["creada"] = ahora
	if not forzar or int(meta.get("fecha", 0)) <= 0:
		meta["fecha"] = ahora
	var resultado: Error = _escribir_atomico({"version": VERSION, "ranura": ranura, "progreso": real, "meta": meta},
		ruta, _es_archivo_ranura)
	if resultado == OK:
		_huellas[ruta] = huella
		_creada = true
	return resultado


# --- Almacén de ranuras (disco, o memoria si no se persiste) ---------------------------------------------------------

func _almacen_existe(id: String) -> bool:
	if not persistir:
		return _memoria.has(id)
	return FileAccess.file_exists(ruta_ranura(id)) or FileAccess.file_exists(ruta_ranura(id) + ".bak")


## {progreso (normalizado), meta} de la ranura, o {} si no existe o no se puede leer (dañada sin .bak).
func _almacen_leer(id: String) -> Dictionary:
	var crudo: Dictionary = {}
	if not persistir:
		if not _memoria.has(id):
			return {}
		crudo = (_memoria[id] as Dictionary).duplicate(true)
	else:
		var ruta: String = ruta_ranura(id)
		# v1.5: una sola lectura completa (como la v1.4); si no sirve, se aparta y se prueba el .bak.
		crudo = _json_de_texto(_texto_leido(ruta))
		if not _es_archivo_ranura(crudo):
			var habia: bool = FileAccess.file_exists(ruta)
			_apartar_principal(ruta, _es_archivo_ranura)
			crudo = _json_de_texto(_texto_leido(ruta + ".bak"))
			if not _es_archivo_ranura(crudo):
				# v1.5 (B-055): ni el archivo ni su copia sirven. Se apartan los dos (.corrupto, nunca se destruyen) y la
				# ranura queda libre de verdad; antes seguía contando como ocupada y "cargarla" abría una campaña en blanco.
				if FileAccess.file_exists(ruta + ".bak"):
					habia = true
					# Solo se archiva si se pudo leer entero y está dañado (uno bloqueado no está dañado: se queda).
					_archivar_si_sigue_danado(ruta + ".bak", _es_archivo_ranura)
				if habia and not id in ranuras_danadas:
					ranuras_danadas.append(id)
				return {}
			if habia and not id in ranuras_recuperadas:
				ranuras_recuperadas.append(id)
	var p: Dictionary = crudo["progreso"]
	if int(crudo.get("version", VERSION)) < 5:
		Progreso.migrar_campana_lineal(p)
	return {"progreso": Progreso.normalizar(p), "meta": _meta_normal(crudo.get("meta"))}


func _almacen_escribir(id: String, p: Dictionary, m: Dictionary) -> Error:
	if not persistir:
		_memoria[id] = {"progreso": p.duplicate(true), "meta": m.duplicate(true)}
		return OK
	var resultado: Error = _escribir_atomico({"version": VERSION, "ranura": id, "progreso": p, "meta": m}, ruta_ranura(id),
		_es_archivo_ranura)
	if resultado == OK:
		_huellas.erase(ruta_ranura(id))
	return resultado


## Mueve la ranura a la papelera (con fecha): nada se destruye.
func _almacen_tirar(id: String) -> Error:
	if not persistir:
		if _memoria.has(id):
			_papelera_memoria.append({"ranura": id, "contenido": _memoria[id]})
			_memoria.erase(id)
		return OK
	var ruta: String = ruta_ranura(id)
	_huellas.erase(ruta)
	if not FileAccess.file_exists(ruta) and not FileAccess.file_exists(ruta + ".bak"):
		return OK
	var carpeta: String = ruta_papelera()
	DirAccess.make_dir_recursive_absolute(carpeta)
	var sello: String = Time.get_datetime_string_from_system().replace("-", "").replace(":", "").replace("T", "_")
	var base: String = carpeta.path_join("ranura_%s_%s" % [id, sello])
	var destino: String = base
	var n: int = 2
	while FileAccess.file_exists(destino + ".save") or FileAccess.file_exists(destino + ".save.bak"):
		destino = "%s_%d" % [base, n]
		n += 1
	var resultado: Error = OK
	if FileAccess.file_exists(ruta):
		resultado = DirAccess.rename_absolute(ruta, destino + ".save")
	if resultado == OK and FileAccess.file_exists(ruta + ".bak"):
		resultado = DirAccess.rename_absolute(ruta + ".bak", destino + ".save.bak")
	return resultado


# --- Ranuras: lo que usa el menú ------------------------------------------------------------------------------------

## ¿Este progreso tiene algo que valga un archivo? (créditos, mejoras, misiones, Núcleos, escenas vistas, compras)
static func tiene_progreso(p: Dictionary) -> bool:
	if int(p.get("creditos", 0)) > 0:
		return true
	var mejoras: Dictionary = p.get("mejoras", {}) if p.get("mejoras") is Dictionary else {}
	for rama: String in DatosMejoras.RAMAS:
		if int(mejoras.get(rama, 0)) > 0:
			return true
	for id: StringName in DatosCampana.ORDEN:
		if Progreso.completada(p, id):
			return true
	if Progreso.total_nucleos(p) > 0:
		return true
	for clave: String in ["cinematicas_vistas", "derrotados"]:
		if p.get(clave) is Array and not (p[clave] as Array).is_empty():
			return true
	return p.get("naves") is Array and (p["naves"] as Array).size() > 1


func _activa_empezada() -> bool:
	return _creada or (ranura != RANURA_PRUEBA and tiene_progreso(progreso_real(datos["progreso"] as Dictionary, ranura)))


func existe_ranura(id: String) -> bool:
	return (id == ranura and _activa_empezada()) or _almacen_existe(id)


## Consulta para el menú: un archivo ilegible reserva la ranura, pero no ofrece una campaña para continuar.
## Lee el principal y, si hace falta, el respaldo sin mover archivos ni cambiar la ranura activa.
func puede_continuar_ranura(id: String) -> bool:
	if id == ranura:
		return _activa_empezada()
	if not _almacen_existe(id):
		return false
	if not persistir:
		return true
	var ruta: String = ruta_ranura(id)
	return _es_archivo_ranura(_json_de_texto(_texto_leido(ruta))) \
		or _es_archivo_ranura(_json_de_texto(_texto_leido(ruta + ".bak")))


## ¿Hay alguna campaña normal empezada? (el menú enseña "Continuar")
func hay_campanas() -> bool:
	for id: String in RANURAS:
		if puede_continuar_ranura(id):
			return true
	return false


## Primera ranura de campaña vacía ("" si las cuatro están ocupadas).
func ranura_libre() -> String:
	for id: String in RANURAS:
		if not existe_ranura(id):
			return id
	return ""


## Ficha de una ranura para el menú: {id, vacia, prueba, activa, progreso, meta}. No cambia la ranura activa.
func resumen(id: String) -> Dictionary:
	var ficha: Dictionary = {"id": id, "vacia": true, "prueba": id == RANURA_PRUEBA, "activa": id == ranura,
		"progreso": {}, "meta": _meta_nueva()}
	if not existe_ranura(id):
		return ficha
	if id == ranura:
		if not _activa_empezada():
			return ficha
		ficha["progreso"] = progreso_real(datos["progreso"] as Dictionary, id)
		ficha["meta"] = meta
	else:
		var leida: Dictionary = _almacen_leer(id)
		if leida.is_empty():
			return ficha
		ficha["progreso"] = leida["progreso"]
		ficha["meta"] = leida["meta"]
	ficha["vacia"] = false
	return ficha


## Carga la ranura `id` como activa (si está vacía empieza una campaña nueva en ella). La anterior se guarda antes.
func usar_ranura(id: String) -> bool:
	if not es_ranura(id):
		return false
	if id == ranura:
		# Ya es la activa: no se relee (en memoria puede haber cambios aún sin archivo).
		_creada = true
		if id == RANURA_PRUEBA and not ModoPrueba.activo():
			ModoPrueba.activar(null)
		guardar()
		ranura_cambiada.emit(id)
		return true
	_guardar_activa_antes_de_cambiar()
	ModoPrueba.olvidar()
	ranura = id
	if id != RANURA_PRUEBA:
		ranura_campana = id
	_cargar_ranura_activa()
	_creada = true
	if id == RANURA_PRUEBA:
		# La ranura PRUEBA siempre se abre con el código puesto (todo desbloqueado, sin récords ni logros).
		ModoPrueba.activar(null)
	guardar()
	ranura_cambiada.emit(id)
	return true


## Empieza una campaña nueva en una ranura VACÍA y la deja activa. false si está ocupada (antes hay que borrarla).
func crear_ranura(id: String) -> bool:
	if not es_ranura(id) or existe_ranura(id):
		return false
	return usar_ranura(id)


## Copia una campaña a otra ranura de campaña. Lo que hubiera en el destino pasa a la papelera.
func copiar_ranura(origen: String, destino: String) -> Error:
	if not origen in RANURAS or not destino in RANURAS or origen == destino or not existe_ranura(origen):
		return ERR_INVALID_PARAMETER
	_guardar_activa_antes_de_cambiar()
	var fuente: Dictionary = {}
	if origen == ranura:
		fuente = {"progreso": progreso_real(datos["progreso"] as Dictionary, origen), "meta": meta}
	else:
		fuente = _almacen_leer(origen)
	if fuente.is_empty():
		return ERR_FILE_CANT_READ
	if _almacen_existe(destino):
		var tirada: Error = _almacen_tirar(destino)
		if tirada != OK:
			return tirada
	var resultado: Error = _almacen_escribir(destino, (fuente["progreso"] as Dictionary).duplicate(true),
		(fuente["meta"] as Dictionary).duplicate(true))
	if resultado == OK and destino == ranura:
		# Se copió encima de la activa: lo que hay en memoria ya no vale.
		ModoPrueba.olvidar()
		_cargar_ranura_activa()
		ranura_cambiada.emit(ranura)
	return resultado


## "Borra" una ranura: su archivo pasa a la papelera. Si era la activa, queda activa otra campaña (o una vacía).
func borrar_ranura(id: String) -> Error:
	if not es_ranura(id) or not existe_ranura(id):
		return ERR_INVALID_PARAMETER
	if id == ranura:
		_guardar_activa_antes_de_cambiar()
	var resultado: Error = _almacen_tirar(id)
	if resultado != OK:
		return resultado
	if id == ranura:
		ModoPrueba.olvidar()
		_creada = false
		var otra: String = ranura_campana if id == RANURA_PRUEBA else ""
		if otra.is_empty():
			var mejor: int = -1
			for candidata: String in RANURAS:
				if candidata != id and _almacen_existe(candidata):
					var fecha: int = int((_almacen_leer(candidata).get("meta", {}) as Dictionary).get("fecha", 0))
					if fecha > mejor:
						mejor = fecha
						otra = candidata
		if otra.is_empty():
			otra = id
		ranura = otra
		if otra != RANURA_PRUEBA:
			ranura_campana = otra
		_cargar_ranura_activa()
		if persistir:
			_escribir_global()
		ranura_cambiada.emit(ranura)
	return OK


## Antes de soltar la ranura activa: al disco, o a la memoria si no se persiste (pruebas y bot).
func _guardar_activa_antes_de_cambiar() -> void:
	if persistir:
		guardar()
		return
	var p: Variant = datos.get("progreso")
	if p is Dictionary and (_creada or ranura == RANURA_PRUEBA or tiene_progreso(progreso_real(p as Dictionary, ranura))):
		_memoria[ranura] = {"progreso": progreso_real(p as Dictionary, ranura).duplicate(true), "meta": meta.duplicate(true)}


## Tiempo jugado de la ranura activa (lo suma el flujo de juego mientras hay una misión en vuelo).
func sumar_tiempo(segundos: float) -> void:
	if segundos > 0.0:
		meta["tiempo"] = float(meta.get("tiempo", 0.0)) + segundos


# --- Migración -------------------------------------------------------------------------------------------------------

## Lleva un guardado de cualquier versión anterior a la actual y completa lo que falte.
func migrar(leidos: Dictionary) -> Dictionary:
	var base: Dictionary = nuevo()
	var version: int = int(leidos.get("version", 1))
	for seccion: String in ["progreso", "ajustes"]:
		if not leidos.get(seccion) is Dictionary:
			leidos[seccion] = base[seccion]
	if version < 2:
		# v1: "arcade" era una lista sin dificultad → tabla de Normal.
		var progreso: Dictionary = leidos["progreso"]
		if progreso.get("arcade") is Array:
			progreso["arcade"] = {"normal": progreso["arcade"]}
	# v2 -> v3: solo campos nuevos con su valor por defecto (los pone Progreso.normalizar, que también recalcula
	# pinturas y fichas de galería que ya se hubieran ganado con el progreso guardado).
	# v1.1: la casilla "pantalla_completa" de la v1 desaparece; todos pasan al modo de ventana por defecto (sin bordes).
	(leidos["ajustes"] as Dictionary).erase("pantalla_completa")
	(leidos["ajustes"] as Dictionary).merge(base["ajustes"])
	if version < 5:
		# v4 -> v5 (campaña lineal): antes se podía elegir cualquier misión; lo completado y su siguiente siguen abiertos.
		var prog_v4: Dictionary = leidos["progreso"]
		# Si se cerró en MODO PRUEBA, la foto real es la que se migra (normalizar la restaura después).
		var foto_v4: Variant = null
		if prog_v4.get(DatosCodigoPrueba.CLAVE_FOTO) is Dictionary:
			foto_v4 = (prog_v4[DatosCodigoPrueba.CLAVE_FOTO] as Dictionary).get("foto")
		if foto_v4 is Dictionary:
			Progreso.migrar_campana_lineal(foto_v4 as Dictionary)
		Progreso.migrar_campana_lineal(prog_v4)
	# v5 -> v6 (ranuras): el progreso sale del archivo global a su ranura (lo hace cargar(): aquí no cambia de forma).
	leidos["progreso"] = Progreso.normalizar(leidos["progreso"])
	leidos["version"] = VERSION
	return leidos
