extends RefCounted
## Pruebas de las fichas de la galería (GDD §10.3: 3 naves, 10 enemigos, 6 jefes; se desbloquean al derrotar la
## unidad o con 5 / 15 / 30 Núcleos) y de las iniciales del récord arcade.

const Base: GDScript = preload("res://tests/test_enemigos.gd")


func test_diecinueve_fichas(_arbol: SceneTree) -> String:
	var clases: Dictionary = {&"nave": 0, &"enemigo": 0, &"jefe": 0}
	for id: StringName in DatosGaleria.ORDEN:
		var f: Dictionary = DatosGaleria.ficha(id)
		if f.is_empty():
			return "%s sin ficha" % id
		clases[f["clase"]] = int(clases[f["clase"]]) + 1
		if f["clase"] == &"enemigo" and not DatosEnemigos.TIPOS.has(id):
			return "%s no es un tipo de enemigo" % id
		if f["clase"] == &"jefe" and not DatosJefes.JEFES.has(id):
			return "%s no es un jefe" % id
	# v1.2: 10 enemigos del GDD + 5 nuevos (paquete P).
	if clases != {&"nave": 6, &"enemigo": 15, &"jefe": 6}:
		return "reparto de fichas incorrecto: %s" % str(clases)
	return ""


func test_derrotar_desbloquea(_arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	Progreso.actualizar_naves(p)
	if not Progreso.ficha_galeria_desbloqueada(p, &"vector") or Progreso.ficha_galeria_desbloqueada(p, &"caza"):
		return "al empezar: Albatros sí, enemigos no"
	# Cuenta aunque la misión se pierda (y en arcade).
	Progreso.registrar(p, {"mision": "m1", "modo": "arcade", "completada": false, "derrotados": ["caza", "j1"]})
	if not Progreso.ficha_galeria_desbloqueada(p, &"caza") or not Progreso.ficha_galeria_desbloqueada(p, &"j1"):
		return "derrotar no desbloquea la ficha"
	if Progreso.ficha_galeria_desbloqueada(p, &"espectro") or Progreso.ficha_galeria_desbloqueada(p, &"cernicalo"):
		return "desbloquea fichas no ganadas"
	return ""


func test_nucleos_desbloquean_por_escalones(_arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	var ids: Array[String] = ["m1", "m2", "m3", "m4", "m5", "m6"]
	var esperado: Array = [[&"cernicalo", &"espectro"], [&"espectro", &"j6"], [&"j6", &""]]
	var hasta: Array[int] = [1, 3, 6]
	var hecho: int = 0
	for paso: int in range(hasta.size()):
		while hecho < hasta[paso]:
			Progreso.registrar(p, {"mision": ids[hecho], "modo": "vuelo_libre", "nucleos": [1, 2, 3, 4, 5]})
			hecho += 1
		var si: StringName = esperado[paso][0]
		var no: StringName = esperado[paso][1]
		if not Progreso.ficha_galeria_desbloqueada(p, si):
			return "%d Núcleos no desbloquean %s" % [Progreso.total_nucleos(p), si]
		if no != &"" and Progreso.ficha_galeria_desbloqueada(p, no):
			return "%d Núcleos ya desbloquean %s" % [Progreso.total_nucleos(p), no]
	return ""


func test_mision_registra_derrotados(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var caza: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, Base.lejos(mision, 2)), 0)
	caza.salud.recibir(Base.golpe(1000.0))
	var error: String = ""
	if not "caza" in mision.derrotados:
		error = "la misión no anota el tipo derrotado"
	Base.cerrar(arbol, mision)
	return error


func test_iniciales_del_record(_arbol: SceneTree) -> String:
	if Progreso.limpiar_iniciales("a-b c") != "ABC" or Progreso.limpiar_iniciales("ABCD") != "" or Progreso.limpiar_iniciales("Ñ1") != "":
		return "limpieza de iniciales incorrecta"
	var corrida: Arcade = Arcade.new()
	if String(corrida.entrada_record("jj7")["iniciales"]) != "JJ7" or String(corrida.entrada_record("??")["iniciales"]) != "VZ0":
		return "la entrada del récord no limpia las iniciales"
	var p: Dictionary = Progreso.nuevo()
	var puesto: int = Progreso.registrar_record(p, corrida.entrada_record())
	if not Progreso.poner_iniciales(p, &"normal", puesto, "xyz") or String(Progreso.records(p, &"normal")[puesto]["iniciales"]) != "XYZ":
		return "no se cambian las iniciales del récord"
	if String(p["iniciales"]) != "XYZ" or Progreso.poner_iniciales(p, &"normal", 5, "ABC") or Progreso.poner_iniciales(p, &"normal", puesto, "!!"):
		return "no recuerda las iniciales o acepta una posición/iniciales inválidas"
	return ""
