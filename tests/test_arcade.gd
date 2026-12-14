extends RefCounted
## Pruebas del modo arcade y la tabla de récords (GDD §10.1): vidas, vidas extra, fin de corrida y top 10 por dificultad.


func test_vidas_y_vidas_extra(_arbol: SceneTree) -> String:
	var corrida: Arcade = Arcade.new(&"normal", &"vector")
	if corrida.vidas != 3 or corrida.mision != &"m1":
		return "la corrida no empieza en M1 con 3 vidas"
	if corrida.sumar(149999) != 0 or corrida.vidas != 3:
		return "vida extra antes de 150.000"
	if corrida.sumar(1) != 1 or corrida.vidas != 4:
		return "sin vida extra a los 150.000"
	if corrida.sumar(100000) != 0:
		return "la vida extra de 150.000 se repite"
	if corrida.sumar(500000) != 1 or corrida.vidas != 5:
		return "sin vida extra a los 350.000"
	if corrida.sumar(1000000) != 0:
		return "más vidas extra de las del GDD"
	return ""


func test_fin_de_corrida(_arbol: SceneTree) -> String:
	var corrida: Arcade = Arcade.new(&"dificil", &"vector")
	# Pierde dos vidas en M1 y la completa: suma el puntaje y, como no hay más misiones con nivel, termina.
	var siguiente: StringName = corrida.cerrar_mision({"completada": true, "puntaje": 20000, "vidas": 1})
	if siguiente != DatosCampana.siguiente(&"m1") or corrida.vidas != 1 or corrida.puntaje != 20000:
		return "cierre de misión mal: %s vidas %d" % [siguiente, corrida.vidas]
	if siguiente == &"" and not corrida.terminada:
		return "sin más misiones la corrida no termina"
	var perdida: Arcade = Arcade.new(&"normal", &"vector")
	if perdida.cerrar_mision({"completada": false, "puntaje": 5000, "vidas": 0}) != &"" or not perdida.terminada:
		return "sin vidas la corrida no termina"
	var entrada: Dictionary = perdida.entrada_record("ABC")
	if String(entrada["iniciales"]) != "ABC" or int(entrada["puntaje"]) != 5000 or String(entrada["mision_max"]) != "m1" \
			or String(entrada["dificultad"]) != "normal" or String(entrada["fecha_iso"]).is_empty():
		return "entrada de récord incompleta: %s" % str(entrada)
	return ""


func test_tabla_de_records(_arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	for puntaje: int in [500, 900, 100, 700]:
		Progreso.registrar_record(p, {"iniciales": str(puntaje), "puntaje": puntaje, "dificultad": "normal"})
	var tabla: Array = Progreso.records(p, &"normal")
	var orden: Array[int] = []
	for entrada: Variant in tabla:
		orden.append(int((entrada as Dictionary)["puntaje"]))
	if orden != ([900, 700, 500, 100] as Array[int]):
		return "no ordena de mayor a menor: %s" % str(orden)
	# A igual puntaje, la más antigua queda delante.
	if Progreso.registrar_record(p, {"iniciales": "NEW", "puntaje": 700, "dificultad": "normal"}) != 2:
		return "el empate no va detrás del anterior"
	for i: int in range(10):
		Progreso.registrar_record(p, {"iniciales": "X", "puntaje": 1000 + i, "dificultad": "normal"})
	if Progreso.records(p, &"normal").size() != 10:
		return "la tabla pasa de 10"
	if Progreso.registrar_record(p, {"iniciales": "LOW", "puntaje": 5, "dificultad": "normal"}) != -1:
		return "entra un puntaje que no está en el top 10"
	if int((Progreso.records(p, &"normal")[0] as Dictionary)["puntaje"]) != 1009:
		return "el primero no es el mejor"
	Progreso.registrar_record(p, {"iniciales": "DIF", "puntaje": 1, "dificultad": "dificil"})
	if Progreso.records(p, &"dificil").size() != 1 or Progreso.records(p, &"pesadilla").size() != 0:
		return "las tablas por dificultad se mezclan"
	return ""
