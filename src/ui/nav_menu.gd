class_name NavMenu
extends RefCounted
## Navegación con mando de los menús (v1.1): pestañas y categorías que cambian con solo mover el foco y con L1/R1 (Q/E en
## teclado, acciones ui_tab_prev / ui_tab_next). Las pantallas con pestañas llaman a `paso_pestana` desde
## _unhandled_input (así un campo de texto con el foco se queda con sus letras) y a `al_enfocar` al crear cada pestaña.


## -1 (L1 / Q), +1 (R1 / E) o 0 si el evento no es un cambio de pestaña.
static func paso_pestana(evento: InputEvent) -> int:
	RepetidorStick.instalar()
	if evento.is_action_pressed(&"ui_tab_next"):
		return 1
	if evento.is_action_pressed(&"ui_tab_prev"):
		return -1
	return 0


## Elemento siguiente o anterior de la lista, dando la vuelta.
static func ciclar(lista: Array[StringName], actual: StringName, paso: int) -> StringName:
	if lista.is_empty():
		return actual
	return lista[posmod(maxi(lista.find(actual), 0) + paso, lista.size())]


## Al recibir el foco por mando o teclado, el botón llama a `accion` (mostrar su pestaña o categoría) sin esperar a que
## se pulse. El foco que da el ratón al pasar por encima no cuenta: con ratón se cambia con clic, como siempre.
static func al_enfocar(boton: Control, accion: Callable) -> void:
	RepetidorStick.instalar()
	boton.focus_entered.connect(func() -> void:
		if not TemaUI.foco_por_raton:
			accion.call()
	)


## Aviso "L1 / R1 · Cambiar pestaña" con los glifos del dispositivo activo.
static func ayuda_pestanas(clave: String = "UI_CAMBIAR_PESTANA") -> HBoxContainer:
	var fila: HBoxContainer = HBoxContainer.new()
	fila.name = "AyudaPestanas"
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_theme_constant_override("separation", 6)
	fila.add_child(IconosEntrada.aviso(&"ui_tab_prev", ""))
	fila.add_child(IconosEntrada.aviso(&"ui_tab_next", clave))
	return fila
