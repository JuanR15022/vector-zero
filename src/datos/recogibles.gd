class_name DatosRecogibles
extends RefCounted
## Recogibles de misión (GDD §3.2) que sueltan los secretos y contenedores ("recompensa": {"recogible": id}).
## Efectos (los aplica EquipoNave.aplicar):
##   laser_sube: escalones que sube el láser (DatosArmas.LASER_NIVELES); laser_fija: escalón directo (hiperplasma).
##   lleno_puntos / lleno_escudo: si el láser ya está al máximo (o las cargas EMP llenas), puntos y fracción de escudo.
##   casco / escudo: reparación en puntos. emp: cargas de Bomba EMP. misiles: misiles al cargador (-1 = lleno).
## `hud`: clave tr del cartel al recogerlo. `color`: el de la cápsula (arte/HUD).

const TIPOS: Dictionary = {
	# Núcleo de Sobrecarga (azul eléctrico): Base -> Reforzado -> Hiper; en Hiper, +500 pts y +35 % de escudo.
	&"sobrecarga": {"laser_sube": 1, "lleno_puntos": 500, "lleno_escudo": 0.35, "hud": "HUD_REC_SOBRECARGA",
		"color": Color(0.2, 0.55, 1.0)},
	# Cápsula de Hiperplasma (cian-blanco): directo a Hiperplasma Triple.
	&"hiperplasma": {"laser_fija": 2, "lleno_puntos": 500, "lleno_escudo": 0.35, "hud": "HUD_REC_HIPERPLASMA",
		"color": Color(0.75, 1.0, 1.0)},
	# Célula de Reparación (verde): +30 de casco y +50 de escudo.
	# v1.3: arregla además todas las zonas dañadas de la nave (`zonas`: fracción del daño de zonas que quita).
	# v1.3 M: su cartel dice también que arregla las averías (antes solo "+30 CASCO"); %d = casco.
	&"reparacion": {"casco": 30.0, "escudo": 50.0, "zonas": 1.0, "hud": "HUD_REC_REPARACION_ZONAS", "color": Color(0.18, 0.9, 0.55)},
	# Carga EMP (amarillo hexagonal): +1 Bomba EMP; si está lleno, +600 pts.
	&"emp": {"emp": 1, "lleno_puntos": 600, "hud": "HUD_REC_EMP", "color": Color(1.0, 0.85, 0.2)},
	# Caja de misiles: cargador lleno al momento.
	&"misiles": {"misiles": -1, "hud": "HUD_REC_MISILES", "color": Color(1.0, 0.55, 0.15)},
}

## Texto del cartel al recoger (traducido; "%d" se rellena con el casco que repara).
static func texto_cartel(id: StringName) -> String:
	var ficha: Dictionary = tipo(id)
	var texto: String = TranslationServer.translate(String(ficha["hud"]))
	if texto.contains("%d"):
		texto = texto % roundi(float(ficha.get("casco", 0.0)))
	return texto


## Cápsula en el mundo: se recoge a menos de `radio` m; a menos de `iman` m vuela hacia la nave a `velocidad_iman` m/s.
## Desaparece pasados `vida` s (0 = nunca).
const CAPSULA: Dictionary = {"radio": 9.0, "iman": 70.0, "velocidad_iman": 45.0, "vida": 0.0, "tamano": 2.4, "giro_y": 2.2, "giro_x": 1.3}


static func tipo(id: StringName) -> Dictionary:
	return TIPOS.get(id, {})


static func existe(id: StringName) -> bool:
	return TIPOS.has(id)
