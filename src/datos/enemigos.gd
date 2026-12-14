class_name DatosEnemigos
extends RefCounted
## Los 10 enemigos de La Forja Silente (GDD §6) más sus piezas (mina, torreta de fragata, proyectiles interceptables).
## Se multiplican por datos/dificultad.gd. Todo ataque lleva aviso >= 0,4 s. Lo que no fija el GDD (alcances, giros,
## distancias, tiempos de recarga) es ajuste propio. "protegible": un Portador Égida lo puede cubrir con su escudo.

const TIPOS: Dictionary = {
	# Dron Aguijón: 30 HP, 60 m/s, aviso 0,45 s -> 2 láseres de 10, 150 pts.
	&"caza": {
		"vida": 30.0,
		"radio": 3.2,
		"velocidad": 60.0,
		"giro": 2.0,
		"alcance": 230.0,
		"aviso": 0.45,
		"rafaga": 2,
		"intervalo_rafaga": 0.14,
		"enfriamiento": 2.4,
		"huida": 1.4,
		# Por debajo de esta distancia al jugador rompe el ataque y se aparta (m).
		"distancia_romper": 40.0,
		"dano": 10.0,
		"velocidad_bala": 150.0,
		"dispersion": 0.035,
		"protegible": true,
		"puntaje": 150,
		# Persecución Top Gun y bengalas (fase 10).
		"puede_perseguir": true,
		"usa_bengalas": true,
		"persecucion_distancia": 82.0,
		"persecucion_retraso": 0.35,
		"persecucion_giro": 1.55,
		"persecucion_cono": 0.65,
		"persecucion_tiempo_fijar": 2.2,
		"persecucion_alcance": 240.0,
		"persecucion_enfriamiento": 6.5,
		"persecucion_duracion_max": 7.5,
		"persecucion_anticipo": 1.1,
		"persecucion_perdida_fijar": 0.25,
		"misil_dano": 9.0,
		# Misil de persecución: sale a 58 m/s y acelera 28 m/s² hasta 86 (nave base 52, turbo 95): desde la cola
		# (~82 m) alcanza a quien vuela recto en ~3 s; bengalas, roll, giro cerrado o turbo lo esquivan.
		"misil_velocidad": 58.0,
		"misil_aceleracion": 28.0,
		"misil_velocidad_max": 86.0,
		"misil_giro": 1.05,
		"misil_vida": 5.5,
		"misil_proximidad": 3.8,
		"bengala_recarga": 9.0,
		"bengala_alcance": 130.0,
	},
	# Torreta Centinela: 70 HP, fija, aviso 0,60 s -> abanico de 4 tiros de 12, 250 pts.
	&"torreta": {
		"vida": 70.0,
		"radio": 3.5,
		# Giro de la torreta hacia el jugador (rad/s).
		"giro": 2.5,
		"alcance": 320.0,
		"aviso": 0.6,
		"abanico": 4,
		"apertura": 0.12,
		"enfriamiento": 2.6,
		"dano": 12.0,
		"velocidad_bala": 140.0,
		"dispersion": 0.0,
		# Fase 1: cada N ataques lanza un misil guiado para probar el aviso de misil del HUD.
		"misil_cada": 3,
		"misil_dano": 18.0,
		"misil_velocidad": 70.0,
		"misil_giro": 1.5,
		"misil_vida": 6.0,
		"misil_proximidad": 4.0,
		"protegible": true,
		"puntaje": 250,
	},
	# Kamikaze Brasa: 40 HP, 88 m/s, aviso 0,90 s -> explosión r = 10 m de 34, 220 pts.
	&"kamikaze": {
		"vida": 40.0,
		"radio": 2.6,
		"velocidad": 55.0,
		"velocidad_carga": 88.0,
		"giro": 1.5,
		"distancia_carga": 150.0,
		"aviso": 0.9,
		"dano": 34.0,
		"radio_explosion": 10.0,
		"vida_carga": 4.0,
		"protegible": true,
		"puntaje": 220,
	},
	# Enjambre Chispa: 12 HP, 72 m/s, zumbido + pulso 0,40 s -> 1 disparo rápido de 6, 75 pts c/u.
	&"enjambre": {
		"vida": 12.0,
		"radio": 1.8,
		"velocidad": 72.0,
		"giro": 2.6,
		"alcance": 200.0,
		"aviso": 0.4,
		"sonido_aviso": &"aviso_zumbido",
		"rafaga": 1,
		"intervalo_rafaga": 0.1,
		"enfriamiento": 2.2,
		"huida": 1.0,
		"distancia_romper": 30.0,
		"dano": 6.0,
		"velocidad_bala": 175.0,
		"dispersion": 0.04,
		# Zigzag lateral (peso sobre la dirección deseada) y su frecuencia (rad/s).
		"zigzag_amplitud": 0.8,
		"zigzag_frecuencia": 2.4,
		"protegible": true,
		"puntaje": 75,
	},
	# Interceptor Lanza: 85 HP, 56 m/s, flanquea y esquiva si no está fijado; retícula 0,70 s -> 3 haces de 16, 350 pts.
	&"interceptor": {
		"vida": 85.0,
		"radio": 3.4,
		"velocidad": 56.0,
		"giro": 1.8,
		"alcance": 260.0,
		"aviso": 0.7,
		"sonido_aviso": &"aviso_reticula",
		"rafaga": 3,
		"intervalo_rafaga": 0.12,
		"enfriamiento": 2.8,
		"huida": 1.6,
		"distancia_romper": 45.0,
		"dano": 16.0,
		"velocidad_bala": 165.0,
		"dispersion": 0.03,
		# Ataca desde este desplazamiento lateral al jugador (m).
		"flanco": 70.0,
		# Esquiva lateral si el jugador lo apunta (cono, rad) a menos de esquiva_alcance m sin tenerlo fijado.
		"esquiva_cono": 0.12,
		"esquiva_alcance": 320.0,
		"esquiva_duracion": 0.6,
		"esquiva_enfriamiento": 2.5,
		"esquiva_impulso": 0.9,
		"protegible": true,
		"puntaje": 350,
		# Persecución Top Gun y bengalas (fase 10).
		"puede_perseguir": true,
		"usa_bengalas": true,
		"persecucion_distancia": 76.0,
		"persecucion_retraso": 0.28,
		"persecucion_giro": 1.70,
		"persecucion_cono": 0.62,
		"persecucion_tiempo_fijar": 1.9,
		"persecucion_alcance": 260.0,
		"persecucion_enfriamiento": 5.5,
		"persecucion_duracion_max": 8.0,
		"persecucion_anticipo": 1.1,
		"persecucion_perdida_fijar": 0.25,
		"misil_dano": 10.0,
		"misil_velocidad": 60.0,
		"misil_aceleracion": 30.0,
		"misil_velocidad_max": 90.0,
		"misil_giro": 1.12,
		"misil_vida": 5.8,
		"misil_proximidad": 3.8,
		"bengala_recarga": 7.5,
		"bengala_alcance": 140.0,
	},
	# Minador Panal: 120 HP, 34 m/s, suelta hasta 3 minas de proximidad, 400 pts.
	&"minador": {
		"vida": 120.0,
		"radio": 4.5,
		"velocidad": 34.0,
		"giro": 1.0,
		# Se adelanta a la posición del jugador dentro de `adelanto` s; se aparta si está a menos de distancia_min.
		"adelanto": 2.5,
		"distancia_min": 70.0,
		"alcance": 260.0,
		# Parpadeo antes de soltar cada mina.
		"aviso": 0.5,
		"minas_max": 3,
		"enfriamiento": 3.5,
		"protegible": true,
		"puntaje": 400,
	},
	# Mina de proximidad del Minador: 20 HP; parpadeo rojo rápido 0,80 s -> estalla r = 12 m (28).
	&"mina": {
		"vida": 20.0,
		"radio": 1.6,
		"activacion": 22.0,
		"aviso": 0.8,
		"radio_explosion": 12.0,
		"dano": 28.0,
		"vida_max": 30.0,
		# Deriva lenta (m/s).
		"deriva": 1.5,
		"puntaje": 50,
	},
	# Portador Égida: 95 HP (+140 de escudo frontal), 36 m/s, protege a 2 aliados; arco de carga 0,80 s -> orbe (22).
	&"portador": {
		"vida": 95.0,
		"radio": 4.2,
		"escudo_frontal": 140.0,
		# Coseno del medio ángulo que cubre el escudo (0,34 ~ ±70°).
		"cono_escudo": 0.34,
		"velocidad": 36.0,
		"giro": 0.7,
		"distancia": 150.0,
		"alcance": 320.0,
		"aviso": 0.8,
		"enfriamiento": 3.2,
		"orbe": &"orbe",
		"protegidos": 2,
		"radio_proteccion": 90.0,
		"proteccion_cada": 1.0,
		"puntaje": 450,
	},
	# Orbe lento del Portador (interceptable): 22 de daño.
	&"orbe": {
		"vida": 10.0,
		"radio": 1.6,
		"velocidad": 40.0,
		"giro": 0.9,
		"dano": 22.0,
		"radio_explosion": 6.0,
		"proximidad": 4.0,
		"vida_max": 9.0,
		"puntaje": 25,
	},
	# Cañonera Rayo: 160 HP, 28 m/s, se detiene a media distancia; línea guía 1,0 s -> rayo continuo 1,2 s (24 DPS), 550 pts.
	&"canonera": {
		"vida": 160.0,
		"radio": 5.0,
		"velocidad": 28.0,
		"giro": 0.9,
		"distancia_min": 140.0,
		"distancia_max": 280.0,
		"aviso": 1.0,
		"rayo_duracion": 1.2,
		"dps": 24.0,
		"rayo_alcance": 380.0,
		"rayo_ancho": 2.0,
		# Velocidad con que la guía sigue al jugador (rad/s); con el rayo encendido va a menos de la mitad.
		# Balance fase 3D: 0,35 -> 0,28 (encendido sigue a ~28 m/s a 200 m: se sale del haz a velocidad de crucero).
		"rayo_giro": 0.28,
		"enfriamiento": 3.5,
		"protegible": true,
		"puntaje": 550,
	},
	# Fragata Yunque: 260 HP + 2 torretas de 80, 18 m/s; bocina + brillo 0,90 s -> 4 misiles interceptables (18), 1.200 pts.
	&"fragata": {
		"vida": 260.0,
		"radio": 9.0,
		"velocidad": 18.0,
		"giro": 0.35,
		"distancia": 260.0,
		"alcance": 420.0,
		"aviso": 0.9,
		"enfriamiento": 6.0,
		"misiles": 4,
		"misil_tipo": &"misil_fragata",
		# Posición de las 2 torretas respecto al casco (m).
		"torretas": [Vector3(-4.5, 4.0, 3.0), Vector3(4.5, 4.0, -7.0)],
		"protegible": true,
		"puntaje": 1200,
	},
	# Torreta de la Fragata: 80 HP, +200 pts; aviso 0,6 s -> abanico corto.
	&"torreta_fragata": {
		"vida": 80.0,
		"radio": 2.4,
		"giro": 2.0,
		"alcance": 300.0,
		"aviso": 0.6,
		"abanico": 3,
		"apertura": 0.1,
		"enfriamiento": 3.0,
		"dano": 10.0,
		"velocidad_bala": 140.0,
		"dispersion": 0.0,
		# No lanza misiles (los lanza el casco).
		"misil_cada": 1000000,
		"protegible": true,
		"puntaje": 200,
	},
	# Misil de la Fragata (interceptable): 18 de daño.
	&"misil_fragata": {
		"vida": 8.0,
		"radio": 1.3,
		"velocidad": 40.0,
		"velocidad_max": 70.0,
		"aceleracion": 30.0,
		"giro": 1.3,
		"dano": 14.0, # Balance fase 3D: 18 -> 14 y giro 1,6 -> 1,3.
		"radio_explosion": 6.0,
		"proximidad": 4.0,
		"vida_max": 7.0,
		"puntaje": 40,
	},
	# Balance fase 3D (bot, Normal): daño 18 -> 13, misil 18 -> 12 con giro 1,6 -> 1,25 rad/s (esquivable con turbo
	# o barrel roll), enfriamiento 2,6 -> 3,4 s y dispersión 0,03 -> 0,045: en m4-m6 hacía ~45 % del daño recibido
	# Escudo 70 -> 45 y enfriamiento del barrel roll 3,5 -> 5 s: sobrevivía a cada reintento de la zona (docs/BALANCE.md).
	# Caza Espectro: 140 HP (+70 escudo), 78 m/s, barrel roll defensivo, en parejas; doble destello 0,55 s -> 2 haces
	# de 18 + 1 misil, 750 pts.
	&"espectro": {
		"vida": 140.0,
		"escudo": 45.0,
		"escudo_espera": 4.0,
		"escudo_recarga": 12.0,
		"radio": 3.4,
		"velocidad": 78.0,
		"giro": 2.3,
		"alcance": 260.0,
		"aviso": 0.55,
		"sonido_aviso": &"aviso_doble",
		"rafaga": 2,
		"intervalo_rafaga": 0.12,
		"enfriamiento": 3.4,
		"huida": 1.3,
		"distancia_romper": 40.0,
		"dano": 13.0,
		"velocidad_bala": 175.0,
		"dispersion": 0.045,
		# Fase 7: 12 -> 10 de daño y giro 1,25 -> 1,1 rad/s: los misiles del Espectro eran ~40 % del daño en Difícil
		# (m4 7 muertes de media, objetivo <= 6).
		"misil_dano": 10.0,
		"misil_velocidad": 75.0,
		"misil_giro": 1.1,
		"misil_vida": 6.0,
		"misil_proximidad": 4.0,
		# Barrel roll defensivo: dura roll_duracion s y se desplaza roll_lateral m/s; si lo apuntan (roll_cono rad) o
		# lo golpean, y no lo hizo hace menos de roll_enfriamiento s.
		"roll_duracion": 0.45,
		"roll_enfriamiento": 5.0,
		"roll_lateral": 40.0,
		"roll_cono": 0.08,
		# Distancia lateral entre los dos de la pareja al atacar (m).
		"separacion_pareja": 26.0,
		"protegible": true,
		"puntaje": 750,
		# Persecución Top Gun y bengalas (fase 10).
		"puede_perseguir": true,
		"usa_bengalas": true,
		"persecucion_distancia": 70.0,
		"persecucion_retraso": 0.22,
		"persecucion_giro": 2.05,
		"persecucion_cono": 0.68,
		"persecucion_tiempo_fijar": 1.6,
		"persecucion_alcance": 280.0,
		"persecucion_enfriamiento": 4.5,
		"persecucion_duracion_max": 8.5,
		"persecucion_anticipo": 1.1,
		"persecucion_perdida_fijar": 0.25,
		"bengala_recarga": 6.0,
		"bengala_alcance": 155.0,
	},
	# Proyectiles interceptables de jefe: esferas voltaicas / guiadas (J4, J6) y rocas arrojadas (J1).
	&"esfera": {
		"vida": 14.0,
		"radio": 2.2,
		"velocidad": 45.0,
		"giro": 1.2,
		"dano": 20.0,
		"radio_explosion": 7.0,
		"proximidad": 4.5,
		"vida_max": 10.0,
		"puntaje": 30,
	},
	&"roca_jefe": {
		"vida": 30.0,
		"radio": 3.5,
		"velocidad": 55.0,
		"giro": 0.25,
		"dano": 24.0,
		"radio_explosion": 7.0,
		"proximidad": 5.0,
		"vida_max": 7.0,
		"puntaje": 30,
	},
	# --- v1.2 · Enemigos nuevos (paquete P). Cada uno con aviso >= 0,4 s, color propio y su contraataque. ---
	# Ariete Bisonte: 130 HP, blindaje frontal que para el láser (no misiles ni explosiones); bramido 0,9 s -> embestida
	# recta a 118 m/s (choque de 26). Tras la carga se pasa de largo y gira despacio: la cola queda expuesta. 500 pts.
	&"ariete": {
		"vida": 130.0,
		"radio": 4.6,
		"velocidad": 40.0,
		"giro": 0.7,
		# Se queda a esta distancia encarando al jugador y carga si lo tiene a menos de alcance_carga m.
		"distancia": 170.0,
		"alcance_carga": 260.0,
		"aviso": 0.9,
		"sonido_aviso": &"aviso_ariete",
		"velocidad_carga": 118.0,
		"giro_carga": 0.22,
		"carga_max": 2.6,
		"dano_choque": 26.0,
		# Distancia de impacto de la embestida (centro a centro, m).
		"radio_choque": 7.5,
		# Tras la carga: s girando despacio (expuesto), su velocidad y su giro.
		"recuperar": 2.6,
		"velocidad_recuperar": 18.0,
		"giro_recuperar": 0.55,
		"enfriamiento": 3.0,
		# Coseno del medio ángulo del blindaje (0,3 ~ ±72°): de frente el láser rebota; de lado o por detrás entra.
		"cono_blindaje": 0.3,
		"protegible": false,
		"puntaje": 500,
	},
	# Dron Hidra: 70 HP, 58 m/s, ráfaga de 2 (aviso 0,5 s). Derribado se parte en 3 Hidras menores (una sola generación).
	&"divisor": {
		"vida": 70.0,
		"radio": 3.4,
		"velocidad": 58.0,
		"giro": 1.9,
		"alcance": 220.0,
		"aviso": 0.5,
		"sonido_aviso": &"aviso_divisor",
		"rafaga": 2,
		"intervalo_rafaga": 0.14,
		"enfriamiento": 2.6,
		"huida": 1.3,
		"distancia_romper": 40.0,
		"dano": 9.0,
		"velocidad_bala": 150.0,
		"dispersion": 0.04,
		# Al caer suelta "crias" del tipo "cria", separadas "cria_separacion" m y aturdidas "cria_aturdido" s (despliegue).
		"crias": 3,
		"cria": &"divisor_cria",
		"cria_separacion": 7.0,
		"cria_aturdido": 0.6,
		"protegible": true,
		"puntaje": 300,
	},
	# Hidra menor: 14 HP, rápida, 1 disparo de 5. No se divide.
	&"divisor_cria": {
		"vida": 14.0,
		"radio": 1.7,
		"velocidad": 74.0,
		"giro": 2.8,
		"alcance": 180.0,
		"aviso": 0.4,
		"sonido_aviso": &"aviso_zumbido",
		"rafaga": 1,
		"intervalo_rafaga": 0.1,
		"enfriamiento": 2.4,
		"huida": 0.9,
		"distancia_romper": 28.0,
		"dano": 5.0,
		"velocidad_bala": 170.0,
		"dispersion": 0.05,
		"crias": 0,
		"protegible": true,
		"puntaje": 60,
	},
	# Bloqueador Velo: 110 HP, lento, no dispara. Chisporroteo 1,2 s -> campo de interferencia de 280 m: sin radar y sin
	# fijación de misiles mientras el jugador esté dentro. Al caer vuelven radar y fijación. 450 pts.
	&"bloqueador": {
		"vida": 110.0,
		"radio": 4.0,
		"velocidad": 24.0,
		"giro": 0.8,
		"distancia": 210.0,
		"aviso": 1.2,
		"sonido_aviso": &"aviso_interferencia",
		"radio_interferencia": 280.0,
		# Cada tick renueva la interferencia este tiempo (s): al caer el Bloqueador se va sola en ese margen.
		"interferencia_pulso": 0.25,
		# Prioridad para el bot (menor = antes) mientras interfiere.
		"prioridad_bot": 0.3,
		"protegible": true,
		"puntaje": 450,
	},
	# Francotirador Aguja: 80 HP, a 300-520 m. Línea de puntería que se carga 1,8 s siguiendo al jugador y se queda fija
	# los últimos 0,45 s (zumbido que sube) -> disparo instantáneo de ~29. Se esquiva con un quiebro lateral o barrel roll.
	&"francotirador": {
		"vida": 80.0,
		"radio": 3.8,
		"velocidad": 26.0,
		"giro": 1.2,
		"distancia_min": 300.0,
		"distancia_max": 520.0,
		"alcance": 600.0,
		"aviso": 1.8,
		"sonido_aviso": &"aviso_francotirador",
		"fijar_antes": 0.45,
		"disparo_duracion": 0.12,
		"dps": 240.0,
		"ancho": 1.4,
		# Giro de la línea mientras se carga (rad/s): sigue bien al jugador hasta que se queda fija.
		"rayo_giro": 0.9,
		"enfriamiento": 4.5,
		"prioridad_bot": 0.7,
		"protegible": true,
		"puntaje": 400,
	},
	# VESPER: as rival con nombre. Caza prototipo de La Forja pilotado por una copia táctica de ÁBACO que estudia cómo
	# vuela Mateo (apunta hacia el lado al que suele romper). Más duro y listo que un Espectro: escudo, barrel roll,
	# bengalas, persecución de as y misil cada 3 ráfagas. En las misiones de "retirada_en" se retira dañado (o al pasar
	# "retirada_tiempo" s); en las demás se le derriba de verdad. Balance con el bot (Normal): 360+80 de vida -> 220+60, barrel roll cada 3,2 -> 5,5 s y
	# retirada a los 75 -> 45 s (el bot no lo bajaba y en m5 era el 1.º en daño). 2.500 pts (+1.000 si lo obligas a retirarse).
	&"vesper": {
		"vida": 220.0,
		"escudo": 60.0,
		"escudo_espera": 3.5,
		"escudo_recarga": 14.0,
		"radio": 3.4,
		"velocidad": 80.0,
		"giro": 2.5,
		"alcance": 280.0,
		"aviso": 0.6,
		"sonido_aviso": &"aviso_vesper",
		"rafaga": 3,
		"intervalo_rafaga": 0.1,
		"enfriamiento": 2.8,
		"huida": 1.0,
		"distancia_romper": 42.0,
		"dano": 10.0,
		"velocidad_bala": 185.0,
		"dispersion": 0.035,
		"misil_cada": 3,
		"misil_dano": 10.0,
		"misil_velocidad": 76.0,
		"misil_giro": 1.1,
		"misil_vida": 6.0,
		"misil_proximidad": 4.0,
		"roll_duracion": 0.45,
		"roll_enfriamiento": 5.5,
		"roll_lateral": 44.0,
		"roll_cono": 0.07,
		# Lectura del piloto: peso de cada observación (15 por s) y desvío (m) hacia el lado al que suele romper.
		"lectura_peso": 0.12,
		"lectura_desvio": 26.0,
		# Retirada: fracción de vida a la que se va, s máximos en combate, s de huida y su velocidad, bono por forzarla.
		"retirada_umbral": 0.4,
		"retirada_tiempo": 45.0,
		"retirada_duracion": 3.0,
		"retirada_velocidad": 150.0,
		"bono_retirada": 1000,
		"retirada_en": [&"m2", &"m4"],
		# Modos extra: se le derriba de verdad, pero si el duelo pasa de estos segundos rompe contacto y se va (sin bono):
		# así una etapa nunca se queda sin poder terminar con él como último enemigo (QA: Asalto, 1000 s con VESPER al 15 %).
		"retirada_tardia": 75.0,
		"retirada_tardia_en": [&"infinito", &"asalto"],
		# Distancia a la que se anuncia (cartel y Eventos.vesper_aparece).
		"anuncio_distancia": 650.0,
		"prioridad_bot": 0.6,
		"protegible": false,
		"puntaje": 2500,
		"puede_perseguir": true,
		"usa_bengalas": true,
		"persecucion_distancia": 66.0,
		"persecucion_retraso": 0.18,
		"persecucion_giro": 2.25,
		"persecucion_cono": 0.7,
		"persecucion_tiempo_fijar": 1.45,
		"persecucion_alcance": 290.0,
		"persecucion_enfriamiento": 4.0,
		"persecucion_duracion_max": 9.0,
		"persecucion_anticipo": 1.15,
		"persecucion_perdida_fijar": 0.2,
		"misil_aceleracion": 30.0,
		"misil_velocidad_max": 90.0,
		"bengala_recarga": 7.0,
		"bengala_alcance": 160.0,
	},
}

## Frecuencia de la IA (Hz): el cerebro decide 15 veces por segundo (escalonado); el movimiento es por tick.
const IA_HZ: float = 15.0
## Distancia por delante a la que mira el rayo de evasión de obstáculos.
const EVASION_DISTANCIA: float = 45.0
## IA del caza y de los que heredan de él (Enjambre, Interceptor, Espectro): inicio de la persecución (distancia mínima
## al jugador; producto frente·posición por debajo del cual está "detrás"; de frente solo a menos de `frente_max` m y con
## esta probabilidad), bengalas por salva y quiebre evasivo ante un misil (duración, i-frames contra proyectiles y
## velocidad lateral). Antes escritos en caza.gd (regla 10, revisión final).
const CAZA_IA: Dictionary = {
	"persecucion_distancia_min": 25.0,
	"detras_dot": -0.15,
	"persecucion_frente_max": 175.0,
	"persecucion_prob_frente": 0.35,
	"bengalas_salva": 3,
	"evasion_duracion": 0.42,
	"evasion_esquiva": 0.34,
	"evasion_velocidad": 34.0,
}

## v1.2 · Tipos nuevos (paquete P) en el orden en que se presentan, y tope de enemigos vivos a la vez por misión
## (ARQUITECTURA §5: <= 40 activos). Las pruebas suman lo peor de cada oleada (las Hidras cuentan con sus crías).
const NUEVOS: Array[StringName] = [&"divisor", &"ariete", &"vesper", &"francotirador", &"bloqueador"]
const TOPE_SIMULTANEOS: int = 40
const TOPE_OLEADA: int = 16

static func tipo(id: StringName) -> Dictionary:
	return TIPOS[id]
