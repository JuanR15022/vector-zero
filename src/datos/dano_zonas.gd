class_name DatosDanoZonas
extends RefCounted
## Daño localizado de la nave (v1.3; v1.4: se SIENTE y hay zona de armas en el morro): alas, motor, cabina y armas (el escudo se muestra aparte, desde Salud). La zona se deduce de
## la dirección del golpe respecto a la nave (`zona_de`); solo el daño que llega al CASCO ensucia una zona. Cada zona va de 0
## (intacta) a 1 (destruida):
##   >= UMBRAL_HUMO   humea (estado 1)         >= UMBRAL_FUEGO  chispea y arde (estado 2)         >= 1  destruida (estado 3).
## Las consecuencias son MODERADAS, crecen con la severidad (0 en UMBRAL_EFECTO .. 1 destruida) y son reversibles: se reparan
## al reaparecer, con la Célula de Reparación, a medias entre tramos (según dificultad) y siempre entre misiones.

const ALA_IZQ: StringName = &"ala_izq"
const ALA_DER: StringName = &"ala_der"
const MOTOR: StringName = &"motor"
const CABINA: StringName = &"cabina"
## v1.4: el morro (cañones). Los golpes de frente van aquí; los de arriba, abajo y el centro, a la cabina.
const ARMAS: StringName = &"armas"
const ZONAS: Array[StringName] = [ALA_IZQ, ALA_DER, MOTOR, CABINA, ARMAS]

## Claves tr() del nombre de cada zona y de cada estado.
const NOMBRES: Dictionary = {ALA_IZQ: "ZONA_ALA_IZQ", ALA_DER: "ZONA_ALA_DER", MOTOR: "ZONA_MOTOR", CABINA: "ZONA_CABINA",
	ARMAS: "MANEJO_ZONA_ARMAS"}
## v1.4: clave tr() de lo que le pasa a la nave con cada zona tocada (aviso del HUD al empezar a notarse).
const SINTOMAS: Dictionary = {ALA_IZQ: "MANEJO_SINTOMA_ALA_IZQ", ALA_DER: "MANEJO_SINTOMA_ALA_DER", MOTOR: "MANEJO_SINTOMA_MOTOR",
	CABINA: "MANEJO_SINTOMA_CABINA", ARMAS: "MANEJO_SINTOMA_ARMAS"}
const ESTADOS: Array[String] = ["ESTADO_ZONA_0", "ESTADO_ZONA_1", "ESTADO_ZONA_2", "ESTADO_ZONA_3"]

## Dirección local normalizada del golpe: |x| >= ALA_X -> ala; si no, detrás de MOTOR_Z -> motor; si no, por delante de
## -MORRO_Z -> armas; si no, cabina.
const ALA_X: float = 0.6
const MOTOR_Z: float = 0.2
const MORRO_Z: float = 0.55

## Daño de zona por punto de casco: (casco / vida_max) * ESCALA_DANO * `dano_zonas` de la dificultad.
const ESCALA_DANO: float = 1.3
const UMBRAL_HUMO: float = 0.35
const UMBRAL_FUEGO: float = 0.7
const UMBRAL_EFECTO: float = 0.35

## Consecuencias a severidad 1 (zona destruida). v1.4: notorias pero manejables (la misión se puede terminar); todas crecen
## con la severidad y desaparecen al reparar.
const EFECTOS: Dictionary = {
	# Ala dañada: tirón hacia ese lado en fracción del stick; gira peor hacia el lado SANO (ala_giro_lejos) y algo peor hacia
	# el dañado (ala_giro_cerca); el alabeo cuelga hacia el ala rota (rad).
	"ala_sesgo": 0.2, "ala_giro_lejos": 0.4, "ala_giro_cerca": 0.12, "ala_alabeo": 0.3,
	# Motor tocado: -28 % de velocidad de crucero y turbo, el turbo pierde otro 15 %, -50 % de aceleración y gasta 50 % más.
	"motor_empuje": 0.28, "motor_turbo": 0.15, "motor_aceleracion": 0.5, "motor_gasto_turbo": 0.50,
	# El motor tose: cada `motor_tos_cada_max`..`motor_tos_cada_min` s (de poco a muy dañado) el empuje cae a
	# `motor_tos_empuje` durante `motor_tos_duracion` s, con su sonido.
	"motor_tos_cada_max": 3.4, "motor_tos_cada_min": 1.3, "motor_tos_duracion": 0.32, "motor_tos_empuje": 0.45,
	# Armas (morro): menos cadencia y encasquillos breves (probabilidad por segundo disparando y duración en s).
	"armas_cadencia": 0.3, "armas_fallo_prob": 0.4, "armas_fallo_duracion": 0.28,
	# Cabina: el HUD parpadea con estática a ráfagas: cada cuánto (s, de poco a muy dañada), duración de la ráfaga (s),
	# opacidad mínima del HUD durante la ráfaga y, con "reducir destellos", atenuación fija sin parpadeo.
	"cabina_estatica_cada_max": 5.5, "cabina_estatica_cada_min": 1.6, "cabina_estatica_duracion": 0.45,
	"cabina_estatica_alfa": 0.35, "cabina_estatica_reducida": 0.82,
}

## Posición (local, m) de cada zona en la nave para humo, fuego y piezas.
const PUNTOS: Dictionary = {
	ALA_IZQ: Vector3(-2.4, 0.0, 0.5), ALA_DER: Vector3(2.4, 0.0, 0.5), MOTOR: Vector3(0.0, 0.2, 1.7), CABINA: Vector3(0.0, 0.5, -1.2),
	ARMAS: Vector3(0.0, 0.0, -2.3),
}

## Reparación: fracción del daño de zona que se quita (1 = todo).
const REPARA_HABILIDAD: float = 0.5

## Enemigos: humo a este % de vida, pieza que se desprende a este otro, y tipos que caen en espiral al ser derribados.
const ENEMIGO_HUMO: float = 0.5
const ENEMIGO_PIEZA: float = 0.35
const ENEMIGO_DANO_VISIBLE: Array[StringName] = [&"caza", &"interceptor", &"espectro", &"kamikaze", &"canonera", &"fragata",
	&"ariete", &"divisor", &"francotirador", &"vesper"]
const ENEMIGO_ESPIRAL: Array[StringName] = [&"caza", &"interceptor", &"espectro", &"vesper"]
const ESPIRAL: Dictionary = {
	"duracion": 1.15, "gravedad": 20.0, "arrastre": 0.45, "giro_rumbo": 2.4, "giro_alabeo": 7.0, "alabeo_extra": 6.0,
	"humo_cada": 0.05, "maximas": 6,
}


## Zona de un golpe a partir de su dirección local respecto a la nave (+z = atrás). Vacío o cero -> cabina.
static func zona_de(local: Vector3) -> StringName:
	if local.length_squared() < 0.0001:
		return CABINA
	var d: Vector3 = local.normalized()
	if absf(d.x) >= ALA_X:
		return ALA_DER if d.x > 0.0 else ALA_IZQ
	if d.z >= MOTOR_Z:
		return MOTOR
	if d.z <= -MORRO_Z:
		return ARMAS
	return CABINA


## Estado de una zona según su daño: 0 intacta, 1 humea, 2 arde, 3 destruida.
static func estado_de(valor: float) -> int:
	if valor >= 1.0:
		return 3
	if valor >= UMBRAL_FUEGO:
		return 2
	if valor >= UMBRAL_HUMO:
		return 1
	return 0


## Severidad 0..1 de los efectos de una zona con ese daño.
static func severidad(valor: float) -> float:
	return clampf((valor - UMBRAL_EFECTO) / (1.0 - UMBRAL_EFECTO), 0.0, 1.0)


static func color_estado(estado: int) -> Color:
	match estado:
		1:
			return Paleta.AMARILLO_BALIZA
		2:
			return Paleta.NARANJA_AVISO
		3:
			return Paleta.ROJO_AMENAZA
	return Paleta.VERDE_VITAL
