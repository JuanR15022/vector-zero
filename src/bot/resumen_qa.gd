extends SceneTree
## Resumen de tools/qa_bot.sh (fase 7): junta los informes parciales del bot `<dir>/partes/<mision>__<categoria>__s<semilla>.json`
## en `<dir>/bot-<mision>.json`, imprime la tabla y sale con 1 si algo falla: partidas que faltan (cuelgue/timeout/caída),
## partidas que no terminan, eventos "fuera de volumen" o "dentro de geometría", o errores de script/motor registrados.
## Uso: godot --headless --path . -s res://src/bot/resumen_qa.gd -- --dir=logs/qa --misiones="m1 m2" --partidas=20 [--extras=0]
## Categorías: normal (N semillas, cuenta para el balance), dificil (3), pesadilla (1), vuelo_libre (1), arcade (1).
## "Terminar": campaña, Difícil, Pesadilla y vuelo libre = completada; arcade = completada o sin vidas (fin de partida),
## nunca por el tiempo máximo del bot.
## Fase 9C: `--modos-extra=N` añade "infinito" y "asalto" (categoría "extra", N semillas): terminan al ganar o al quedarse
## sin vidas (el Infinito siempre acaba así); no cuentan para la tabla de campaña.

const CATEGORIAS: Array[String] = ["normal", "dificil", "pesadilla", "vuelo_libre", "arcade", "extra"]
const EXTRAS: Dictionary = {"dificil": 3, "pesadilla": 1, "vuelo_libre": 1, "arcade": 1}
## Objetivo de balance (docs/tareas/fase7-pulido-balance.md): muertes medias máximas en Normal y minutos por misión.
const OBJETIVO_MUERTES: Dictionary = {"m1": 1.0, "m2": 1.0, "m3": 3.0, "m4": 3.0, "m5": 6.0, "m6": 6.0}
const MINUTOS: Vector2 = Vector2(9.0, 15.0)
const CAMPANA_MINUTOS: Vector2 = Vector2(60.0, 90.0)

var _fallos: PackedStringArray = PackedStringArray()


func _init() -> void:
	var dir: String = "res://logs/qa"
	var misiones: PackedStringArray = PackedStringArray(["m1", "m2", "m3", "m4", "m5", "m6"])
	var partidas: int = 20
	var extras: bool = true
	var modos_extra: int = 0
	for argumento: String in OS.get_cmdline_user_args():
		var valor: String = argumento.get_slice("=", 1)
		if argumento.begins_with("--dir="):
			dir = valor if valor.is_absolute_path() else "res://" + valor
		elif argumento.begins_with("--misiones="):
			misiones = valor.split(" ", false)
		elif argumento.begins_with("--partidas="):
			partidas = maxi(1, valor.to_int())
		elif argumento.begins_with("--extras="):
			extras = valor != "0"
		elif argumento.begins_with("--modos-extra="):
			modos_extra = maxi(0, valor.to_int())
	if modos_extra > 0:
		for modo: StringName in DatosModoExtra.MODOS:
			misiones.append(String(modo))
	var filas: PackedStringArray = PackedStringArray()
	var extra_filas: PackedStringArray = PackedStringArray()
	var campana_s: float = 0.0
	var campana_creditos: float = 0.0
	for mision: String in misiones:
		var grupos: Dictionary = _leer(dir, mision)
		var salida: Dictionary = {"version": 1, "mision": mision, "fecha": Time.get_datetime_string_from_system(), "categorias": {}}
		for categoria: String in CATEGORIAS:
			var es_modo: bool = StringName(mision) in DatosModoExtra.MODOS
			var esperadas: int = partidas if categoria == "normal" else (int(EXTRAS.get(categoria, 0)) if extras else 0)
			if es_modo or categoria == "extra":
				esperadas = modos_extra if es_modo and categoria == "extra" else 0
			if esperadas == 0 and not grupos.has(categoria):
				continue
			var lista: Array = grupos.get(categoria, [])
			var r: Dictionary = _resumir(mision, categoria, lista, esperadas)
			(salida["categorias"] as Dictionary)[categoria] = {"resumen": r, "partidas": lista}
			if categoria == "normal":
				campana_s += float(r["tiempo_medio"])
				campana_creditos += float(r["creditos_medio"])
				var ok_muertes: bool = float(r["muertes_media"]) <= float(OBJETIVO_MUERTES.get(mision, 99.0))
				var minutos: float = float(r["tiempo_medio"]) / 60.0
				var ok_tiempo: bool = minutos >= MINUTOS.x and minutos <= MINUTOS.y
				filas.append("| %s | %d/%d | %.2f | %d | %.2f (%d; %d de %d partidas) | %.0f s (%.1f min) | %s | %d | %d | %d | %.0f | %s |" % [mision,
					int(r["completadas"]), esperadas, float(r["muertes_media"]), int(r["muertes_max"]),
					float(r["derrotas_media"]), int(r["derrotas_max"]), int(r["partidas_con_derrota"]), int(r["partidas"]),
					float(r["tiempo_medio"]), minutos, String(r["medallas"]), int(r["fuera_volumen"]),
					int(r["dentro_geometria"]), int(r["errores"]), float(r["creditos_medio"]),
					("sí" if ok_muertes else "NO (muertes)") + (", sí" if ok_tiempo else ", NO (tiempo)")])
			else:
				extra_filas.append("| %s | %s | %d/%d | %.2f | %d | %.2f | %.0f s | %s | %d | %d | %d |" % [mision, categoria,
					int(r["terminadas"]), esperadas, float(r["muertes_media"]), int(r["muertes_max"]), float(r["derrotas_media"]),
					float(r["tiempo_medio"]), String(r["medallas"]), int(r["fuera_volumen"]),
					int(r["dentro_geometria"]), int(r["errores"])])
		var archivo: FileAccess = FileAccess.open("%s/bot-%s.json" % [dir, mision], FileAccess.WRITE)
		if archivo != null:
			archivo.store_string(JSON.stringify(salida, "\t"))
			archivo.close()
	print("")
	print("== Tabla QA del bot (Normal, nave base sin mejoras, %d semillas) ==" % partidas)
	print("| Misión | Completadas | Muertes media | Muertes máx. | Derrotas media (máx.; partidas con derrota) | Tiempo medio | Medallas (oro/plata/bronce/sin) | Fuera de volumen | Dentro de geometría | Errores | Créditos medios | Objetivo (muertes, tiempo) |")
	print("|---|---|---|---|---|---|---|---|---|---|---|---|")
	for fila: String in filas:
		print(fila)
	var campana_min: float = campana_s / 60.0
	print("| **Campaña** | | | | | %.0f s (%.1f min) | | | | | %.0f | %s |" % [campana_s, campana_min, campana_creditos,
		"sí" if campana_min >= CAMPANA_MINUTOS.x and campana_min <= CAMPANA_MINUTOS.y else "NO (60-90 min)"])
	if not extra_filas.is_empty():
		print("")
		print("== Corridas informativas (deben terminar; sin límite de muertes) ==")
		print("| Misión | Modo | Terminadas | Muertes media | Muertes máx. | Derrotas media | Tiempo medio | Medallas | Fuera | Dentro | Errores |")
		print("|---|---|---|---|---|---|---|---|---|---|---|")
		for fila: String in extra_filas:
			print(fila)
	print("")
	if _fallos.is_empty():
		print("QA BOT OK")
		quit(0)
	else:
		for fallo: String in _fallos:
			print("QA FALLA: ", fallo)
		quit(1)


## Informes parciales de una misión agrupados por categoría: {categoria: [partidas]} (cada partida con "errores_informe").
func _leer(dir: String, mision: String) -> Dictionary:
	var grupos: Dictionary = {}
	var partes: String = dir + "/partes"
	var archivos: PackedStringArray = DirAccess.get_files_at(partes)
	archivos.sort()
	for nombre: String in archivos:
		if not nombre.ends_with(".json") or not nombre.begins_with(mision + "__"):
			continue
		var categoria: String = nombre.get_slice("__", 1)
		var texto: String = FileAccess.get_file_as_string(partes + "/" + nombre)
		var informe: Variant = JSON.parse_string(texto)
		if not informe is Dictionary:
			_fallos.append("%s: informe ilegible %s" % [mision, nombre])
			continue
		var errores: Array = (informe as Dictionary).get("errores", [])
		var lista: Array = grupos.get(categoria, [])
		for partida: Variant in (informe as Dictionary).get("partidas", []):
			var copia: Dictionary = (partida as Dictionary).duplicate(true)
			copia["informe"] = nombre
			lista.append(copia)
		# Los errores se cuentan por informe (proceso de Godot): se anotan en la primera partida del informe.
		if not errores.is_empty():
			_fallos.append("%s %s: %d errores registrados en %s (p. ej. %s)" % [mision, categoria, errores.size(), nombre,
				String(errores[0])])
			if not lista.is_empty():
				(lista[lista.size() - 1] as Dictionary)["errores_informe"] = errores.size()
		grupos[categoria] = lista
	return grupos


func _resumir(mision: String, categoria: String, lista: Array, esperadas: int) -> Dictionary:
	var completadas: int = 0
	var terminadas: int = 0
	var muertes: int = 0
	var muertes_max: int = 0
	# v1.4: derrotas (quedarse sin naves en campaña; el bot sigue desde el punto de control) aparte de las muertes.
	var derrotas: int = 0
	var derrotas_max: int = 0
	var con_derrota: int = 0
	var tiempo: float = 0.0
	var fuera: int = 0
	var dentro: int = 0
	var errores: int = 0
	var creditos: float = 0.0
	var medallas: Dictionary = {"oro": 0, "plata": 0, "bronce": 0, "-": 0}
	for valor: Variant in lista:
		var p: Dictionary = valor
		var completada: bool = bool(p.get("completada", false))
		completadas += 1 if completada else 0
		var fin_arcade: bool = categoria in ["arcade", "extra"] and int(p.get("vidas", -1)) == 0
		var termino: bool = completada or fin_arcade
		terminadas += 1 if termino else 0
		if not termino:
			_fallos.append("%s %s semilla %d: no terminó (tramo %d/%d, %.0f s, %d muertes)" % [mision, categoria,
				int(p.get("semilla", 0)), int(p.get("tramo", 0)) + 1, int(p.get("tramos", 0)), float(p.get("tiempo", 0.0)),
				int(p.get("muertes", 0))])
		var m: int = int(p.get("muertes", 0))
		muertes += m
		muertes_max = maxi(muertes_max, m)
		var dd: int = int(p.get("derrotas", 0))
		derrotas += dd
		derrotas_max = maxi(derrotas_max, dd)
		con_derrota += 1 if dd > 0 else 0
		tiempo += float(p.get("tiempo", 0.0))
		var f: int = int(p.get("fuera_volumen", 0))
		var d: int = int(p.get("dentro_geometria", 0))
		fuera += f
		dentro += d
		if f + d > 0:
			_fallos.append("%s %s semilla %d: %d fuera de volumen, %d dentro de geometría" % [mision, categoria,
				int(p.get("semilla", 0)), f, d])
		errores += int(p.get("errores_informe", 0))
		creditos += float((p.get("creditos", {}) as Dictionary).get("total", 0))
		var medalla: String = String(p.get("medalla", ""))
		medalla = medalla if medallas.has(medalla) else "-"
		medallas[medalla] = int(medallas[medalla]) + 1
	if lista.size() < esperadas:
		_fallos.append("%s %s: %d de %d partidas sin informe (cuelgue, timeout o caída: ver logs/qa/partes)" % [mision,
			categoria, esperadas - lista.size(), esperadas])
	var n: float = maxf(1.0, float(lista.size()))
	return {
		"partidas": lista.size(), "esperadas": esperadas, "completadas": completadas, "terminadas": terminadas,
		"muertes_media": snappedf(float(muertes) / n, 0.01), "muertes_max": muertes_max,
		"derrotas_media": snappedf(float(derrotas) / n, 0.01), "derrotas_max": derrotas_max, "partidas_con_derrota": con_derrota,
		"tiempo_medio": snappedf(tiempo / n, 0.1), "fuera_volumen": fuera, "dentro_geometria": dentro, "errores": errores,
		"creditos_medio": snappedf(creditos / n, 1.0),
		"medallas": "%d/%d/%d/%d" % [int(medallas["oro"]), int(medallas["plata"]), int(medallas["bronce"]), int(medallas["-"])],
	}
