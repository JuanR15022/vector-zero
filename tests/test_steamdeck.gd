extends RefCounted
## v1.2 · Steam Deck (1280×800): el HUD y Opciones no se solapan ni se salen de la pantalla. La ventana real de 1280×800
## tiene proporción 16:10 y con el estirado del proyecto (canvas_items + expand) el lienzo mide 1920×1200 unidades; se prueba
## también sin estirar (1280×800 tal cual), que es lo más estrecho. Opciones se repite con el texto al 130 %.

const TAMANOS: Array[Vector2i] = [Vector2i(1280, 800), Vector2i(1920, 1200)]


func test_hud_sin_solapes_a_1280x800(_arbol: SceneTree) -> String:
	for entero: Vector2i in TAMANOS:
		var tam: Vector2 = Vector2(entero)
		for ranura: bool in [false, true]:
			for radar: bool in [false, true]:
				var rects: Dictionary = DisposicionHud.calcular(tam, ranura, radar)
				var fallos: Array[String] = DisposicionHud.solapes(rects, tam)
				if not fallos.is_empty():
					return "%dx%d (ranura=%s, radar=%s): %s" % [entero.x, entero.y, ranura, radar, ", ".join(fallos)]
		var e: float = DisposicionHud.escala(tam)
		var todos: Dictionary = DisposicionHud.calcular(tam, true, true)
		# Nota: el anillo de chevrones de amenaza (MarcadoresHud.anillo_amenazas) roza la esquina de la franja de alertas a 230°
		# en 16:10 (1280×800 y 1920×1200). Es de otro encargo (radar y marcadores): no se comprueba aquí; ver el informe.
		# El cartel cinematográfico queda bajo las alertas, sobre la retícula y sin pisar paneles.
		var banda: Rect2 = CartelesHud.rect_banda(tam, e)
		if banda.position.y < (todos["alerta"] as Rect2).end.y - 1.0 or banda.end.y > tam.y * 0.5 - 48.0 * e:
			return "%dx%d: el cartel no cabe entre las alertas y la retícula" % [entero.x, entero.y]
		for clave2: String in ["radio", "marcador", "objetivo", "jefe", "vitales", "armas", "radar", "ranura"]:
			if todos.has(clave2) and (todos[clave2] as Rect2).intersects(banda):
				return "%dx%d: el cartel pisa %s" % [entero.x, entero.y, clave2]
	return ""


## Opciones en un SubViewport del tamaño dado: título, pestañas, marco y pie dentro de la pantalla y sin pisarse; el
## contenido de cada pestaña dentro del marco y sin ensancharse más que él (el desplazamiento solo es vertical).
func _revisar_opciones(arbol: SceneTree, entero: Vector2i, etiqueta: String) -> String:
	var vista: SubViewport = SubViewport.new()
	vista.size = entero
	vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	arbol.root.add_child(vista)
	var opciones: Opciones = Opciones.new()
	vista.add_child(opciones)
	await arbol.process_frame
	await arbol.process_frame
	var error: String = ""
	var pantalla: Rect2 = Rect2(Vector2.ZERO, Vector2(entero))
	var raiz: VBoxContainer = opciones.get_child(1).get_child(0) as VBoxContainer
	var bloques: Array[Control] = []
	for hijo: Node in raiz.get_children():
		bloques.append(hijo as Control)
	for tab: StringName in Opciones.TABS:
		opciones._mostrar_tab(tab)
		await arbol.process_frame
		await arbol.process_frame
		for i: int in range(bloques.size()):
			var rect_i: Rect2 = bloques[i].get_global_rect()
			if not pantalla.grow(1.0).encloses(rect_i):
				error = "%s, pestaña %s: el bloque %d (%s) se sale de la pantalla" % [etiqueta, tab, i, rect_i]
			for j: int in range(i + 1, bloques.size()):
				if rect_i.grow(-1.0).intersects(bloques[j].get_global_rect().grow(-1.0)):
					error = "%s, pestaña %s: los bloques %d y %d se solapan" % [etiqueta, tab, i, j]
		var marco: Rect2 = bloques[2].get_global_rect()
		var panel: Control = opciones._paneles[tab] as Control
		if error.is_empty() and not marco.grow(2.0).encloses(panel.get_global_rect()):
			error = "%s, pestaña %s: el panel se sale del marco" % [etiqueta, tab]
		if error.is_empty() and panel is ScrollContainer:
			var contenido: Control = panel.get_child(0) as Control
			if contenido.get_combined_minimum_size().x > panel.size.x + 1.0:
				error = "%s, pestaña %s: el contenido (%.0f px) es más ancho que el marco (%.0f px)" % [etiqueta, tab,
					contenido.get_combined_minimum_size().x, panel.size.x]
		# El pie (Volver) siempre es alcanzable en pantalla.
		if error.is_empty() and not pantalla.grow(1.0).encloses(opciones._btn_volver.get_global_rect()):
			error = "%s, pestaña %s: Volver queda fuera de la pantalla" % [etiqueta, tab]
		if not error.is_empty():
			break
	vista.free()
	return error


func test_opciones_sin_solapes_a_1280x800(arbol: SceneTree) -> String:
	var copia: Dictionary = Ajustes.valores.duplicate(true)
	var persistir: bool = Guardado.persistir
	Guardado.persistir = false
	var error: String = ""
	for texto: int in [100, 130]:
		Ajustes.cambiar("tamano_texto", texto)
		for entero: Vector2i in TAMANOS:
			error = await _revisar_opciones(arbol, entero, "%dx%d, texto %d %%" % [entero.x, entero.y, texto])
			if not error.is_empty():
				break
		if not error.is_empty():
			break
	Guardado.datos["ajustes"] = copia
	Ajustes.recargar_desde_guardado()
	Guardado.persistir = persistir
	return error
