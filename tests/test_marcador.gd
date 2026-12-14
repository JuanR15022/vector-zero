extends RefCounted
## Pruebas de puntaje y combo (Marcador, GDD §3.3).


func test_combo_multiplica_y_caduca(_arbol: SceneTree) -> String:
	var marcador: Marcador = Marcador.new()
	marcador.derribo(100)
	marcador.derribo(100)
	if marcador.puntos != 200 or marcador.multiplicador() != 1.0:
		return "los dos primeros derribos no van x1: %d" % marcador.puntos
	marcador.derribo(100)
	if marcador.multiplicador() != 1.5 or marcador.puntos != 350:
		return "el tercer derribo debe ir x1,5: %d" % marcador.puntos
	marcador.avanzar(DatosPuntaje.VENTANA_RAIL - 0.1)
	marcador.derribo(100)
	if marcador.combo != 4:
		return "el combo se rompe dentro de la ventana"
	marcador.avanzar(DatosPuntaje.VENTANA_RAIL + 0.1)
	if marcador.combo != 0 or marcador.multiplicador() != 1.0:
		return "el combo no caduca"
	if marcador.combo_max != 4 or marcador.derribos != 4:
		return "combo máximo o derribos mal contados"
	marcador.ventana_base = DatosPuntaje.VENTANA_ARENA
	marcador.derribo(100)
	marcador.avanzar(DatosPuntaje.VENTANA_RAIL + 0.5)
	if marcador.combo != 1:
		return "la arena no usa su ventana de 6 s"
	return ""


func test_multiplicador_tope_y_penalizaciones(_arbol: SceneTree) -> String:
	var marcador: Marcador = Marcador.new()
	for i: int in range(40):
		marcador.derribo(10)
	if marcador.multiplicador() != 5.0:
		return "el multiplicador no llega a x5: %f" % marcador.multiplicador()
	marcador.golpe_casco()
	if marcador.combo != 20:
		return "el daño al casco no divide la cadena: %d" % marcador.combo
	var antes_ventana: float = marcador.ventana
	marcador.golpe_escudo()
	if not is_equal_approx(marcador.ventana, antes_ventana - DatosPuntaje.RECORTE_ESCUDO):
		return "el daño al escudo no recorta la ventana"
	marcador.romper_combo()
	marcador.bono(50)
	marcador.bono(-20)
	var antes: int = marcador.puntos
	marcador.derribo(10)
	if marcador.puntos != antes + 10:
		return "tras romper el combo no vuelve a x1"
	marcador.desvio()
	if marcador.combo != 3 or marcador.puntos != antes + 10 + 150:
		return "el desvío perfecto no suma +2 a la cadena y 100 base: combo %d" % marcador.combo
	return ""
