class_name DatosDecoracion
extends RefCounted
## Fase 12 · Detalle de los mundos: densidad y alcance de la decoración por preset, partículas ambientales, capas de
## nubes del cielo y niebla con profundidad por mundo. Solo números y tablas (AGENTS.md regla 10); la lógica vive en
## src/mundo/** (GeneradorMundo.decorar, CampoAsteroides, ParticulasAmbiente, Cielo, Entorno).

## Multiplicador de cuántas piezas de decoración (sin colisión) pone cada generador, por preset (Ajustes.preset():
## ultra cuenta como alto).
const DENSIDAD: Dictionary = {&"bajo": 0.35, &"medio": 1.0, &"alto": 1.5}
## Distancia (m) a la que deja de dibujarse la decoración pequeña (visibility_range_end).
## Se mide desde el centro de la celda de dibujo (CampoAsteroides.CELDA_DETALLE = 400 m): lo cercano siempre se ve.
const ALCANCE_DETALLE: Dictionary = {&"bajo": 650.0, &"medio": 900.0, &"alto": 1250.0}
## Distancia (m) a la que deja de dibujarse la decoración grande (estructuras de fondo, restos grandes).
const ALCANCE_GRANDE: Dictionary = {&"bajo": 1000.0, &"medio": 1500.0, &"alto": 2200.0}
## Partículas ambientales GPU cerca de la cámara: multiplicador de cantidad (0 = apagadas).
const PARTICULAS: Dictionary = {&"bajo": 0.4, &"medio": 0.75, &"alto": 1.6}
## Rotación de la maquinaria (rad/s) y radio extra reservado alrededor de su barrido (m).
const GIRO_TURBINA: float = 0.35
const GIRO_VENTILADOR: float = 1.4
const RESERVA_GIRO: float = 6.0
## Zona del raíl donde aparecen las torretas (TramoRail._aparecer: |x| 32-44 m, |y| ≤ 12 m, y hasta 72 m más arriba
## si está ocupado): la decoración nueva la deja libre con este margen extra (m).
const BANDA_TORRETA: Vector2 = Vector2(28.0, 50.0)
const BANDA_TORRETA_ALTO: float = 26.0
## Radio libre de decoración alrededor del punto de aparición de cada grupo de las oleadas de zona ("en" + dispersión).
const RESERVA_APARICION: float = 20.0

## Partículas por mundo: cantidad base (medio), color, tamaño (m), velocidad (m/s), caja alrededor de la cámara (m),
## "aditivo" (brillan) y "caida" (gravedad suave hacia abajo, m/s²).
const AMBIENTE: Dictionary = {
	&"asteroides": {"cantidad": 700, "color": Color(1.0, 0.8, 0.55, 0.45), "tamano": 0.1, "velocidad": 0.6, "caja": 60.0,
		"aditivo": true, "caida": 0.0, "brillo": 1.2, "vida": 2.6},
	&"canon": {"cantidad": 900, "color": Color(0.85, 0.6, 0.42, 0.35), "tamano": 0.16, "velocidad": 3.0, "caja": 70.0,
		"aditivo": false, "caida": -0.4, "brillo": 1.0, "vida": 2.6, "viento": Vector3(4.0, 0.3, 1.5)},
	&"estacion": {"cantidad": 350, "color": Color(0.75, 0.9, 1.0, 0.4), "tamano": 0.07, "velocidad": 0.4, "caja": 60.0,
		"aditivo": true, "caida": 0.0, "brillo": 1.2, "vida": 2.6},
	&"tormenta": {"cantidad": 1000, "color": Color(0.85, 0.75, 0.55, 0.22), "tamano": 0.35, "velocidad": 6.0, "caja": 80.0,
		"aditivo": false, "caida": 0.0, "brillo": 1.0, "vida": 2.6, "viento": Vector3(-9.0, 1.5, 3.0)},
	&"nodriza": {"cantidad": 700, "color": Color(1.0, 0.5, 0.18, 0.8), "tamano": 0.09, "velocidad": 1.5, "caja": 60.0,
		"aditivo": true, "caida": 1.2, "brillo": 2.4, "vida": 2.6},
	&"final": {"cantidad": 800, "color": Color(1.0, 0.68, 0.3, 0.7), "tamano": 0.1, "velocidad": 2.5, "caja": 70.0,
		"aditivo": true, "caida": 0.8, "brillo": 2.4, "vida": 2.6},
}

## Capas de nubes del cielo por mundo (Cielo / cielo.gdshader): cantidad de capas (0-3), color iluminado y en sombra,
## cobertura (0-1), escala, velocidad de deriva, "abajo" (también un mar de nubes bajo el horizonte) y "polvo" (en el
## espacio: velos de polvo en vez de nubes).
const CIELO: Dictionary = {
	&"asteroides": {"capas": 3, "luz": Color(0.95, 0.62, 0.36), "sombra": Color(0.10, 0.08, 0.12), "cobertura": 0.42,
		"escala": 1.6, "velocidad": 0.004, "abajo": true, "polvo": true, "fuerza": 0.55},
	&"canon": {"capas": 3, "luz": Color(1.0, 0.72, 0.52), "sombra": Color(0.36, 0.18, 0.26), "cobertura": 0.5,
		"escala": 1.0, "velocidad": 0.006, "abajo": false, "polvo": false, "fuerza": 0.9},
	&"estacion": {"capas": 2, "luz": Color(0.55, 0.72, 1.0), "sombra": Color(0.04, 0.06, 0.14), "cobertura": 0.35,
		"escala": 2.0, "velocidad": 0.002, "abajo": false, "polvo": true, "fuerza": 0.35},
	&"tormenta": {"capas": 3, "luz": Color(1.0, 0.78, 0.45), "sombra": Color(0.10, 0.22, 0.26), "cobertura": 0.62,
		"escala": 0.9, "velocidad": 0.012, "abajo": true, "polvo": false, "fuerza": 1.0},
	&"nodriza": {"capas": 0},
	&"final": {"capas": 3, "luz": Color(1.0, 0.85, 0.55), "sombra": Color(0.55, 0.18, 0.05), "cobertura": 0.45,
		"escala": 1.3, "velocidad": 0.01, "abajo": true, "polvo": true, "fuerza": 0.7},
}

## Niebla con profundidad por mundo: se usa SOLO si los datos de la misión no traen la clave (no se pisan los datos).
## "altura"/"altura_densidad" = niebla más densa por debajo; "perspectiva_aerea" = el fondo toma el color del cielo.
const NIEBLA: Dictionary = {
	&"asteroides": {"perspectiva_aerea": 0.25},
	&"canon": {},
	&"estacion": {"perspectiva_aerea": 0.15},
	&"tormenta": {"niebla_altura": -120.0, "niebla_altura_densidad": 0.004},
	&"nodriza": {"niebla_altura": -30.0, "niebla_altura_densidad": 0.01, "perspectiva_aerea": 0.2},
	&"final": {"perspectiva_aerea": 0.3},
}

## Ajuste de acabado del entorno por mundo (fase 12): reemplaza claves visuales de los datos de la misión (colores del
## cielo, niebla, luz ambiente). Arregla lo que se veía lavado o plano: M6 sin contraste (cielo casi blanco), M3 todo
## teñido de azul por la luz ambiente del planeta, M5 paredes invisibles por falta de luz. "cielo" se mezcla con el de la
## misión. Claves extra que entiende Entorno: "ambiente_cielo" (0-1, cuánto de la luz ambiente sale del cielo) y
## "ambiente_color" (el resto).
const ENTORNO: Dictionary = {
	&"asteroides": {"cielo_horizonte": Color(0.12, 0.1, 0.11), "niebla_color": Color(0.36, 0.3, 0.24), "niebla_densidad": 0.0004,
		"ambiente_cielo": 0.6, "ambiente_color": Color(0.35, 0.36, 0.42)},
	&"canon": {"saturacion": 0.84, "contraste": 1.1, "niebla_color": Color(0.5, 0.34, 0.26), "niebla_altura": -10.0,
		"niebla_altura_densidad": 0.003},
	&"estacion": {"niebla_color": Color(0.18, 0.24, 0.36), "ambiente_cielo": 0.3, "ambiente_color": Color(0.5, 0.54, 0.62),
		"ambiente_energia": 0.6},
	&"tormenta": {"niebla_densidad": 0.0008, "niebla_volumetrica": 0.008, "contraste": 1.08, "saturacion": 0.9},
	&"nodriza": {"ambiente_energia": 1.3, "ambiente_cielo": 0.15, "ambiente_color": Color(0.62, 0.52, 0.47), "relleno_energia": 0.9,
		"relleno_color": Color(0.45, 0.5, 0.62), "niebla_color": Color(0.2, 0.15, 0.13), "saturacion": 0.88},
	&"final": {"cielo_arriba": Color(0.1, 0.035, 0.03), "cielo_horizonte": Color(0.72, 0.28, 0.08), "suelo": Color(0.22, 0.06, 0.02),
		"niebla_color": Color(0.45, 0.22, 0.1), "niebla_densidad": 0.0003, "exposicion": 0.92, "ambiente_energia": 0.5,
		"saturacion": 0.82, "contraste": 1.1,
		"cielo": {"nebulosa": 0.45, "nebulosa_a": Color(0.9, 0.35, 0.08), "nebulosa_b": Color(0.5, 0.12, 0.05), "estrellas": 0.4}},
}


static func densidad() -> float:
	return float(DENSIDAD.get(Ajustes.preset(), 1.0))


static func alcance_detalle() -> float:
	return float(ALCANCE_DETALLE.get(Ajustes.preset(), 900.0))


static func alcance_grande() -> float:
	return float(ALCANCE_GRANDE.get(Ajustes.preset(), 1500.0))


static func factor_particulas() -> float:
	return float(PARTICULAS.get(Ajustes.preset(), 1.0))


static func ambiente(mundo: StringName) -> Dictionary:
	return AMBIENTE.get(mundo, {})


static func cielo(mundo: StringName) -> Dictionary:
	return CIELO.get(mundo, {})


static func niebla(mundo: StringName) -> Dictionary:
	return NIEBLA.get(mundo, {})


static func entorno(mundo: StringName) -> Dictionary:
	return ENTORNO.get(mundo, {})
