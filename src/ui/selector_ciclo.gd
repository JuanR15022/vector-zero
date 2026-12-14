class_name SelectorCiclo
extends Button
## Selector de una opción entre varias pensado para el mando (v1.1): muestra "‹ opción ›" y cambia con Aceptar (siguiente)
## o, si `lateral` está activo, con izquierda/derecha como un deslizador. Con ratón: clic = siguiente, clic derecho =
## anterior. Sustituye a los desplegables (OptionButton), que abrían una ventana aparte en la que el mando podía quedar
## atrapado. Misma interfaz mínima que OptionButton: add_item, set_item_metadata, get_item_metadata, select, selected,
## item_count y la señal item_selected.

signal item_selected(indice: int)

var selected: int = -1
var item_count: int:
	get:
		return _textos.size()
## Izquierda/derecha cambian la opción (para filas apiladas en vertical). Si no, solo Aceptar (filas horizontales).
var lateral: bool = false
var _textos: PackedStringArray = PackedStringArray()
var _metas: Array = []


func _init() -> void:
	RepetidorStick.instalar()
	focus_mode = Control.FOCUS_ALL
	pressed.connect(func() -> void: mover(1))


func add_item(texto: String) -> void:
	_textos.append(texto)
	_metas.append(null)
	if selected < 0:
		selected = 0
	_refrescar()


func clear() -> void:
	_textos.clear()
	_metas.clear()
	selected = -1
	_refrescar()


func set_item_metadata(indice: int, meta: Variant) -> void:
	if indice >= 0 and indice < _metas.size():
		_metas[indice] = meta


func get_item_metadata(indice: int) -> Variant:
	return _metas[indice] if indice >= 0 and indice < _metas.size() else null


func get_item_text(indice: int) -> String:
	return _textos[indice] if indice >= 0 and indice < _textos.size() else ""


## Elige sin emitir la señal (como OptionButton.select).
func select(indice: int) -> void:
	if indice >= 0 and indice < _textos.size():
		selected = indice
		_refrescar()


## Elige la opción cuyo metadato es `meta` (sin señal). Devuelve si la encontró.
func elegir_meta(meta: Variant) -> bool:
	for i: int in range(_metas.size()):
		if _metas[i] == meta:
			select(i)
			return true
	return false


func meta_actual() -> Variant:
	return get_item_metadata(selected)


## Pasa a la opción siguiente (+1) o anterior (-1), dando la vuelta, y emite item_selected.
func mover(paso: int) -> void:
	if _textos.size() < 2 or disabled:
		return
	selected = posmod(selected + paso, _textos.size())
	_refrescar()
	item_selected.emit(selected)


func _refrescar() -> void:
	text = "‹  %s  ›" % get_item_text(selected) if _textos.size() > 1 else get_item_text(selected)


func _gui_input(evento: InputEvent) -> void:
	if disabled:
		return
	if lateral and evento.is_action_pressed(&"ui_left", true):
		mover(-1)
		Sonido.efecto(&"ui_mover")
		accept_event()
	elif lateral and evento.is_action_pressed(&"ui_right", true):
		mover(1)
		Sonido.efecto(&"ui_mover")
		accept_event()
	elif evento is InputEventMouseButton and (evento as InputEventMouseButton).pressed \
			and (evento as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		mover(-1)
		accept_event()
