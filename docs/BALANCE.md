# BALANCE — VECTOR ZERO (fase 3D, 24 nov 2026)

Medido con el bot (`--bot --mision=mN --partidas=1 --semilla=S [--dificultad=dificil]`, headless, `--fixed-fps 60`),
nave base VZ-01 Albatros **sin mejoras**, ruta "normal" (directa a los objetivos, sin secretos). 3 semillas en Normal y
1 en Difícil por misión. El informe JSON trae ahora `detalle_muertes` (tipo de golpe, enemigo, tramo, segundo),
`dano_fuentes` e `inicio_tramos`.

**Objetivo** (docs/tareas/fase3d-contenido.md): Normal m1-m2 0-1 muertes, m3-m4 ≤ 3, m5-m6 ≤ 6, todas completadas;
Difícil completadas con ≤ 2× esas muertes. Campaña 60-90 min (cada misión 9-15 min en Normal).

Nota de entorno: la fase 4A cambiaba la geometría de los mundos a la vez (a ratos el árbol no compilaba). La tabla se
midió en una copia aislada = commit 18fc02a + solo los cambios de esta fase (bot, misión, datos de enemigos y oleadas).
Con los mundos nuevos de 4A hay que repetirla (fase 7: bot 20× por misión).

## Resultados

| Misión | Normal: muertes (3 semillas) | Normal: tiempo medio | Difícil: muertes | Objetivo Normal / Difícil | ¿Cumple muertes? |
|---|---|---|---|---|---|
| m1 | 0, 0, 0 | 253 s (4.2 min) | 1 | ≤ 1 / ≤ 2 | sí |
| m2 | 0, 0, 0 | 407 s (6.8 min) | 1 | ≤ 1 / ≤ 2 | sí |
| m3 | 1, 1, 0 | 438 s (7.3 min) | 1 | ≤ 3 / ≤ 6 | sí |
| m4 | 0, 1, 0 | 517 s (8.6 min) | 4 | ≤ 3 / ≤ 6 | sí |
| m5 | 2, 2, 1 | 783 s (13.1 min) | 4 | ≤ 6 / ≤ 12 | sí |
| m6 | 5, 5, 3 | 889 s (14.8 min) | 11 | ≤ 6 / ≤ 12 | sí |
| **Campaña (suma de medias)** | | **3287 s (54.8 min)** | | 60-90 min | NO (duración) |

Todas completadas, 0 eventos "dentro de geometría" y 0 errores de script. Tres corridas (m3 Normal s3, m5 Normal s3, m5 Difícil s1) registraron 1 evento "fuera de volumen" (reubicación por límites: geometría/límites, B-011 / fase 4A).

| Misión | Dificultad | Semilla | Completada | Tiempo | Muertes | Causas (tipo/enemigo) | Medalla |
|---|---|---|---|---|---|---|---|
| m1 | normal | 1 | sí | 262 s (4.4 min) | 0 | — | oro |
| m1 | normal | 2 | sí | 244 s (4.1 min) | 0 | — | plata |
| m1 | normal | 3 | sí | 254 s (4.2 min) | 0 | — | oro |
| m1 | dificil | 1 | sí | 247 s (4.1 min) | 1 | explosion/kamikaze ×1 | oro |
| m2 | normal | 1 | sí | 441 s (7.3 min) | 0 | — | oro |
| m2 | normal | 2 | sí | 425 s (7.1 min) | 0 | — | oro |
| m2 | normal | 3 | sí | 354 s (5.9 min) | 0 | — | plata |
| m2 | dificil | 1 | sí | 294 s (4.9 min) | 1 | laser/interceptor ×1 | oro |
| m3 | normal | 1 | sí | 534 s (8.9 min) | 1 | laser/canonera ×1 | oro |
| m3 | normal | 2 | sí | 368 s (6.1 min) | 1 | explosion/kamikaze ×1 | plata |
| m3 | normal | 3 | sí | 413 s (6.9 min) | 0 | — | oro |
| m3 | dificil | 1 | sí | 513 s (8.5 min) | 1 | misil/orbe ×1 | oro |
| m4 | normal | 1 | sí | 486 s (8.1 min) | 0 | — | plata |
| m4 | normal | 2 | sí | 473 s (7.9 min) | 1 | laser/caza ×1 | bronce |
| m4 | normal | 3 | sí | 591 s (9.9 min) | 0 | — | plata |
| m4 | dificil | 1 | sí | 613 s (10.2 min) | 4 | laser/interceptor ×1, explosion/kamikaze ×1, laser/enjambre ×1, laser/canonera ×1 | oro |
| m5 | normal | 1 | sí | 807 s (13.4 min) | 2 | laser/canonera ×1, explosion/kamikaze ×1 | plata |
| m5 | normal | 2 | sí | 874 s (14.6 min) | 2 | laser/enjambre ×1, misil/misil_fragata ×1 | oro |
| m5 | normal | 3 | sí | 669 s (11.2 min) | 1 | misil/orbe ×1 | plata |
| m5 | dificil | 1 | sí | 892 s (14.9 min) | 4 | laser/espectro ×2, choque/? ×1, laser/interceptor ×1 | oro |
| m6 | normal | 1 | sí | 878 s (14.6 min) | 5 | laser/espectro ×2, misil/espectro ×1, misil/misil_fragata ×1, laser/interceptor ×1 | plata |
| m6 | normal | 2 | sí | 843 s (14.1 min) | 5 | misil/espectro ×2, laser/espectro ×2, explosion/kamikaze ×1 | oro |
| m6 | normal | 3 | sí | 946 s (15.8 min) | 3 | laser/espectro ×1, misil/espectro ×1, misil/misil_fragata ×1 | plata |
| m6 | dificil | 1 | sí | 983 s (16.4 min) | 11 | laser/espectro ×2, laser/enjambre ×2, misil/misil_fragata ×2, explosion/kamikaze ×2, laser/parte_jefe ×2, laser/interceptor ×1 | oro |

## Referencia con la geometría nueva de 4A (árbol de trabajo, Normal, semilla 1)
| Misión | Completada | Tiempo | Muertes | Notas |
|---|---|---|---|---|
| m4 | sí | 985 s | 4 | 1 evento "fuera de volumen" (geometría nueva) — por encima del objetivo (≤ 3) |
| m5 | sí | 843 s | 3 | |
| m6 | sí | 847 s | 4 | |
| m1 (check.sh) | sí | — | 0 | también ruta "explorar", j1..j6 y desafíos de vuelo libre de m1: 0 errores |

## Punto de partida (Normal, semilla 1, antes de esta fase)
| Misión | Resultado | Muertes | Causa principal |
|---|---|---|---|
| m4 | completada, 944 s | 13 | 10 por misil (Espectro / Torreta) |
| m5 | NO (1850 s, tramo 3/5) | 25 | láser y misil de Espectro en la zona abierta |
| m6 | NO (2000 s, tramo 4/5) | 39-51 | láser y misil de Espectro, misiles de Fragata |

## Qué se cambió y por qué

### Bot (jugaba peor que una persona razonable; se arregló antes de tocar números)
1. **Barrel roll por tiempo de impacto**, no por distancia. Rodaba con cualquier misil a < 45 m: uno que persigue por
   detrás cierra a ~20 m/s, así que rodaba 2 s antes del impacto y llegaba sin i-frames. Ahora rueda cuando el misil (u
   orbe/misil de Fragata) llegará en < 0,24 s, y ante balas solo si van a pasar a < 3,2 m en < 0,22 s.
   Solo con esto m4 pasó de 13 a 6 muertes.
2. **Usa la Bomba EMP** (antes nunca): contra 3+ enemigos por delante, un élite (Espectro/Fragata/Cañonera/parte de jefe)
   o para limpiar balas y misiles con el casco bajo. La EMP ahora también apaga misiles enemigos en su radio (GDD §3.1:
   "borra proyectiles enemigos").
3. **Objetivos de zona**: no rompía los blancos mientras hubiera enemigos a 230 m (cada paso "disparar" caducaba a los
   60 s). Ahora se enfoca en el blanco cuando lo tiene a tiro y dispara si le pasa por delante peleando.
4. **Orbes / proyectiles interceptables**: los perseguía por todo el mapa (y se daba la vuelta por los de atrás, girando
   sin fin) y rompía el ataque a 35 m. Ahora solo dispara a los que tiene delante a < 140 m; los demás los esquiva.
5. **Rayos en raíl**: además del barrel roll, se aparta de lado dentro del corredor.

### Misión (lógica)
- **Reintento en zona abierta**: al reaparecer, las oleadas ya derrotadas por completo y las de evento ya lanzadas no se
  repiten (los blancos destruidos ya persistían). Antes cada muerte volvía a soltar todas las oleadas de inicio/tiempo y
  la zona entraba en espiral (m6: una muerte cada 20-40 s). `Oleadas.marcar_superadas()` / `reintentar()`.

### Datos (`src/datos/enemigos.gd`, oleadas de m4 y m6)
| Qué | Antes | Ahora | Por qué |
|---|---|---|---|
| Espectro: daño por haz | 18 | 13 | ~45 % del daño recibido en m4-m6 |
| Espectro: misil daño / giro | 18 / 1,6 rad/s | 12 / 1,25 rad/s | esquivable con turbo o barrel roll |
| Espectro: enfriamiento / dispersión | 2,6 s / 0,03 | 3,4 s / 0,045 | dos parejas a la vez eran un muro de fuego |
| Espectro: escudo / enfriamiento del roll | 70 / 3,5 s | 45 / 5 s | sobrevivía a cada reintento |
| Misil de Fragata: daño / giro | 18 / 1,6 | 14 / 1,3 | 4 por salva |
| Cañonera: giro de la guía | 0,35 rad/s | 0,28 rad/s | con el rayo encendido se puede salir del haz a crucero |
| m4 zona, oleada de torre_2 | 2 Espectros + Portador | 1 Espectro + 2 Cazas + Portador | m4 presenta al Espectro |
| m6 Corona, oleada inicial / t=135 s | 2 / 3 Espectros | 1 / 2 Espectros | encadenaba muertes |

Los misiles enemigos siguen con aviso (HUD + sonido) y son esquivables (barrel roll, turbo o EMP). No se tocaron las
dificultades (multiplicadores del GDD §9) ni los jefes.

## Duración
Ver la columna de tiempo. El bot va directo a los objetivos con puntería asistida perfecta: un jugador real tarda más
(explora la zona abierta, falla tiros, muere más). Referencia: la ruta "explorar" del bot en m1 (secretos y Núcleos)
tarda ~345 s frente a ~250 s de la ruta normal.

PENDIENTES


## Fase 9C · armas por rareza, tienda, pilotos y modo extra (24 nov, Claude Opus)

### Armas (src/datos/rareza.gd): DPS directo frente al láser de serie y qué las hace distintas
| Arma | Rareza | DPS directo | Lo que cambia de verdad | Cómo se consigue |
|---|---|---|---|---|
| Láser gemelo | común | 1,00× | de serie | inicio |
| Cañón de ráfaga | común | ~1,16× (3 pulsos × 0,92 × cadencia 0,42) | ráfagas de 3 pulsos | j1 o 420 cr |
| Escopeta de plasma | rara | ~1,09× a quemarropa (5 perdigones × 0,7 × 0,62) | abanico, alcance 145 m | secreto de m2 o 850 cr |
| Pulso de rebote | rara | 0,90× + 2 rebotes | rebota en rocas y salta al enemigo más cercano (110 m) | secreto de m1 o 920 cr |
| Lanza perforante | épica | 0,95× | atraviesa 3 en fila e ignora escudos frontales | j3 o 1550 cr |
| Haz de arco | legendaria | 1,00× + 2 saltos al 55 % | cadena eléctrica a 55 m | 6 desafíos o 2600 cr |
| Cañón nova | legendaria | 0,95× + área 45 % en 14 m | explota al tocar | j6 o 2850 cr |
| Sable cuántico | legendaria | 1,08× × (1 + crítico 15-45 % según combo) | crítico doble que recarga 2,5 de escudo | 3 Medallas de As o 3100 cr |
| Misil Aguja | común | 1,00× | de serie | inicio |
| Enjambre de micromisiles | rara | 2 × 0,62 por blanco | más giro y velocidad | j2 o 980 cr |
| Torpedo iónico | épica | 1,18×, radio 16 m | perforante; borra las balas enemigas a 25 m | j4 o 1680 cr |
| Mina de gravedad | legendaria | 1,08× + implosión 30 | arrastra al centro a los ligeros (≤ 8 m) | Asalto completo o 2950 cr |

Criterio: ninguna legendaria pasa de ~1,1× en DPS contra un blanco solo; su fuerza está en grupos (arco, nova), en el
combo (sable) o en controlar el campo (mina). Las medallas no se tocan: sus umbrales siguen siendo de puntaje y el
puntaje depende de derribos, tiempo y casco, no del arma.

Medición (bot, Normal, nave base, 2 semillas; puntaje y medalla de m1 y m4):
| Arma | m1 tiempo | m1 puntaje | m1 medalla | m4 tiempo | m4 muertes | m4 puntaje |
|---|---|---|---|---|---|---|
| Láser de serie | 827 / 817 s | 52070 / 47930 | oro / oro | 666 / 924 s (s3: 808 / 621) | 0 / 6 (s3: 0 / 3) | 38304 / 50707 |
| Cañón nova (1,25) | 765 / 669 s (con 1,10) | 47815 / 50175 | oro / oro | 1259 / 663 s (s3: 784 / 524) | 5 / 2 (s3: 1 / 3) | 62339 / 42429 |
| Haz de arco | 818 / 762 s | 49325 / 48985 | oro / oro | 871 / 834 s | 2 / 0 | 40249 / 46640 |
| Sable cuántico | 826 / 832 s | 48380 / 48695 | oro / oro | 742 / 733 s | 2 / 2 | 37073 / 40308 |
El bot ya saca oro con el láser de serie en m1/m4 y las legendarias no suben el puntaje más allá del ruido entre semillas
(±10 %): no rompen las medallas. La zona abierta de m4 tiene mucha varianza con cualquier arma (el láser de serie llega a 6
muertes en la semilla 2). Con el cañón nova a 1,10 el bot se atascaba en esa zona (0,84× contra Fragatas y Cañoneras, 10
muertes y sin terminar): se subió a 1,25. Pendiente: QA 20× con cada legendaria.

### Economía
- Comerciante en campaña (Zona Abierta de m1-m6, a un lado de la entrada): 2 armas por rareza, 2 suministros y 1 pintura;
  se paga con los créditos del hangar. Precios: suministros 120-260 cr; armas 420-3100 cr; pinturas 600-1800 cr.
- Valeria: +15 % de créditos de misión. Pilotos: Clara 900 cr (o completar m2), Krane 1600 (o m5), Valeria 2100 (o 6 platas).
- Modo extra: cartera de la partida (400 cr al empezar, +150 por ronda del Infinito y +320 si hay jefe, +180 por etapa del
  Asalto); lo comprado ahí vale solo para esa corrida. Al terminar llega al hangar 1 cr por cada 250 puntos (tope 1200).
  Una buena corrida (40-60 mil puntos) da 160-240 cr, por debajo de una misión de campaña (450-1100 + puntaje).

### Modo extra
- Infinito: oleadas de 2+ronda cazas, enjambres desde la 2, medios desde la 3, pesados desde la 4; jefe cada 3 rondas
  (j1..j6 en ciclo); vida y daño enemigos +8 % y +5 % por ronda (tope 3×). Una vida. Bot (semilla 1-2): cae en la ronda 4.
- Asalto: 5 etapas (la 5.ª, Krane en el Ónix-V), 2 vidas, comerciante tras las etapas 2 y 4; bono de victoria 12000 +
  tiempo (8000 si se gana en 15 min, -10 por segundo de más). Bot: 229-522 s de juego (un jugador tarda bastante más).


## Fase 10 "Top Gun": misiles de persecución (Normal, m4 y m6, semillas 1-5, 24 nov 2026)
Medido con el bot (`--bot --partidas=5 --semilla=1 --dificultad=normal --informe=...`, como `tools/qa_bot.sh`) en
copias aisladas del árbol (HEAD 9d76ab8, sin los cambios a medias de 9C/11/12), contra `logs/qa_antes_topgun`
(antes de la fase 10). Informes en `logs/qa_despues_topgun/`. "Misil (pool)" = misiles guiados de torreta, Espectro y
persecución (caza/interceptor); "Fragata" = `misil/misil_fragata` (misiles interceptables, no son de la fase 10).

| Corrida | Misión | Semilla 1: muertes / por misil | Semillas 1-5: completadas | Muertes | Muertes por misil | Daño misil (pool) | Daño misil persecución | Daño misil Fragata | Tiempo medio |
|---|---|---|---|---|---|---|---|---|---|
| Antes (qa_antes_topgun) | m4 | 1 / 0 | 5/5 | 7 | 1 | 2444 | — | 308 | 588 s |
| Fase 10 sin arreglos (HEAD) | m4 | 22 / 5 | 4/5 | 23 | 5 | 20 | 0 | 5166 | 961 s |
| **Fase 10 con arreglos** | m4 | 3 / 0 | 5/5 | 12 | 2 | 120 | 0 | 2184 | 1082 s |
| Antes (qa_antes_topgun) | m6 | 4 / 1 | 5/5 | 25 | 9 | 2310 | — | 2156 | 668 s |
| Fase 10 sin arreglos (HEAD) | m6 | 46 / 22 | 4/5 | 152 | 63 | 130 | 0 | 13832 | 1681 s |
| **Fase 10 con arreglos** | m6 | 16 / 10 | 3/5 | 153 | 55 | 100 | 0 | 11844 | 1464 s |

Experimentos (sobre "con arreglos", para encontrar la causa; no aplicados al juego):

| Experimento | Misión | Muertes | Por misil | Daño Fragata | Tiempo medio |
|---|---|---|---|---|---|
| exp1: `oleadas.gd` + `tramo_arena.gd` como en 2ddc5d3 | m4 / m6 | 8 / 43 | 1 / 23 | 1148 / 8344 | 925 / 1366 s |
| exp2: bot sin el desvío "a la cola del caza" | m4 / m6 | 24 / 159 | 9 / 69 | 5474 / 16450 | 1199 / 1653 s |
| exp3: exp1 + `bengala_enemiga_prob` 0 en Normal | m4 / m6 | 3 / 38 | 0 / 17 | 1330 / 6160 | 720 / 961 s |
| exp4: exp1 + `perseguidores_max` 0 en Normal | m4 / m6 | 11 / 32 | 0 / 9 | 644 / 4620 | 834 / 961 s |

Lectura:
- El misil de persecución **no hizo daño en ninguna corrida**: el bot lo esquiva siempre (bengalas a ≤ 95 m). Tampoco
  los de torreta/Espectro (de ~2400 a ≤ 120 de daño). Para una persona sin bengalas a tiempo sí es amenaza: la prueba
  `test_misil_persecucion_alcanza_en_normal_si_no_esquivas` comprueba que alcanza y daña a quien vuela recto a 52 m/s
  (antes, a 56 m/s sin aceleración, no alcanzaba nunca).
- La subida de muertes "por misil" es de la **Fragata**, y viene de que la zona abierta dura 2-3 veces más y entra en
  espiral al morir. La causa principal es el cambio de `Oleadas.reintentar()` / `TramoArena.iniciar()` de 9d76ab8
  (en zonas con `fin = oleadas` ya no se usa el reintento y todas las oleadas vuelven a salir): revertirlo (exp1) baja
  m6 de 153 a 43 muertes. El resto (tiempos aún ~1,5×) apunta a las persecuciones/bengalas enemigas (exp3, exp4) y a
  que el bot, tras soltar bengalas, no rueda (las bengalas no desvían misiles de Fragata). Con 5 partidas el ruido es
  alto (±50 %): no se ajustaron más números para no sobreajustar al bot.
- Criterio "muertes por misil en Normal ≤ +20 %": **se cumple en m4** (semilla 1: 0 → 0; semillas 1-5: 1 → 2, dentro
  del ruido) y **no en m6** (9 → 55), por las causas de arriba, que están fuera de los archivos de la fase 10.

Números elegidos (Normal): misil de persecución del Caza 58 → 86 m/s (aceleración 28 m/s²), del Interceptor 60 → 90 m/s
(30 m/s²), giro sin cambio; `misil_vel_factor` y `misil_giro_factor` = 1,0 en Normal (torreta y Espectro quedan como en
2ddc5d3); esquiva por giro brusco ≥ 1,5 rad/s en libre y, en raíl, lateral ≥ 26 m/s con cambio de rumbo ≥ 14 m/s.


## Arreglo de la espiral de muertes de m4/m6 (B-029, 25 nov 2026, Claude Opus)
Bot, Normal, `--partidas=1 --semilla=S`, en una copia aislada (`git archive` de ac1f08d + los cambios de esta tarea,
comprobado que `res://` era la copia). Línea base: `logs/qa_antes_topgun` (2ddc5d3). Informes: `logs/bal_runs/<corrida>/`.

Causas encontradas:
1. **Oleadas a medias que vuelven enteras.** Todas las zonas de campaña terminan por `salida`, así que la condición
   `fin != oleadas` de `TramoArena.iniciar` solo afectaba a la escena de prueba. La espiral venía del arreglo de B-025:
   la oleada por evento lanzada y no derrotada (la de la Fragata en m4 y m6) volvía a salir **entera y con vida llena**
   en cada muerte. Arreglo: al reintentar vuelve solo lo que seguía vivo y con el daño que llevaba (como las partes del
   jefe en B-024); lo derribado no vuelve; también en zonas `fin: oleadas`. B-025 y B-026 siguen cubiertos.
2. **El bot de QA compraba en el comerciante (fase 9C) la escopeta de plasma** (alcance 145 m) y desde su distancia de
   tiro a los blancos (235 m) ya no cumplía el objetivo de la Corona: m6 s1 sin terminar con 19 muertes. Ahora no compra
   armas que no llegan a TIRO_FIJO (src/bot/control_bot.gd). Sin comerciante, la misma versión bajaba de 65 a 44.
3. **Bengalas/esquivas enemigas de la fase 10** alargaban las zonas (sin persecuciones ni bengalas enemigas, m6 s1-5:
   23 muertes y 742 s). Ajuste de datos: `bengala_enemiga_prob` en Normal 0,30 → 0,15 (src/datos/dificultad.gd).
   Las persecuciones se quedan como estaban (el misil sigue alcanzando a quien vuela recto:
   `test_misil_persecucion_alcanza_en_normal_si_no_esquivas` pasa).
4. Criterio (b): los misiles de torreta y Espectro ya no los frena el tope `misiles_enemigos_max` (vuelven a salir como
   en 2ddc5d3: "sin cambiar las misiones"); el tope solo frena el misil de persecución y cuenta todos los que hay en vuelo.

| Corrida | Misión | Semillas | Completadas | Muertes | Por misil (Fragata) | Daño misil pool | Daño misil Fragata | Tiempo medio |
|---|---|---|---|---|---|---|---|---|
| Antes de la fase 10 (2ddc5d3) | m4 | 1-5 | 5/5 | 7 | 1 (1) | 2466 | 308 | 588 s |
| 2181eca (solo sin la condición `fin != oleadas`) | m4 | 1-5 | 5/5 | 16 | 8 (8) | 278 | 2674 | 852 s |
| **Final** | m4 | 1-5 | 5/5 | **6** | **0 (0)** | 184 | 1036 | 819 s |
| Antes (2ddc5d3) | m4 | 1-10 | 10/10 | 15 | 1 (1) | 4912 | 756 | 585 s |
| Final sin el ajuste de bengalas (r2) | m4 | 1-10 | 10/10 | 11 | 4 (4) | 484 | 2156 | 709 s |
| Antes (2ddc5d3) | m6 | 1-5 | 5/5 | 25 | 9 (6) | 2352 | 2156 | 668 s |
| 2181eca (solo sin la condición `fin != oleadas`) | m6 | 1-5 | 3/5 | 207 | 72 (69) | 458 | 13314 | 1709 s |
| r1: lo derribado no vuelve (aún con vida llena) + (b) | m6 | 1-5 | 4/5 | 65 | 29 (28) | 436 | 10430 | 1398 s |
| Causas 1, 2 y (b) (r2) | m6 | 1-5 | 5/5 | 32 | 16 (16) | 482 | 7266 | 978 s |
| **Final** (r3) | m6 | 1-5 | 5/5 | **23** | **10 (10)** | 108 | 4760 | 984 s |
| Antes (2ddc5d3) | m6 | 1-20 | 20/20 | 108 | 48 (30) | 10468 | 9870 | 710 s |
| Causas 1, 2 y (b) (r2) | m6 | 1-20 | 20/20 | 115 | 58 (57) | 1258 | 26642 | 914 s |
| **Final** (r3) | m6 | 1-20 | 20/20 | **106** | **43 (40)** | 1246 | 22890 | 1003 s |

Otras misiones, semilla 1 (antes → final): m1 0 → 0 muertes (705 → 921 s), m2 1 → 0 (558 → 653 s), m3 1 → 0
(679 → 753 s), m5 2 → 1, 1 por misil de Fragata en ambas (615 → 922 s). Todas completadas, sin ERROR/WARNING.

Experimentos (solo en la copia, no aplicados):
| Experimento | Misión | Semillas | Muertes | Por misil | Tiempo |
|---|---|---|---|---|---|
| r1 sin comerciante | m6 | 1-5 | 44 | 23 | 1146 s |
| r1 sin comerciante + oleada por evento ya lanzada no vuelve nunca (como 2ddc5d3, B-025 sin arreglar) | m6 | 1-8 | 32 (base 47) | 8 (base 19) | 926 s |
| r2 sin persecuciones ni bengalas enemigas | m6 / m4 | 1-5 | 23 / 4 | 11 / 3 | 742 / 758 s |

Lectura:
- Meta (Normal s1-5, muertes y muertes por misil ≤ +20 %): **m4 se cumple** (7 → 6; 1 → 0). **m6 se cumple** (25 → 23;
  9 → 10, +11 %, una muerte) y con 20 semillas también (108 → 106; 48 → 43). Todas completadas.
- La fase 10 por sí sola no empeoraba m6: sin el arreglo de B-025 y sin comerciante, m6 quedaba por debajo de la línea
  base (32 frente a 47 en 8 semillas). Las muertes por misil de torreta/Espectro casi desaparecen (el bot usa bengalas);
  las de la Fragata suben porque ahora la Fragata a medias vuelve tras morir (B-025, comportamiento buscado).
- **Tiempo: no recuperado.** Las zonas abiertas siguen durando más que en 2ddc5d3 en todas las misiones (m6 +47 %,
  m1-m5 +10-50 %), incluso sin muertes y sin persecuciones ni bengalas enemigas (m4: 345-631 s de zona frente a 139-464).
  No se aisló la causa (candidatos fuera de esta tarea: comerciante y armas 9C, mundos de la fase 12, rutas del bot).

## v1.4 · Morir pesa (naves contadas, puntos de control clave y derrota) — 26 nov 2026

Números en `src/datos/vidas.gd` (solo campaña; arcade, Infinito, Asalto y vuelo libre no cambian).

| Dificultad | Naves por misión | Nave al llegar a un punto de control | Puntaje por nave perdida | Paga por nave perdida | Paga por seguir tras una derrota |
|---|---|---|---|---|---|
| Fácil (nueva) | 7 | +1 | −3 % | −5 % | −15 % |
| Normal | 5 | +1 | −5 % | −10 % | −25 % |
| Difícil | 4 | +1 | −6 % | −12 % | −30 % |
| Pesadilla | 3 | 0 | −8 % | −15 % | −35 % |

- Topes: −40 % de puntaje y −60 % de la paga de la misión (base + puntaje; Núcleos, secretos y medallas no se tocan).
- Seguir tras una derrota limita la medalla: 1 vez → plata; 2 o más → bronce. Reintentar la misión desde el inicio es limpio.
- Puntos de control (`"puntos_control"` en cada misión): inicio, zona abierta (mitad) y jefe; en m6 también la huida.
  Los puntos intermedios de los raíles largos ya no cuentan en campaña. Lo destruido en una zona abierta sigue destruido
  al reaparecer (como antes); los raíles previos se vuelven a volar.
- Fácil: enemigos con 85 % de vida, 70 % de daño, balas y cadencia más lentas, 1 misil enemigo a la vez; paga y puntúa ×0,8.

Medición con el bot (Normal, nave base sin mejoras; el bot sigue desde el punto de control tras una derrota):
- Con 4 naves: m6, 8 semillas → 3,9 muertes de media (v1.3: 3,25 en 20 semillas), derrota en 4 de 8 partidas, las 8
  terminadas; m5, 5 semillas → 0,6 muertes, 0 derrotas. Casi todas las muertes caen en la zona abierta, que es punto de control.
- Por eso Normal quedó en 5 naves: con las muertes de la v1.3 (m3 1,4; m4 1,2; m5 1,6; m6 3,25) la probabilidad de agotar
  las naves es de ~1-2 % en m1-m4, ~2-3 % en m5 y ~25-40 % en m6 (el jugador llega a m6 con mejoras; el bot no).
- Con 5 naves (definitivo), m6 semillas 3-6 (las peores de arriba): 5, 3, 4 y 5 muertes → derrota en 1 de 4 (con 4 naves
  eran 3 de 4), las 4 terminadas (856-1386 s).
- Rebobinado comprobado con el bot en Pesadilla (m4, 2 semillas) y Difícil (m3, 2 semillas): 4/4 terminadas, 0 errores.

## v1.5 · Armas por rareza

### Qué se compara

- **Fuego frontal (`primaria`)**. Láser gemelo, Cañón de ráfaga, Pulso de rebote, Lanza perforante, Haz de arco, Cañón nova y Sable cuántico. Todos hacen fuego directo asistido y pueden alcanzar al menos 249 m con la nave quieta y el láser base. Se comparan incluso si tienen especialidades distintas contra grupos.
- **Quemarropa (`primaria`)**. La Escopeta de plasma cubre un abanico de aproximadamente ±0,11 rad con tope de 145 m. Su daño con todos los perdigones solo es representativo a corta distancia. Es el único miembro de su familia.
- **Salva guiada (`secundaria`)**. Misil Aguja, Enjambre de micromisiles, Torpedo iónico y Mina de gravedad. Comparten adquisición, cargador y disparo de una carga por blanco. La Bomba EMP se equipa aparte y carece de rarezas. El rayo cargado del GDD sigue previsto para una fase posterior según `Nave._combate`.

Se cruzan todas las parejas de distinta rareza con el mismo papel y ranura, con `DatosRareza.orden_rareza`. En cada ventana la de menor rareza puede superar hasta un 5 % a la superior, medido sobre el DPS de la superior. Para común frente a legendaria el margen es **0 % en ambas ventanas**. No hay excepciones. La prueba cubre cada mejora de Armas (0 a 5) y, para las primarias, cada escalón temporal (0 a 2). La escopeta se mide y queda disponible para comparar si se añade otra arma de quemarropa.

### Cómo se mide

- Albatros sana, gatillo a fondo o un blanco fijado y soltado a la primera oportunidad. Se parte con el cargador lleno. Se mide el daño esperado contra un blanco ideal de los proyectiles que salen en `[0, 3)` y `[0, 30)`, a 60 ticks/s, sin tiempo de vuelo, fallo de puntería, resistencia del blanco ni bonificaciones de piloto o Núcleos. Ninguna de estas armas tiene sobrecalentamiento.
- El cañón común lanza tres pulsos por ráfaga. Se respeta el reloj de cadencia y el de los pulsos. El daño de la escopeta supone que impactan todos los perdigones. El Sable usa el crítico doble esperado con combo cero (15 %) y llega al 45 % con combo 20. El mismo crítico se sortea para todo el pulso. A combo cero devuelve en promedio 0,375 de escudo por haz que impacta y a combo 20 devuelve 1,125, con límite en el escudo máximo.
- Un misil gasta una carga por blanco incluso si lanza dos micromisiles. Contra el mismo blanco hace daño directo si lo toca o detona junto a él. El área ordinaria se aplica a los demás blancos dentro del radio. El torpedo perfora el escudo frontal del blanco directo y detona. La implosión de la mina suma 30 al impacto directo aun con un solo blanco y ese valor es fijo a todos los niveles. El área de Nova excluye al blanco del golpe directo. Los saltos de arco y rebote necesitan otro blanco.
- La cadencia indicada es nominal por disparo o carga, antes de cuantizar el lanzamiento a ticks. En secundarias la espera entre salvas es de 0,060 s, con fijación inicial en el tick de pulsación y salida al soltar. La recarga es por carga. Con un solo blanco las dos ventanas consumen 7 y 24 cargas al nivel 0, y 10 y 32 al nivel 5, respectivamente. En una salva de grupo se pueden fijar hasta 4 o 6 blancos distintos según el hangar, sujetos al cargador y a 0,20 s entre fijaciones.
- El alcance de una primaria se calcula con la vida del proyectil del pool y la velocidad de la ficha, o con el límite propio de la escopeta. La ficha del escalón láser indica 275/290 m para reforzado/hiper, pero el juego conserva la vida del pool, con un alcance nominal de 270,8/281,7 m para el Láser gemelo en esos escalones. En secundarias, 420 m es el alcance de fijación. La velocidad indica salida y tope. Curvas, movimiento relativo y vida del misil limitan los impactos reales.

### Láser temporal base y secundarias (Albatros)

El nivel de hangar 0 es de serie y el 5 lleva la rama Armas completa. El daño indicado en Utilidad se mide por proyectil, salvo cuando se indican pulsos o cargas. El daño contra tres presupone blancos dentro del radio o en fila, según el arma.

| Arma | Rareza | Hangar | DPS 3 s | DPS 30 s | Cadencia (1/s) | Intervalo / recarga | Alcance (m) | Velocidad (m/s) | Utilidad |
|---|---|---:|---:|---:|---:|---|---:|---:|---|
| Láser gemelo | Común | 0 | 186.67 | 182.00 | 6.50 | 0.154 s | 260.0 | 240.0 | 2 haces con asistencia |
| Láser gemelo | Común | 5 | 298.67 | 291.20 | 6.50 | 0.154 s | 260.0 | 240.0 | 2 haces con asistencia |
| Cañón de ráfaga | Común | 0 | 223.25 | 211.23 | 2.73 | 0.366 s entre ráfagas; 0.055 s entre pulsos | 312.0 | 288.0 | 3 pulsos de 2 haces |
| Cañón de ráfaga | Común | 5 | 357.21 | 337.97 | 2.73 | 0.366 s entre ráfagas; 0.055 s entre pulsos | 312.0 | 288.0 | 3 pulsos de 2 haces |
| Escopeta de plasma | Rara | 0 | 212.33 | 197.63 | 4.03 | 0.248 s | 145.0 | 228.0 | 5 perdigones, apertura ±0.11 aprox. (rad) |
| Escopeta de plasma | Rara | 5 | 339.73 | 316.21 | 4.03 | 0.248 s | 145.0 | 228.0 | 5 perdigones, apertura ±0.11 aprox. (rad) |
| Pulso de rebote | Rara | 0 | 212.80 | 208.32 | 6.17 | 0.162 s | 273.0 | 252.0 | 2 rebotes, búsqueda a 110 m; 50.40 en tres impactos |
| Pulso de rebote | Rara | 5 | 340.48 | 333.31 | 6.17 | 0.162 s | 273.0 | 252.0 | 2 rebotes, búsqueda a 110 m; 80.64 en tres impactos |
| Lanza perforante | Épica | 0 | 214.20 | 201.35 | 4.68 | 0.214 s | 332.8 | 307.2 | Ignora escudo frontal; 64.26 contra hasta 3 en fila |
| Lanza perforante | Épica | 5 | 342.72 | 322.16 | 4.68 | 0.214 s | 332.8 | 307.2 | Ignora escudo frontal; 102.82 contra hasta 3 en fila |
| Haz de arco | Legendaria | 0 | 223.44 | 218.74 | 6.17 | 0.162 s | 291.2 | 268.8 | 2 saltos a 55 m; 37.04 contra tres |
| Haz de arco | Legendaria | 5 | 357.50 | 349.98 | 6.17 | 0.162 s | 291.2 | 268.8 | 2 saltos a 55 m; 59.27 contra tres |
| Cañón nova | Legendaria | 0 | 224.00 | 222.51 | 4.94 | 0.202 s | 249.6 | 230.4 | Área de 14 m; 42.56 contra tres |
| Cañón nova | Legendaria | 5 | 358.40 | 356.01 | 4.94 | 0.202 s | 249.6 | 230.4 | Área de 14 m; 68.10 contra tres |
| Sable cuántico | Legendaria | 0 | 229.91 | 226.62 | 6.89 | 0.145 s | 306.8 | 283.2 | Crítico 15–45 %; 2.5 de escudo por haz crítico |
| Sable cuántico | Legendaria | 5 | 367.85 | 362.60 | 6.89 | 0.145 s | 306.8 | 283.2 | Crítico 15–45 %; 2.5 de escudo por haz crítico |
| Misil Aguja | Común | 0 | 128.33 | 44.00 | 16.67 | 0.060 s entre salvas; 1.60 s por carga (6 al inicio) | 420.0 | 110.0–155.0 | 25.00 de área a 9 m |
| Misil Aguja | Común | 5 | 238.33 | 76.27 | 16.67 | 0.060 s entre salvas; 1.20 s por carga (8 al inicio) | 420.0 | 110.0–155.0 | 32.50 de área a 9 m |
| Enjambre de micromisiles | Rara | 0 | 159.13 | 54.56 | 16.67 | 0.060 s entre salvas; 1.60 s por carga (6 al inicio) | 420.0 | 126.5–178.3 | 2 por carga; 15.50 de área a 7 m por micromisil; giro ×1.35 |
| Enjambre de micromisiles | Rara | 5 | 295.53 | 94.57 | 16.67 | 0.060 s entre salvas; 1.20 s por carga (8 al inicio) | 420.0 | 126.5–178.3 | 2 por carga; 20.15 de área a 7 m por micromisil; giro ×1.35 |
| Torpedo iónico | Épica | 0 | 152.72 | 52.36 | 16.67 | 0.060 s entre salvas; 1.60 s por carga (6 al inicio) | 420.0 | 96.8–136.4 | Perforante; 29.75 de área a 16 m; borra balas a 25.6 m |
| Torpedo iónico | Épica | 5 | 283.62 | 90.76 | 16.67 | 0.060 s entre salvas; 1.20 s por carga (8 al inicio) | 420.0 | 96.8–136.4 | Perforante; 38.67 de área a 16 m; borra balas a 25.6 m |
| Mina de gravedad | Legendaria | 0 | 208.60 | 71.52 | 16.67 | 0.060 s entre salvas; 1.60 s por carga (6 al inicio) | 420.0 | 101.2–142.6 | 27.00 de área a 14 m; 30 de implosión a 34 m; arrastra 60 % a ligeros de radio ≤ 8 m |
| Mina de gravedad | Legendaria | 5 | 357.40 | 114.37 | 16.67 | 0.060 s entre salvas; 1.20 s por carga (8 al inicio) | 420.0 | 101.2–142.6 | 35.10 de área a 14 m; 30 de implosión a 34 m; arrastra 60 % a ligeros de radio ≤ 8 m |

### Escalones temporales de las primarias

Nivel 1 es reforzado y nivel 2 hiperplasma. Ambos duran la ventana completa si se acaban de recoger y el casco no recibe daño. Conservan la cadencia, el enfriamiento y la mecánica de la tabla anterior. Hiperplasma añade un haz por pulso o un perdigón en la escopeta.

| Arma | Escalón láser | DPS 3 s hangar 0 | DPS 30 s hangar 0 | DPS 3 s hangar 5 | DPS 30 s hangar 5 | Alcance (m) | Velocidad (m/s) | Proyectiles por pulso |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Láser gemelo | 1 | 240.00 | 234.00 | 384.00 | 374.40 | 270.8 | 250.0 | 2 |
| Láser gemelo | 2 | 309.99 | 302.24 | 495.98 | 483.58 | 281.7 | 260.0 | 3 |
| Cañón de ráfaga | 1 | 287.04 | 271.58 | 459.26 | 434.53 | 325.0 | 300.0 | 2 |
| Cañón de ráfaga | 2 | 370.75 | 350.78 | 593.19 | 561.25 | 338.0 | 312.0 | 3 |
| Escopeta de plasma | 1 | 273.00 | 254.10 | 436.80 | 406.56 | 145.0 | 237.5 | 5 |
| Escopeta de plasma | 2 | 282.09 | 262.56 | 451.34 | 420.10 | 145.0 | 247.0 | 6 |
| Pulso de rebote | 1 | 273.60 | 267.84 | 437.76 | 428.54 | 284.4 | 262.5 | 2 |
| Pulso de rebote | 2 | 353.39 | 345.95 | 565.42 | 553.51 | 295.8 | 273.0 | 3 |
| Lanza perforante | 1 | 275.40 | 258.87 | 440.64 | 414.20 | 346.7 | 320.0 | 2 |
| Lanza perforante | 2 | 355.71 | 334.37 | 569.14 | 534.99 | 360.5 | 332.8 | 3 |
| Haz de arco | 1 | 287.28 | 281.23 | 459.64 | 449.97 | 303.3 | 280.0 | 2 |
| Haz de arco | 2 | 371.06 | 363.24 | 593.69 | 581.19 | 315.5 | 291.2 | 3 |
| Cañón nova | 1 | 288.00 | 286.08 | 460.79 | 457.72 | 260.0 | 240.0 | 2 |
| Cañón nova | 2 | 371.99 | 369.51 | 595.18 | 591.21 | 270.4 | 249.6 | 3 |
| Sable cuántico | 1 | 295.59 | 291.37 | 472.95 | 466.19 | 319.6 | 295.0 | 2 |
| Sable cuántico | 2 | 381.80 | 376.34 | 610.87 | 602.15 | 332.4 | 306.8 | 3 |

### Inversiones y ajustes

Con los factores anteriores hubo 264 comparaciones de ventana fuera del margen, contando sus repeticiones por escalón y mejora. El Cañón común de ráfaga superaba a Pulso, Lanza, Haz y Nova, y el Enjambre superaba al Torpedo por un 5,08 %. Se elevó solo el factor de daño de esas cinco armas, al centésimo mínimo que deja pasar la regla en todas las ventanas de su familia. La tabla muestra daño esperado contra un blanco, con escalón láser 0.

| Arma | Factor antes → ahora | DPS 3 s antes → ahora (hangar 0) | DPS 30 s antes → ahora (hangar 0) | DPS 3 s antes → ahora (hangar 5) | DPS 30 s antes → ahora (hangar 5) |
|---|---:|---:|---:|---:|---:|
| Pulso de rebote | 0.95 → 1.20 | 168.47 → 212.80 | 164.92 → 208.32 | 269.55 → 340.48 | 263.87 → 333.31 |
| Lanza perforante | 1.32 → 1.53 | 184.80 → 214.20 | 173.71 → 201.35 | 295.68 → 342.72 | 277.94 → 322.16 |
| Haz de arco | 1.05 → 1.26 | 186.20 → 223.44 | 182.28 → 218.74 | 297.92 → 357.50 | 291.65 → 349.98 |
| Cañón nova | 1.25 → 1.60 | 175.00 → 224.00 | 173.83 → 222.51 | 280.00 → 358.40 | 278.13 → 356.01 |
| Torpedo iónico | 1.18 → 1.19 | 151.43 → 152.72 | 51.92 → 52.36 | 281.23 → 283.62 | 89.99 → 90.76 |

Dentro del margen, el Cañón de ráfaga supera al Pulso un 4,91 % en ráfaga y un 1,40 % en sostenido, y a la Lanza un 4,23 % en ráfaga y un 4,91 % en sostenido. El Pulso supera a la Lanza un 3,46 % en sostenido. El Enjambre supera al Torpedo un 4,20 % en ambas ventanas. Estos casos usan el margen general de la prueba. La rareza legendaria cumple el orden estricto frente a la común con y sin mejoras.

Para regenerar las filas, añade `-- --solo=test_armas_rareza --tabla-armas` al comando de pruebas con APPDATA aislado. `DatosRareza.medir_arma` alimenta las tablas y la prueba. La medición se contrasta además con proyectiles del Cañón y de la Escopeta y con salvas reales del Enjambre y de la Mina bajo las mismas condiciones.

## v1.5 · Jefes: progresión con build normal y build fuerte (bot)

Medido el 30 nov 2026 con el bot en la arena de cada jefe (`--jefe=jN`, dificultad Normal, 5 semillas, sin inmortalidad,
5/5 completadas en todas las filas). **Build normal**: Albatros de serie, sin mejoras, láser gemelo y misil Aguja.
**Build fuerte**: las tres ramas del hangar al nivel 5 (`--mejoras=5`), Sable cuántico, Mina de gravedad y la habilidad
Maniobras Águila Negra. "Antes" = v1.4 con los cascos ya sólidos (bloque 3); "después" = con los cambios de abajo.
El tiempo incluye la llegada desde la entrada de la arena (~15 s).

| Jefe | Build | Antes: tiempo (mín-máx) s | Antes: muertes · daño | Después: tiempo (mín-máx) s | Después: muertes · daño · choques con el casco |
|---|---|---|---|---|---|
| Taladro-K7 (M1) | normal | 26.8 (27-27) | 0.0 · 24 | 46.9 (42-52) | 0.0 · 32 · 1.0 |
| Taladro-K7 (M1) | fuerte | 25.7 (24-28) | 0.0 · 27 | 29.5 (23-39) | 0.0 · 18 · 0.8 |
| Arácnea-M4 (M2) | normal | 48.8 (34-62) | 0.6 · 298 | 48.8 (34-62) | 0.6 · 298 · 0.8 |
| Arácnea-M4 (M2) | fuerte | 28.3 (17-44) | 0.0 · 218 | 28.3 (17-44) | 0.0 · 218 · 0.0 |
| Corona-IX (M3) | normal | 99.1 (75-108) | 0.0 · 125 | 99.1 (75-108) | 0.0 · 125 · 0.4 |
| Corona-IX (M3) | fuerte | 40.5 (36-50) | 0.0 · 24 | 40.5 (36-50) | 0.0 · 24 · 0.2 |
| Tempestad-04 (M4) | normal | 88.8 (57-127) | 0.0 · 41 | 126.7 (48-267) | 0.0 · 123 · 0.6 |
| Tempestad-04 (M4) | fuerte | 23.1 (15-32) | 0.0 · 21 | 21.3 (17-24) | 0.0 · 26 · 0.2 |
| Ónix-V · Krane (M5) | normal | 58.8 (36-81) | 0.0 · 188 | 84.1 (50-132) | 0.0 · 296 · 1.8 |
| Ónix-V · Krane (M5) | fuerte | 36.3 (16-69) | 0.0 · 70 | 36.1 (21-66) | 0.0 · 95 · 1.4 |
| ÁBACO-0 (M6) | normal | 183.1 (121-310) | 1.2 · 615 | 183.1 (121-310) | 1.2 · 615 · 3.2 |
| ÁBACO-0 (M6) | fuerte | 58.6 (49-74) | 0.0 · 71 | 58.6 (49-74) | 0.0 · 71 · 2.0 |

Qué se cambió y por qué:
- **Taladro-K7 (J1)** era el más corto con diferencia (27 s; el bot lo tumbaba en unos 6 s de fuego y apenas recibía daño)
  y no tenía nada propio. Rediseñado (docs/BUGS.md B-060): fases con nombre y firma (rayo de taladro que barre; se entierra
  y reaparece soltando anillos, con el núcleo abierto solo 4 s de cada 9; embestida más rápida, esquirlas radiales y dos
  haces que giran), órbita más cerrada y rápida en cada fase, pausas entre ataques más cortas y vida total 1.060 → 1.780.
  Queda en 47 s: sigue siendo el más fácil (es el primero), pero ya da tiempo a ver cada fase.
- **Tempestad-04 (J4)** y **Ónix-V (J5)**: vida ×1,2 y ×1,33. Con la build normal el duelo con Krane (penúltimo jefe) duraba
  menos que los dos anteriores (59 s frente a 99 y 89); ahora 84 s.
- **Sin cambios**: Arácnea (ya castiga: 0,6 muertes de media con la build normal), Corona-IX y ÁBACO-0.
- **Lo que sigue descompensado (anotado, no arreglado)**: con la build fuerte Tempestad-04 cae en ~21 s, menos que el primer
  jefe (30 s). No es cuestión de vida (subirla un 20 % no lo movió): la Mina de gravedad alcanza de un golpe los cuatro nodos
  en fila y el núcleo. Arreglarlo pide separar los nodos o darles resistencia al área, y eso cambia la pelea: queda para
  decidirlo con Juan. La varianza de J4 con la build normal es grande (48-267 s según la semilla).
- Los choques con el casco (columna nueva) son pocos (0-3 por pelea) y ninguno dejó a la nave dentro de la geometría.

Todos los ataques de jefe se anuncian ahora con una alerta en el HUD con el nombre del ataque (roja si hay que apartarse,
amarilla cuando se abre el núcleo), un sonido propio por tipo y, para los que piden maniobra (embestida, rayo, onda,
misiles, salto, proyectiles, refuerzos, núcleo expuesto), una línea del copiloto.

