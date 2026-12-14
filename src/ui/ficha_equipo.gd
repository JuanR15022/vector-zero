class_name FichaEquipo
extends RefCounted
## Ayudas de presentación del equipo (naves, habilidades, armas) para el hangar, la tienda del comerciante, el cartel de
## arma obtenida y la pantalla de resultados: etiquetas de rareza y estilo, estadísticas comparadas con lo equipado (flechas
## ▲▼ verdes/rojas, "=" si es igual), condición de desbloqueo con su progreso ("3/6") y dónde se consigue cada arma.
## Solo lee datos: no cambia ningún número de juego.

const FLECHA_SUBE: String = "▲"
const FLECHA_BAJA: String = "▼"
const FLECHA_IGUAL: String = "="
## Por debajo de esta diferencia relativa dos valores se consideran iguales.
const UMBRAL_IGUAL: float = 0.005
const ESTADISTICAS_NAVE: Array[String] = ["vida", "escudo", "velocidad", "giro", "laser"]


# --- Etiquetas ---------------------------------------------------------------------------------------------------------

static func nombre_rareza(rareza_id: StringName) -> String:
	return TranslationServer.translate(String(DatosRareza.rareza(rareza_id)["nombre"]))


## Etiqueta (chip) con borde y texto de un color.
static func chip(texto: String, color: Color, tam: int = 13) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", TemaUI.caja(Color(color.r * 0.14, color.g * 0.14, color.b * 0.18, 0.95), color, 1, 4, 8, 2))
	var lbl: Label = Label.new()
	lbl.text = texto
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", tam)
	lbl.add_theme_color_override("font_color", color)
	panel.add_child(lbl)
	return panel


static func chip_rareza(rareza_id: StringName) -> PanelContainer:
	return chip(nombre_rareza(rareza_id).to_upper(), DatosRareza.color_rareza(rareza_id))


static func rareza_nave(id: StringName) -> StringName:
	return StringName((DatosNaves.FICHAS.get(id, {}) as Dictionary).get("rareza", &"comun"))


static func rareza_piloto(id: StringName) -> StringName:
	return StringName(DatosPilotos.ficha(id).get("rareza", &"comun"))


## Identidad de Cero-1 en las fichas del menú, hangar y ranuras.
static func identidad_piloto() -> HBoxContainer:
	var fila: HBoxContainer = HBoxContainer.new()
	fila.name = &"IdentidadPiloto"
	fila.add_theme_constant_override("separation", 8)
	var retrato: TextureRect = TextureRect.new()
	retrato.name = &"Retrato"
	retrato.custom_minimum_size = Vector2(32.0, 32.0)
	retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	retrato.texture = TemaUI.cargar_textura(DatosPilotos.RETRATO_PILOTO)
	fila.add_child(retrato)
	var nombre: Label = TemaUI.titulo(Label.new(), 16, TemaUI.TITANIO)
	nombre.name = &"Nombre"
	nombre.text = fila.tr(DatosPilotos.NOMBRE_PILOTO)
	fila.add_child(nombre)
	return fila


# --- Naves -------------------------------------------------------------------------------------------------------------

## Datos de vuelo de la nave `id` con las mejoras y el rasgo de la habilidad equipada en `p`.
static func datos_de_nave(id: StringName, p: Dictionary) -> Dictionary:
	return DatosPilotos.aplicar_pasivo(DatosMejoras.aplicar(DatosNaves.nave(id), Progreso.niveles(p)), Progreso.piloto_equipado(p))


## DPS del láser (con el arma primaria `arma`) de unos datos de nave.
static func dps(datos: Dictionary, arma: Dictionary) -> float:
	var valor: float = float(datos["laser_dano"]) * 2.0 * float(datos["laser_cadencia"]) * float(arma.get("dano_factor", 1.0)) \
		* float(arma.get("cadencia_factor", 1.0))
	return valor * float(arma.get("pulsos_rafaga", 1)) * (float(arma.get("perdigones", 2)) / 2.0)


## Cinco estadísticas de la nave: casco, escudo, velocidad (turbo, m/s), agilidad (°/s) y armamento (DPS con el arma equipada).
static func stats_nave(id: StringName, p: Dictionary) -> Dictionary:
	var datos: Dictionary = datos_de_nave(id, p)
	var arma: Dictionary = DatosRareza.arma(Progreso.arma_equipada(p, &"primaria"))
	return {"vida": float(datos["vida"]), "escudo": float(datos["escudo"]), "velocidad": float(datos["velocidad_turbo"]),
		"giro": rad_to_deg(float(datos["giro_guinada"])), "laser": dps(datos, arma)}


static func texto_stat_nave(clave: String, valor: float) -> String:
	match clave:
		"velocidad":
			return "%d m/s" % roundi(valor)
		"giro":
			return "%d°/s" % roundi(valor)
		"laser":
			return "%d DPS" % roundi(valor)
	return "%d" % roundi(valor)


# --- Comparación -------------------------------------------------------------------------------------------------------

## -1 (peor), 0 (igual) o 1 (mejor) de `valor` frente a `base`.
static func signo(valor: float, base: float) -> int:
	var tope: float = maxf(absf(base), 0.0001)
	if absf(valor - base) / tope < UMBRAL_IGUAL:
		return 0
	return 1 if valor > base else -1


static func color_signo(s: int) -> Color:
	return TemaUI.VERDE if s > 0 else (TemaUI.ROJO if s < 0 else TemaUI.TEXTO_TENUE)


## "▲ +12 %", "▼ -8 %" o "=" según el cambio relativo de `valor` frente a `base`.
static func texto_delta(valor: float, base: float) -> String:
	var s: int = signo(valor, base)
	if s == 0:
		return FLECHA_IGUAL
	var pct: int = roundi((valor - base) / maxf(absf(base), 0.0001) * 100.0)
	return "%s %+d %%" % [FLECHA_SUBE if s > 0 else FLECHA_BAJA, pct]


static func _hex(color: Color) -> String:
	return "#" + color.to_html(false)


## Filas de las estadísticas de la nave `id` comparadas con la `equipada`: {clave, valor, texto, signo, delta}.
static func comparar_nave(id: StringName, equipada: StringName, p: Dictionary) -> Array[Dictionary]:
	var stats: Dictionary = stats_nave(id, p)
	var base: Dictionary = stats_nave(equipada, p)
	var filas: Array[Dictionary] = []
	for clave: String in ESTADISTICAS_NAVE:
		var v: float = float(stats[clave])
		var b: float = float(base[clave])
		filas.append({"clave": clave, "valor": v, "texto": texto_stat_nave(clave, v), "signo": 0 if id == equipada else signo(v, b),
			"delta": "" if id == equipada else texto_delta(v, b)})
	return filas


# --- Armas -------------------------------------------------------------------------------------------------------------

static func es_primaria(id: StringName) -> bool:
	return StringName(DatosRareza.arma(id).get("ranura", &"primaria")) == &"primaria"


## Estadísticas del arma: primaria = daño por haz, cadencia (disparos/s), alcance (m) y DPS; secundaria = daño total, radio de
## explosión, velocidad y giro. Devuelve [{clave (tr), valor, texto}] con los datos de vuelo `datos` de la nave.
static func stats_arma(id: StringName, datos: Dictionary) -> Array[Dictionary]:
	var arma: Dictionary = DatosRareza.arma(id)
	var filas: Array[Dictionary] = []
	if es_primaria(id):
		var dano: float = float(datos["laser_dano"]) * float(arma.get("dano_factor", 1.0))
		var cadencia: float = float(datos["laser_cadencia"]) * float(arma.get("cadencia_factor", 1.0)) * float(arma.get("pulsos_rafaga", 1))
		var alcance: float = float(arma.get("alcance", DatosArmas.LASER["alcance"]))
		var total: float = dps(datos, arma)
		filas.append({"clave": "CMP_DANO", "valor": dano, "texto": "%.1f" % dano})
		filas.append({"clave": "CMP_CADENCIA", "valor": cadencia, "texto": "%.1f/s" % cadencia})
		filas.append({"clave": "CMP_ALCANCE", "valor": alcance, "texto": "%d m" % roundi(alcance)})
		filas.append({"clave": "CMP_DPS", "valor": total, "texto": "%d" % roundi(total)})
	else:
		var dano_m: float = float(DatosArmas.MISIL["dano"]) * float(arma.get("dano_factor", 1.0)) * float(arma.get("proyectiles_por_blanco", 1))
		var radio: float = float(arma.get("radio_explosion", DatosArmas.MISIL["radio_explosion"]))
		var vel: float = float(DatosArmas.MISIL["velocidad_max"]) * float(arma.get("vel_factor", 1.0))
		var giro: float = rad_to_deg(float(DatosArmas.MISIL["giro"])) * float(arma.get("giro_factor", 1.0))
		filas.append({"clave": "CMP_DANO", "valor": dano_m, "texto": "%d" % roundi(dano_m)})
		filas.append({"clave": "CMP_RADIO", "valor": radio, "texto": "%d m" % roundi(radio)})
		filas.append({"clave": "CMP_VELOCIDAD", "valor": vel, "texto": "%d m/s" % roundi(vel)})
		filas.append({"clave": "CMP_GIRO", "valor": giro, "texto": "%d°/s" % roundi(giro)})
	return filas


## Estadísticas del arma `id` con la flecha frente a la `equipada` de su ranura: {clave, valor, texto, signo, delta}.
## Si `id` es la equipada, no hay flechas (signo 0 y delta vacío).
static func comparar_arma(id: StringName, equipada: StringName, datos: Dictionary) -> Array[Dictionary]:
	var propias: Array[Dictionary] = stats_arma(id, datos)
	var base: Array[Dictionary] = stats_arma(equipada, datos) if es_primaria(equipada) == es_primaria(id) else propias
	var filas: Array[Dictionary] = []
	for i: int in range(propias.size()):
		var fila: Dictionary = propias[i].duplicate()
		var v: float = float(fila["valor"])
		var b: float = float(base[i]["valor"])
		fila["signo"] = 0 if id == equipada else signo(v, b)
		fila["delta"] = "" if id == equipada else texto_delta(v, b)
		filas.append(fila)
	return filas


## Texto BBCode de una fila de comparación: "Daño 14.0 ▲ +8 %" con la flecha en verde, rojo o gris.
static func bbcode_fila(fila: Dictionary, con_delta: bool = true) -> String:
	var texto: String = "%s %s" % [TranslationServer.translate(String(fila["clave"])), String(fila["texto"])]
	if not con_delta:
		return texto
	var s: int = int(fila["signo"])
	var delta: String = String(fila["delta"])
	if delta.is_empty():
		return texto
	return "%s [color=%s]%s[/color]" % [texto, _hex(color_signo(s)), delta]


static func bbcode_comparacion(id: StringName, equipada: StringName, datos: Dictionary, separador: String = "   ") -> String:
	var partes: PackedStringArray = []
	for fila: Dictionary in comparar_arma(id, equipada, datos):
		partes.append(bbcode_fila(fila))
	return separador.join(partes)


## RichTextLabel listo para mostrar la comparación (sin desplazamiento, ajusta su alto).
static func etiqueta_comparacion(bb: String, tam: int = 14) -> RichTextLabel:
	var rtl: RichTextLabel = RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rtl.add_theme_font_size_override("normal_font_size", tam)
	rtl.add_theme_color_override("default_color", TemaUI.TEXTO)
	rtl.text = bb
	return rtl


## Precio de una nave y lo que falta: "Compra: 3.200 cr · te faltan 320 cr" (o "te alcanza" si hay créditos).
static func texto_precio(precio: int, creditos: int) -> String:
	var base: String = TranslationServer.translate("HANGAR_PRECIO_NAVE") % PanelesHud._miles(precio)
	if creditos >= precio:
		return base + " · " + TranslationServer.translate("HANGAR_ALCANZA")
	return base + " · " + TranslationServer.translate("HANGAR_FALTAN") % PanelesHud._miles(precio - creditos)


# --- Desbloqueo y dónde se consigue -----------------------------------------------------------------------------------

## Progreso hacia una condición: {"actual", "meta"} o {} si no se mide con número. Las condiciones de una sola vez valen 0/1.
static func avance(p: Dictionary, clave: String, valor: Variant) -> Dictionary:
	match clave:
		"platas":
			return {"actual": mini(Progreso.platas(p), int(valor)), "meta": int(valor)}
		"nucleos":
			return {"actual": mini(Progreso.total_nucleos(p), int(valor)), "meta": int(valor)}
		"desafios":
			return {"actual": mini(Progreso.total_desafios(p), int(valor)), "meta": int(valor)}
		"ases":
			return {"actual": mini(Progreso.ases(p), int(valor)), "meta": int(valor)}
	var hecho: bool = Progreso.cumple(p, {clave: valor})
	return {"actual": 1 if hecho else 0, "meta": 1}


## Condición legible con su progreso: "Lograr 6 medallas de Plata (3/6) o Completar M3 (0/1)". Vacía si no hay condición.
static func progreso_condicion(p: Dictionary, condicion: Dictionary) -> String:
	var partes: PackedStringArray = []
	for clave: Variant in condicion:
		var una: Dictionary = {clave: condicion[clave]}
		var texto: String = Hangar.texto_condicion(una)
		if texto.is_empty():
			continue
		var av: Dictionary = avance(p, String(clave), condicion[clave])
		if int(av["meta"]) > 1 or String(clave) in ["platas", "nucleos", "desafios", "ases"]:
			texto += " (%d/%d)" % [int(av["actual"]), int(av["meta"])]
		partes.append(texto)
	return (" " + TranslationServer.translate("COND_O") + " ").join(partes)


## Dónde se consigue un arma bloqueada (sin el prefijo "Se encuentra"): la condición de desbloqueo, el botín de secreto de la
## misión que la suelta y, si se vende, su precio en el hangar y en el comerciante.
static func donde_se_consigue(id: StringName) -> String:
	var def: Dictionary = DatosRareza.arma(id)
	var partes: PackedStringArray = []
	var cond: Dictionary = DatosRareza.desbloqueo(id)
	var sin_tienda: Dictionary = cond.duplicate()
	sin_tienda.erase("tienda")
	if not sin_tienda.is_empty():
		partes.append(Hangar.texto_condicion(sin_tienda))
	for mision_id: Variant in DatosRareza.BOTIN_SECRETO:
		if DatosRareza.BOTIN_SECRETO[mision_id] == id:
			var ficha: Dictionary = DatosCampana.ficha(StringName(mision_id))
			partes.append(TranslationServer.translate("HALLAZGO_SECRETO") % TranslationServer.translate(String(ficha["nombre"])))
	var precio: int = int(def.get("precio", 0))
	if precio > 0:
		partes.append(TranslationServer.translate("HALLAZGO_TIENDA") % precio)
	return (" " + TranslationServer.translate("COND_O") + " ").join(partes)


# --- Tarjeta de arma obtenida ---------------------------------------------------------------------------------------------

## Tarjeta con nombre, rareza (con su color), 2-3 estadísticas y "Equípala en el hangar". `datos` = datos de vuelo de la nave.
static func tarjeta_arma(id: StringName, datos: Dictionary, con_titulo: bool = true) -> PanelContainer:
	var def: Dictionary = DatosRareza.arma(id)
	var rareza_id: StringName = StringName(def.get("rareza", &"comun"))
	var color: Color = DatosRareza.color_rareza(rareza_id)
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "TarjetaArma"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", TemaUI.caja(Color(color.r * 0.1, color.g * 0.12, color.b * 0.18, 0.94), color, 2, 8, 16, 10))
	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_theme_constant_override("separation", 4)
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(caja)
	if con_titulo:
		var titulo: Label = Label.new()
		titulo.text = TranslationServer.translate("ARMA_TARJETA_TITULO")
		titulo.add_theme_font_size_override("font_size", 13)
		titulo.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
		titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caja.add_child(titulo)
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(fila)
	var nombre: Label = Label.new()
	nombre.text = TranslationServer.translate(String(def["nombre"]))
	nombre.add_theme_font_size_override("font_size", 22)
	nombre.add_theme_color_override("font_color", color)
	nombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(nombre)
	fila.add_child(chip_rareza(rareza_id))
	var filas: Array[Dictionary] = stats_arma(id, datos)
	var partes: PackedStringArray = []
	for i: int in range(mini(3, filas.size())):
		partes.append(bbcode_fila(filas[i], false))
	var stats: Label = Label.new()
	stats.text = "  ·  ".join(partes)
	stats.add_theme_font_size_override("font_size", 15)
	stats.add_theme_color_override("font_color", TemaUI.TITANIO)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(stats)
	var pie: Label = Label.new()
	pie.text = TranslationServer.translate("ARMA_TARJETA_EQUIPAR")
	pie.add_theme_font_size_override("font_size", 14)
	pie.add_theme_color_override("font_color", TemaUI.CIAN)
	pie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(pie)
	return panel
