extends SceneTree
## v1.5 · Lista las naves que se atraviesan (y la cámara que entra en un actor) en todas las escenas.
## Uso (con APPDATA aparte): godot --headless --path . -s tools/analizar_cine.gd [-- --cine=intro --nave=cernicalo]


func _initialize() -> void:
	call_deferred("_correr")


func _correr() -> void:
	var revision: GDScript = load("res://tests/revision_cine.gd") as GDScript
	var solo: String = ""
	for argumento: String in OS.get_cmdline_user_args():
		if argumento.begins_with("--cine="):
			solo = argumento.get_slice("=", 1)
		elif argumento.begins_with("--nave="):
			root.get_node(^"/root/Juego").set(&"nave_elegida", StringName(argumento.get_slice("=", 1)))
	var total: int = 0
	var lista: Array = [] as Array
	for id: StringName in DatosCinematicas.ORDEN_TODAS:
		lista.append([id, false])
	lista.append([&"poscreditos", true])
	for par: Array in lista:
		if not solo.is_empty() and String(par[0]) != solo:
			continue
		var hallazgos: Array = revision.call(&"revisar", self, par[0], par[1])
		for h: Dictionary in hallazgos:
			total += 1
			print("SOLAPE %s%s plano %d: %s x %s de %.2f a %.2f s (hasta %d %%)" % [h["cine"], " (completa)" if par[1] else "", h["plano"],
				h["a"], h["b"], h["desde"], h["hasta"], int(roundf(float(h["fraccion"]) * 100.0))])
	print("Solapes: ", total)
	root.get_node(^"/root/Sonido").call(&"parar_musica", 0.0)
	quit(0)
