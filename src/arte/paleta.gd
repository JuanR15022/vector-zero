class_name Paleta
extends RefCounted
## Paleta única del juego (GDD §12.1) y colores de mundo por misión (GDD §7, §12.2). Solo colores: sin lógica.

# --- GDD §12.1 ---------------------------------------------------------------------------------------------------
const TITANIO: Color = Color("#EBF2F7")
const CIAN_PULSO: Color = Color("#00E5FF")
const AZUL_ESCUDO: Color = Color("#1F8BFF")
const GRAFITO: Color = Color("#1E2128")
const ROJO_AMENAZA: Color = Color("#FF2E3B")
const NARANJA_AVISO: Color = Color("#FF8A1E")
const AMARILLO_BALIZA: Color = Color("#FFD43B")
const AMBAR_CONTENEDOR: Color = Color("#FFA928")
const VERDE_VITAL: Color = Color("#2EE68B")

# --- Mundos (materiales de geometría; los acentos emisivos se usan con energía HDR 2-4,5) --------------------------
## M1 · Umbral de Ceniza: roca gris cálida con vetas incandescentes, estructuras mineras.
const CENIZA_ROCA: Color = Color(0.40, 0.36, 0.33)
const CENIZA_ROCA_OSCURA: Color = Color(0.22, 0.20, 0.19)
const LAVA: Color = Color(1.0, 0.42, 0.10)
const MINA_METAL: Color = Color(0.46, 0.44, 0.40)
## M2 · Garganta de Ocre: arenisca roja, ocre y polvo cálido.
const ARENISCA: Color = Color(0.62, 0.30, 0.17)
const ARENISCA_CLARA: Color = Color(0.80, 0.50, 0.30)
const ARENISCA_OSCURA: Color = Color(0.36, 0.17, 0.11)
## M3 · Anillo de Cristal: estación blanca y acero, paneles solares dorados, luces frías.
const ESTACION_BLANCO: Color = Color(0.82, 0.85, 0.88)
const ESTACION_ACERO: Color = Color(0.34, 0.37, 0.42)
const PANEL_SOLAR: Color = Color(0.85, 0.62, 0.18)
const LUZ_FRIA: Color = Color(0.55, 0.85, 1.0)
## M4 · Ojo de Azufre: islas de pizarra, metal de cosecha, nubes ámbar/turquesa, rayos violeta.
const ISLA_ROCA: Color = Color(0.20, 0.24, 0.27)
const ISLA_MUSGO: Color = Color(0.42, 0.36, 0.20)
const TORRE_METAL: Color = Color(0.30, 0.31, 0.34)
const NUBE_AMBAR: Color = Color(0.78, 0.58, 0.30, 0.30)
const NUBE_TURQUESA: Color = Color(0.20, 0.42, 0.46, 0.30)
const RAYO_VIOLETA: Color = Color(0.72, 0.55, 1.0)
## M5 · Vientre de Hierro: obsidiana y grafito, líneas carmesí, hornos naranja.
const OBSIDIANA: Color = Color("#15171D")
const GRAFITO_CLARO: Color = Color(0.20, 0.21, 0.25)
const CARMESI: Color = Color(1.0, 0.12, 0.16)
const HORNO: Color = Color("#FF6B1A")
## M6 · Horizonte Cero: poliedros negros con filigrana dorada, plasma y cristal energético.
const POLIEDRO_NEGRO: Color = Color(0.07, 0.065, 0.07)
const FILIGRANA_ORO: Color = Color(1.0, 0.74, 0.28)
const PLASMA: Color = Color(1.0, 0.55, 0.18)
const CRISTAL_ENERGIA: Color = Color(1.0, 0.86, 0.45, 0.35)
