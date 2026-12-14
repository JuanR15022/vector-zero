class_name DatosAudio
extends RefCounted
## Catálogo y niveles de mezcla del audio de VECTOR ZERO.

enum CampoEfecto { RUTA, VOLUMEN_DB, VARIACION_TONO, POSICIONAL, VOCES, INTERVALO }

const SFX: String = "res://assets/audio/sfx/"
const MUSICA: String = "res://assets/audio/musica/"

const POOL_2D: int = 16
const POOL_3D: int = 24
const DISTANCIA_3D: float = 400.0
const UNIDAD_3D: float = 35.0
const SEGUNDOS_CALMA: float = 8.0
const FUNDIDO: float = 0.8
const VOLUMEN_CAPAS: float = 0.66
const GANANCIA_MINIMA: float = 0.0001
const UMBRAL_CLIMAX: float = 0.8
const MULTIPLICADOR_CLIMAX: float = 4.0
const MEZCLA_FASE_JEFE: Array[float] = [0.0, 0.65, 0.85, 1.0]
const SUBIDA_DERRIBO: float = 0.28
const SUBIDA_GOLPE: float = 0.22
const SUBIDA_COMBO: float = 0.15
const SONDEO_ALERTAS: float = 0.12
const ALERTA_MISIL_DISTANCIA: float = 350.0
const ALERTA_CASCO_FRACCION: float = 0.25
const VOLUMEN_BEEP_SINTETICO: float = -9.0
## v1.1: un perseguidor que se estrella a menos de esto de la nave sacude la cámara (m).
const CHOQUE_TEMBLOR_DISTANCIA: float = 160.0

## [Ruta, volumen dB, variación de tono ± fracción, posicional, voces por ID, intervalo en segundos].
const EFECTOS: Dictionary = {
	&"laser": [SFX + "laser_1.wav", -10.0, 0.06, false, 4, 0.06],
	&"laser_2": [SFX + "laser_2.wav", -10.0, 0.06, false, 4, 0.06],
	&"laser_3": [SFX + "laser_3.wav", -10.0, 0.06, false, 4, 0.06],
	&"laser_cargado": [SFX + "laser_cargado.wav", -9.0, 0.02, false, 1, 0.65],
	&"rayo_perforante": [SFX + "rayo_perforante.wav", -8.0, 0.03, false, 2, 0.16],
	&"misil_lanzamiento": [SFX + "misil_lanzamiento.wav", -9.0, 0.04, false, 4, 0.05],
	&"misil_vuelo": [SFX + "misil_vuelo.wav", -16.0, 0.03, true, 3, 0.1],
	&"fijar": [SFX + "lock_on.wav", -9.0, 0.04, false, 4, 0.04],
	&"lock_listo": [SFX + "lock_listo.wav", -9.0, 0.0, false, 1, 0.18],
	&"alerta_misil": [SFX + "alerta_misil.wav", -7.0, 0.0, false, 1, 0.32],
	&"impacto_escudo": [SFX + "impacto_escudo.wav", -9.0, 0.05, true, 4, 0.05],
	&"impacto_casco": [SFX + "impacto_casco.wav", -7.0, 0.04, false, 2, 0.12],
	&"impacto_enemigo": [SFX + "impacto_enemigo.wav", -13.0, 0.08, true, 4, 0.06],
	&"explosion_chica": [SFX + "explosion_chica.wav", -9.0, 0.09, true, 4, 0.07],
	&"explosion": [SFX + "explosion_mediana.wav", -8.0, 0.08, true, 4, 0.09],
	&"explosion_grande": [SFX + "explosion_grande.wav", -7.0, 0.06, true, 3, 0.14],
	&"explosion_jefe": [SFX + "explosion_jefe.wav", -5.0, 0.03, true, 2, 0.18],
	&"barrel_roll": [SFX + "barrel_roll.wav", -9.0, 0.06, true, 3, 0.15],
	&"desvio_perfecto": [SFX + "desvio_perfecto.wav", -8.0, 0.04, false, 2, 0.15],
	&"turbo_inicio": [SFX + "turbo_inicio.wav", -9.0, 0.04, false, 1, 0.35],
	&"turbo_loop": [SFX + "turbo_loop.wav", -15.0, 0.0, false, 1, 0.4],
	&"freno": [SFX + "freno.wav", -11.0, 0.05, false, 1, 0.25],
	&"motor_loop": [SFX + "motor_loop.wav", -16.0, 0.0, false, 1, 0.5],
	&"vuelta_u": [SFX + "vuelta_u.wav", -9.0, 0.04, false, 1, 0.6],
	&"emp_carga": [SFX + "emp_carga.wav", -8.0, 0.03, false, 1, 0.55],
	&"emp_detonacion": [SFX + "emp_detonacion.wav", -6.0, 0.04, true, 2, 0.2],
	&"recogible": [SFX + "recogible.wav", -8.0, 0.03, false, 3, 0.08],
	&"coleccionable": [SFX + "coleccionable.wav", -8.0, 0.02, false, 2, 0.15],
	&"secreto": [SFX + "secreto.wav", -8.0, 0.02, false, 2, 0.2],
	&"contenedor_abre": [SFX + "contenedor_abre.wav", -10.0, 0.04, true, 2, 0.15],
	&"rescate_ok": [SFX + "rescate_ok.wav", -8.0, 0.0, false, 1, 0.55],
	&"checkpoint": [SFX + "checkpoint.wav", -9.0, 0.0, false, 1, 0.35],
	&"combo_sube": [SFX + "combo_sube.wav", -11.0, 0.02, false, 2, 0.14],
	&"combo_pierde": [SFX + "combo_pierde.wav", -12.0, 0.0, false, 1, 0.3],
	&"escudo_bajo": [SFX + "escudo_bajo.wav", -9.0, 0.0, false, 1, 0.75],
	&"medalla_bronce": [SFX + "medalla_bronce.wav", -8.0, 0.0, false, 1, 0.5],
	&"medalla_plata": [SFX + "medalla_plata.wav", -8.0, 0.0, false, 1, 0.5],
	&"medalla_oro": [SFX + "medalla_oro.wav", -8.0, 0.0, false, 1, 0.5],
	&"medalla_as": [SFX + "medalla_as.wav", -8.0, 0.0, false, 1, 0.5],
	&"ui_mover": [SFX + "ui_mover.wav", -13.0, 0.0, false, 2, 0.05],
	&"ui_aceptar": [SFX + "ui_aceptar.wav", -10.0, 0.0, false, 2, 0.09],
	&"ui_volver": [SFX + "ui_volver.wav", -11.0, 0.0, false, 2, 0.09],
	&"ui_comprar": [SFX + "ui_comprar.wav", -9.0, 0.0, false, 1, 0.22],
	&"ui_error": [SFX + "ui_error.wav", -10.0, 0.0, false, 1, 0.2],
	&"radio_beep_mateo": [SFX + "radio_beep_mateo.wav", -9.0, 0.0, false, 1, 0.02],
	&"radio_beep_clara": [SFX + "radio_beep_clara.wav", -9.0, 0.0, false, 1, 0.02],
	&"radio_beep_krane": [SFX + "radio_beep_krane.wav", -9.0, 0.0, false, 1, 0.02],
	&"radio_beep_mendez": [SFX + "radio_beep_mendez.wav", -9.0, 0.0, false, 1, 0.02],
	&"radio_beep_abaco": [SFX + "radio_beep_abaco.wav", -9.0, 0.0, false, 1, 0.02],
	&"jefe_aviso": [SFX + "jefe_aviso.wav", -8.0, 0.025, true, 2, 0.25],
	&"jefe_fase": [SFX + "jefe_fase.wav", -7.0, 0.0, true, 1, 0.6],
	&"transicion_whoosh": [SFX + "transicion_whoosh.wav", -10.0, 0.0, false, 1, 0.3],
	&"alarma_nave": [SFX + "alarma_nave.wav", -12.0, 0.0, false, 1, 1.2],
	# IDs del juego que reutilizan un archivo del catálogo.
	&"latido": [SFX + "escudo_bajo.wav", -12.0, 0.0, false, 1, 1.0],
	&"laser_enemigo": [SFX + "laser_3.wav", -15.0, 0.09, true, 5, 0.055],
	&"misil_enemigo": [SFX + "misil_lanzamiento.wav", -12.0, 0.08, true, 3, 0.07],
	&"escudo_roto": [SFX + "impacto_casco.wav", -7.0, 0.02, true, 2, 0.3],
	&"raspado": [SFX + "impacto_enemigo.wav", -12.0, 0.08, true, 2, 0.2],
	&"esquiva_enemigo": [SFX + "barrel_roll.wav", -14.0, 0.1, true, 2, 0.18],
	# v1.1 · Perseguidores contra el terreno (reutilizan wav existentes): choque = crujido de casco sobre la explosión de siempre;
	# roce = chispazo corto; el aviso MANIOBRA del HUD suena como un desvío perfecto.
	&"choque_terreno": [SFX + "impacto_casco.wav", -4.0, 0.12, true, 3, 0.1],
	&"roce_terreno": [SFX + "impacto_escudo.wav", -12.0, 0.2, true, 3, 0.12],
	&"hud_maniobra": [SFX + "desvio_perfecto.wav", -7.0, 0.0, false, 1, 0.4],
	# v1.2 · Obstáculos destructibles (wav existentes con otro tono): se agrieta con un crujido seco; se rompe con un estallido sordo.
	&"roca_agrieta": [SFX + "impacto_casco.wav", -11.0, 0.15, true, 3, 0.1],
	&"roca_rompe": [SFX + "explosion_chica.wav", -6.0, 0.18, true, 3, 0.08],
	&"orbe": [SFX + "misil_lanzamiento.wav", -14.0, 0.08, true, 3, 0.12],
	&"onda": [SFX + "emp_detonacion.wav", -10.0, 0.05, true, 2, 0.2],
	&"rayo": [SFX + "rayo_perforante.wav", -9.0, 0.03, true, 3, 0.13],
	&"sobrecalentado": [SFX + "escudo_bajo.wav", -10.0, 0.0, true, 1, 0.5],
	&"relampago": [SFX + "emp_detonacion.wav", -9.0, 0.07, true, 2, 0.15],
	&"aviso_anillo": [SFX + "lock_listo.wav", -9.0, 0.04, true, 2, 0.14],
	&"aviso_bocina": [SFX + "jefe_aviso.wav", -11.0, 0.04, true, 2, 0.28],
	&"aviso_canonera": [SFX + "laser_cargado.wav", -10.0, 0.04, true, 2, 0.22],
	&"aviso_carga": [SFX + "emp_carga.wav", -10.0, 0.04, true, 2, 0.22],
	&"aviso_destello": [SFX + "lock_listo.wav", -10.0, 0.03, true, 2, 0.16],
	&"aviso_doble": [SFX + "lock_listo.wav", -10.0, 0.06, true, 2, 0.16],
	&"aviso_mina": [SFX + "alerta_misil.wav", -11.0, 0.04, true, 2, 0.2],
	&"aviso_panal": [SFX + "emp_carga.wav", -12.0, 0.05, true, 2, 0.18],
	&"aviso_rayo": [SFX + "laser_cargado.wav", -9.0, 0.03, true, 2, 0.22],
	&"aviso_reticula": [SFX + "lock_on.wav", -9.0, 0.06, true, 3, 0.1],
	&"aviso_sirena": [SFX + "alerta_misil.wav", -10.0, 0.03, true, 2, 0.23],
	&"aviso_zumbido": [SFX + "lock_on.wav", -10.0, 0.05, true, 3, 0.1],
	# Fase 10 · Top Gun (reutilizan wav existentes; Sonido sintetiza variantes en runtime cuando procede).
	&"aviso_fijacion": [SFX + "lock_on.wav", -9.0, 0.0, false, 1, 0.06],
	&"bengalas": [SFX + "emp_carga.wav", -7.0, 0.06, true, 3, 0.08],
	&"misil_silbido": [SFX + "transicion_whoosh.wav", -8.0, 0.05, true, 2, 0.18],
	&"esquivado": [SFX + "desvio_perfecto.wav", -8.0, 0.03, false, 2, 0.15],
	&"misil_falla": [SFX + "impacto_enemigo.wav", -11.0, 0.08, true, 3, 0.08],
	&"fijacion_jugador_tono": [SFX + "lock_listo.wav", -9.0, 0.0, false, 1, 0.25],
	# Fase 11 · HUD: entrada de la alerta "objetivo cumplido" (la de escudo bajo usa &"escudo_bajo").
	&"hud_objetivo": [SFX + "rescate_ok.wav", -10.0, 0.0, false, 1, 0.6],
	# Fase 13 · interfaz (sin variación de tono: no consumen Juego.rng). Carteles, conteos, medallas, pausa, derribo.
	&"ui_cartel": [SFX + "transicion_whoosh.wav", -11.0, 0.0, false, 1, 0.4],
	&"ui_cartel_jefe": [SFX + "jefe_aviso.wav", -9.0, 0.0, false, 1, 1.0],
	&"ui_cartel_mision": [SFX + "checkpoint.wav", -10.0, 0.0, false, 1, 0.6],
	&"ui_conteo": [SFX + "ui_mover.wav", -19.0, 0.0, false, 1, 0.05],
	&"ui_conteo_fin": [SFX + "lock_listo.wav", -12.0, 0.0, false, 1, 0.2],
	&"ui_medalla_impacto": [SFX + "explosion_chica.wav", -13.0, 0.0, false, 1, 0.3],
	&"ui_insignia": [SFX + "coleccionable.wav", -12.0, 0.0, false, 2, 0.12],
	&"ui_pausa": [SFX + "freno.wav", -14.0, 0.0, false, 1, 0.25],
	&"ui_reanudar": [SFX + "turbo_inicio.wav", -17.0, 0.0, false, 1, 0.25],
	&"ui_derribado": [SFX + "combo_pierde.wav", -9.0, 0.0, false, 1, 1.0],
	&"ui_carga_lista": [SFX + "lock_listo.wav", -14.0, 0.0, false, 1, 0.5],
	&"ui_puntos": [SFX + "recogible.wav", -20.0, 0.0, false, 1, 0.09],
	# v1.2 · Aerofrenos y overshoot (sintetizados en tools/audio/gen_sfx.py; sin variación de tono: no consumen Juego.rng).
	# aerofreno = chasquido de los paneles + aire; sobrepaso = pasada con Doppler; hud_frena = aviso sutil del tutorial.
	&"aerofreno": [SFX + "aerofreno.wav", -10.0, 0.0, false, 1, 0.25],
	&"sobrepaso": [SFX + "sobrepaso.wav", -7.0, 0.0, false, 1, 0.3],
	&"hud_overshoot": [SFX + "desvio_perfecto.wav", -7.0, 0.0, false, 1, 0.4],
	&"hud_frena": [SFX + "lock_listo.wav", -13.0, 0.0, false, 1, 0.5],
	# v1.4 · MANEJO: tos del motor dañado (golpe sordo, se pide con tono grave), entrar en sobrevuelo, sigilo (te
	# redescubren / te pierden) y aviso del tutorial de cámara lenta. Reutilizan archivos existentes.
	&"motor_tos": [SFX + "impacto_casco.wav", -9.0, 0.12, false, 1, 0.2],
	&"hover_entra": [SFX + "aerofreno.wav", -12.0, 0.0, false, 1, 0.6],
	&"hud_detectado": [SFX + "alerta_misil.wav", -13.0, 0.0, false, 1, 1.0],
	&"hud_oculto": [SFX + "lock_listo.wav", -14.0, 0.0, false, 1, 1.0],
	&"hud_foco": [SFX + "lock_listo.wav", -13.0, 0.0, false, 1, 0.5],
	# v1.2 · Enemigos nuevos (paquete P): sonidos sintetizados propios (tools/audio/gen_sfx.py).
	&"aviso_ariete": [SFX + "aviso_ariete.wav", -8.0, 0.04, true, 2, 0.3],
	&"aviso_divisor": [SFX + "aviso_divisor.wav", -11.0, 0.06, true, 3, 0.12],
	&"division": [SFX + "division.wav", -8.0, 0.08, true, 3, 0.1],
	&"aviso_interferencia": [SFX + "aviso_interferencia.wav", -9.0, 0.03, true, 2, 0.4],
	&"interferencia": [SFX + "interferencia.wav", -10.0, 0.05, true, 2, 0.3],
	&"aviso_francotirador": [SFX + "aviso_francotirador.wav", -7.0, 0.0, true, 2, 0.3],
	&"francotirador_disparo": [SFX + "francotirador_disparo.wav", -6.0, 0.04, true, 2, 0.2],
	&"aviso_vesper": [SFX + "aviso_vesper.wav", -7.0, 0.0, true, 2, 0.25],
}

## Capas alineadas: base, combate, jefe. Las tres se reproducen en bucle.
const MISIONES: Dictionary = {
	&"m1": [MUSICA + "m1_base.ogg", MUSICA + "m1_combate.ogg", MUSICA + "m1_jefe.ogg"],
	&"m2": [MUSICA + "m2_base.ogg", MUSICA + "m2_combate.ogg", MUSICA + "m2_jefe.ogg"],
	&"m3": [MUSICA + "m3_base.ogg", MUSICA + "m3_combate.ogg", MUSICA + "m3_jefe.ogg"],
	&"m4": [MUSICA + "m4_base.ogg", MUSICA + "m4_combate.ogg", MUSICA + "m4_jefe.ogg"],
	&"m5": [MUSICA + "m5_base.ogg", MUSICA + "m5_combate.ogg", MUSICA + "m5_jefe.ogg"],
	&"m6": [MUSICA + "m6_base.ogg", MUSICA + "m6_combate.ogg", MUSICA + "m6_jefe.ogg"],
}

const PISTAS: Dictionary = {
	&"menu": MUSICA + "menu.ogg",
	&"hangar": MUSICA + "hangar.ogg",
	&"victoria": MUSICA + "victoria.ogg",
	&"derrota": MUSICA + "derrota.ogg",
	&"creditos": MUSICA + "creditos.ogg",
	&"cine_intro": MUSICA + "cine_intro.ogg",
	&"cine_entreactos": MUSICA + "cine_entreactos.ogg",
	&"cine_final": MUSICA + "cine_final.ogg",
}
const PISTAS_EN_BUCLE: Array[StringName] = [&"menu", &"hangar", &"creditos"]
