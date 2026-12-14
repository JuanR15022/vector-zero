extends RefCounted
## Pruebas de las dificultades (GDD §9): multiplicadores, curación entre tramos y efecto en la nave.


func test_tabla_del_gdd(_arbol: SceneTree) -> String:
	var esperado: Dictionary = {
		&"normal": [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.35],
		&"dificil": [1.35, 1.45, 1.18, 1.2, 1.2, 1.25, 1.35, 0.15],
		&"pesadilla": [1.75, 2.0, 1.32, 1.35, 1.45, 1.6, 1.75, 0.0],
	}
	var claves: Array[String] = ["vida", "dano", "velocidad_bala", "cadencia", "espera_escudo", "puntaje", "creditos", "curacion_tramo"]
	var antes: StringName = Juego.dificultad
	var error: String = ""
	for nivel: StringName in esperado:
		Juego.dificultad = nivel
		var valores: Array = esperado[nivel]
		for i: int in range(claves.size()):
			if not is_equal_approx(Juego.factor(StringName(claves[i])), float(valores[i])):
				error = "%s / %s = %f" % [nivel, claves[i], Juego.factor(StringName(claves[i]))]
	Juego.dificultad = antes
	if error.is_empty() and DatosDificultad.nivel(&"inexistente") != DatosDificultad.NIVELES[&"normal"]:
		error = "una dificultad desconocida no cae en Normal"
	return error


func test_efecto_en_la_nave(_arbol: SceneTree) -> String:
	var antes: StringName = Juego.dificultad
	var modo: StringName = Juego.modo
	Juego.modo = &"arcade"
	Juego.dificultad = &"normal"
	var normal: float = float(Juego.datos_nave()["escudo_espera"])
	Juego.dificultad = &"pesadilla"
	var pesadilla: float = float(Juego.datos_nave()["escudo_espera"])
	Juego.dificultad = antes
	Juego.modo = modo
	if not is_equal_approx(pesadilla, normal * 1.45):
		return "la demora de recarga del escudo no escala con la dificultad: %f vs %f" % [pesadilla, normal]
	return ""
