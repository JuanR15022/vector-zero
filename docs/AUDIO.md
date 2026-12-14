# AUDIO — VECTOR ZERO

Sistema de sonido y música 100 % generado por síntesis procedural propia en Python + `numpy` (semilla fija por archivo, sin samples ni descargas externas).

## Arquitectura y buses
- **Buses de audio:** `Maestro`, `Musica`, `Efectos`, `Radio`.
- **SFX (`assets/audio/sfx/*.wav`):** mono, `44100 Hz`, 16 bit PCM, pico normalizado a `-1.0 dBFS`, sin silencio inicial > `30 ms` y sin clics en inicio/fin (los 5 efectos marcados `[LOOP]` tienen continuidad circular sin saltos).
- **Música (`assets/audio/musica/*.ogg`):** estéreo, `44100 Hz`, `libvorbis -q:a 4` (con respaldo automático a `.wav` si no hay `ffmpeg` en el sistema).
- **Capas adaptativas por misión (`m1`..`m6`):**
  - `<m>_base.ogg`: capa de exploración / crucero (pads, arpegios, pulso y motivo melódico suave).
  - `<m>_combate.ogg`: capa aditiva que se suma encima de `<m>_base` al entrar en combate (batería intensa, bajo rítmico, acentos de arpegio y metales). Comparte exactamente el mismo tempo, tonalidad, compases y progresión armónica que `<m>_base`.
  - `<m>_jefe.ogg`: tema autónomo para el jefe de la misión con el mismo tempo y duración exacta (± 0 ms) que sus capas base/combate.

## Comandos de generación y verificación
```bash
python tools/audio/gen_sfx.py
python tools/audio/gen_musica.py
python tools/audio/verificar_audio.py
```

---

## Música (26 pistas en `assets/audio/musica/`)

| Archivo | Uso | Tonalidad | Tempo | Compases | Duración | Loop | Estilo / instrumentación |
|---|---|---|---:|---:|---:|---|---|
| `m1_base.ogg` | M1 · Umbral de Ceniza (exploración) | Re menor | 124 BPM | 64 | 123.88 s | Sí | Frío y brillante: pads espaciales, pulse arp, pulso suave |
| `m1_combate.ogg` | M1 · Umbral de Ceniza (capa combate) | Re menor | 124 BPM | 64 | 123.88 s | Sí | Capa aditiva: batería four/drive, bajo octavado y acentos |
| `m1_jefe.ogg` | M1 · Jefe Taladro-K7 | Re menor | 124 BPM | 64 | 123.88 s | Sí | Boss en doble tiempo, bajo industrial galopante, brass tenso |
| `m2_base.ogg` | M2 · Garganta de Ocre (exploración) | Mi frigio/menor | 132 BPM | 64 | 116.36 s | Sí | Árido/percusivo: toms en cañón, pluck arp y pads cálidos |
| `m2_combate.ogg` | M2 · Garganta de Ocre (capa combate) | Mi frigio/menor | 132 BPM | 64 | 116.36 s | Sí | Capa aditiva: percusión tribal-sintética, clap y bajo rápido |
| `m2_jefe.ogg` | M2 · Jefe Arácnea-M4 | Mi menor | 132 BPM | 64 | 116.36 s | Sí | Persecución feroz con toms, batería boss y lead saw incisivo |
| `m3_base.ogg` | M3 · Anillo de Cristal (exploración) | Fa# menor | 128 BPM | 64 | 120.00 s | Sí | Cristalino: arpegios FM tipo campana orbital y pads con 7ª |
| `m3_combate.ogg` | M3 · Anillo de Cristal (capa combate) | Fa# menor | 128 BPM | 64 | 120.00 s | Sí | Capa aditiva: batería nítida drive, bajo pulso 16s y arpegios |
| `m3_jefe.ogg` | M3 · Jefe Corona-IX | Fa# menor | 128 BPM | 64 | 120.00 s | Sí | Tensión orbital con cortes rítmicos, campanas y metales |
| `m4_base.ogg` | M4 · Ojo de Azufre (exploración) | Do menor | 126 BPM | 64 | 121.90 s | Sí | Tormentoso: atmósfera densa eléctrica, arpegios sincopados |
| `m4_combate.ogg` | M4 · Ojo de Azufre (capa combate) | Do menor | 126 BPM | 64 | 121.90 s | Sí | Capa aditiva: batería sincopada con crashes y bajo saturado |
| `m4_jefe.ogg` | M4 · Jefe Tempestad-04 | Do menor | 126 BPM | 64 | 121.90 s | Sí | Oleadas eléctricas boss, arpegios vertiginosos y brass |
| `m5_base.ogg` | M5 · Vientre de Hierro (exploración) | Si menor | 136 BPM | 64 | 112.94 s | Sí | Industrial oscuro: golpes metálicos espaciados y pads graves |
| `m5_combate.ogg` | M5 · Vientre de Hierro (capa combate) | Si menor | 136 BPM | 64 | 112.94 s | Sí | Capa aditiva: caja metálica, clangs de yunque y bajo industrial |
| `m5_jefe.ogg` | M5 · Jefe Damián Krane (Ónix-V) | Si menor | 136 BPM | 64 | 112.94 s | Sí | Duelo veloz con contrapunto agresivo, metal y clangs |
| `m6_base.ogg` | M6 · Horizonte Cero (exploración) | La → Si menor | 140 BPM | 72 | 123.43 s | Sí | Épico solar: pads amplios, metales sintéticos y arp cristalino |
| `m6_combate.ogg` | M6 · Horizonte Cero (capa combate) | La → Si menor | 140 BPM | 72 | 123.43 s | Sí | Capa aditiva: batería épica galopante, brass stabs y modulación |
| `m6_jefe.ogg` | M6 · Jefe Final ÁBACO-0 + Escape | La → Si menor | 140 BPM | 72 | 123.43 s | Sí | Clímax sinfónico-electrónico retomando el motivo principal |
| `menu.ogg` | Menú principal | La menor heroico | 96 BPM | 32 | 80.00 s | Sí | Sintetizador cálido y metales heroicos (tema VECTOR ZERO) |
| `hangar.ogg` | Hangar y mejoras | La menor | 96 BPM | 32 | 80.00 s | Sí | Variación táctica y relajada del motivo principal |
| `cine_intro.ogg` | Cinemática 1 · Intro ("Encendido Cero") | Re menor | 112 BPM | 21 | 45.00 s | No | Arco en 5 planos: tensión inicial → ignición → despegue |
| `cine_entreactos.ogg` | Cinemática 2 · Entre Actos ("La Fragua") | Mi menor | 112 BPM | 21 | 45.00 s | No | Calma orbital → señal de Krane → revelación colosal |
| `cine_final.ogg` | Cinemática 3 · Final ("Horizonte Despejado") | La mayor | 96 BPM | 22 | 55.00 s | No | Onda liberadora, calma espacial y regreso triunfal al Faro |
| `victoria.ogg` | Fanfarria de victoria de misión | La mayor | 128 BPM | — | 4.50 s | No | Redoble + acorde de metales brillantes + arpegio cristalino |
| `derrota.ogg` | Corte de derrota | La menor | 84 BPM | — | 4.80 s | No | Caída dramática con brass grave y pads oscuros |
| `creditos.ogg` | Pantalla de créditos finales | La mayor/menor | 104 BPM | 48 | 110.78 s | Sí | Reprise luminoso y extendido del motivo principal |

---

## Efectos de sonido (53 SFX en `assets/audio/sfx/`)

| Archivo | Categoría | Uso | Duración | Loop | Síntesis |
|---|---|---|---:|:---:|---|
| `laser_1.wav` | Armas | Disparo láser jugador (variante 1) | 0.14 s | No | Barrido saw+square+sub + ruido de ataque (1320→290 Hz) |
| `laser_2.wav` | Armas | Disparo láser jugador (variante 2) | 0.14 s | No | Variante aguda +6 % (1400→315 Hz) |
| `laser_3.wav` | Armas | Disparo láser jugador (variante 3) | 0.15 s | No | Variante grave -6 % (1245→270 Hz) |
| `laser_cargado.wav` | Armas | Carga del rayo perforante (`0.75 s`) | 0.75 s | No | Pulso inicial + ascenso armónico trémolo + ruido filtrado |
| `rayo_perforante.wav` | Armas | Disparo del rayo perforante cargado | 0.55 s | No | Descarga saw+square saturada + subgrave + barrido |
| `misil_lanzamiento.wav` | Armas | Lanzamiento de misil propio | 0.38 s | No | Pestillo inicial + silbido ascendente + ruido de ignición |
| `misil_vuelo.wav` | Armas | Propulsor de misil en vuelo | 1.00 s | Sí | Ruido paso-banda circular + motor saw/sine periódico |
| `lock_on.wav` | Armas | Blanco individual fijado | 0.10 s | No | Pulso agudo ascendente sine+tri (1280→1480 Hz) |
| `lock_listo.wav` | Armas | Fijación completa lista para lanzar | 0.22 s | No | Doble confirmación tonal aguda (F6 → C7) |
| `alerta_misil.wav` | Defensa | Aviso de misil enemigo entrante | 0.50 s | Sí | Doble pulso urgente square+sine (1480→1280 Hz) |
| `impacto_escudo.wav` | Defensa | Impacto absorbido por el escudo | 0.26 s | No | Golpe cristalino resonante multi-armónico + chispazo |
| `impacto_casco.wav` | Defensa | Impacto directo al casco del jugador | 0.34 s | No | Golpe grave + crujido bitcrush + micro-alarma breve |
| `impacto_enemigo.wav` | Combate | Impacto de proyectil en enemigo | 0.12 s | No | Golpe seco grave + chasquido metálico corto |
| `explosion_chica.wav` | Explosiones | Destrucción de dron / mina | 0.42 s | No | Barrido ruido 6000→140 Hz + subgrave + bitcrush |
| `explosion_mediana.wav` | Explosiones | Destrucción de caza / torreta / fragata | 0.75 s | No | Detonación media + cuerpo grave saw saturado |
| `explosion_grande.wav` | Explosiones | Destrucción de parte de jefe / estructura | 1.15 s | No | Doble detonación escalonada + subgrave profundo |
| `explosion_jefe.wav` | Explosiones | Destrucción final de jefe | 2.20 s | No | Cadena de 5 explosiones crecientes + caída final grave |
| `barrel_roll.wav` | Vuelo | Tonel defensivo (`0.48 s`) | 0.48 s | No | Barrido aerodinámico Doppler con curva sinusoidal |
| `desvio_perfecto.wav` | Vuelo | Proyectil desviado con barrel roll | 0.42 s | No | Campana metálica inarmónica + arpegio dorado |
| `turbo_inicio.wav` | Vuelo | Activación del turbo | 0.50 s | No | Ignición grave + ascenso de turbina y chorro de aire |
| `turbo_loop.wav` | Vuelo | Postquemador continuo en turbo | 1.20 s | Sí | Turbina armónica + ruido chorro circular |
| `freno.wav` | Vuelo | Activación de freno aéreo | 0.40 s | No | Silbido neumático descendente + caída de turbina |
| `aerofreno.wav` | Vuelo | v1.2: apertura de los aerofrenos articulados | 1.10 s | No | Chasquido mecánico de paneles + ráfaga de aire filtrada que se calma |
| `sobrepaso.wav` | Vuelo | v1.2: un perseguidor se pasa por delante (overshoot) | 0.95 s | No | Pasada Doppler (tono que cae) + soplo de aire |
| `motor_loop.wav` | Vuelo | Motor base continuo de la nave | 1.50 s | Sí | Zumbido estable modulable en tono + aire suave |
| `vuelta_u.wav` | Vuelo | Giro Immelmann 180° en arena | 0.85 s | No | Arco Doppler ascendente/descendente + barrido doble |
| `emp_carga.wav` | Armas | Carga de Bomba de Pulso EMP | 0.65 s | No | Condensador ascendente con trémolo eléctrico |
| `emp_detonacion.wav` | Armas | Detonación de Bomba EMP | 1.10 s | No | Chispazo + caída subgrave breve + gran onda grave |
| `recogible.wav` | Mundo | Recogida de núcleo/célula/carga | 0.25 s | No | Arpegio brillante de 3 notas tri+sine |
| `coleccionable.wav` | Mundo | Recogida de Núcleo de Datos (5/misión) | 0.55 s | No | Acorde arpegiado cristalino + refuerzo grave |
| `secreto.wav` | Mundo | Descubrimiento de zona secreta | 0.70 s | No | Progresión misteriosa ascendente + brillo aéreo |
| `contenedor_abre.wav` | Mundo | Apertura de contenedor secreto | 0.55 s | No | Pestillo metálico + hidráulico + destello |
| `rescate_ok.wav` | Mundo | Rescate completado de nave aliada | 0.75 s | No | Fanfarria breve ascendente con acorde sostenido |
| `checkpoint.wav` | Mundo | Activación de punto de control | 0.42 s | No | Doble tono limpio de baliza orbital (Sol5 → Re6) |
| `combo_sube.wav` | Combate | Sube escalón de multiplicador | 0.16 s | No | Pulso energético ascendente de dos notas |
| `combo_pierde.wav` | Combate | Pérdida o corte de cadena de combo | 0.32 s | No | Dos tonos descendentes filtrados |
| `escudo_bajo.wav` | Defensa | Aviso continuo de escudo agotado/bajo | 0.60 s | Sí | Doble pulso grave-medio descendente |
| `medalla_bronce.wav` | Progresión | Medalla de Bronce obtenida | 0.55 s | No | Tríada breve cálida (Sol4-Si4-Re5) |
| `medalla_plata.wav` | Progresión | Medalla de Plata obtenida | 0.75 s | No | Arpegio brillante de 4 notas (La4→La5) |
| `medalla_oro.wav` | Progresión | Medalla de Oro obtenida | 1.05 s | No | Fanfarria ascendente de 5 notas + acorde cálido |
| `medalla_as.wav` | Progresión | Medalla de As (sin daño al casco) | 1.40 s | No | Escala triunfal de 7 notas + acorde pleno brillante |
| `ui_mover.wav` | UI | Mover cursor en menú | 0.06 s | No | Pulso corto limpio (560→680 Hz) |
| `ui_aceptar.wav` | UI | Confirmar opción en menú | 0.16 s | No | Doble intervalo de quinta ascendente |
| `ui_volver.wav` | UI | Retroceder / cancelar | 0.15 s | No | Deslizamiento breve descendente |
| `ui_comprar.wav` | UI | Compra de mejora en hangar | 0.38 s | No | Arpegio de confirmación + timbre agudo |
| `ui_error.wav` | UI | Acción denegada / créditos insuficientes | 0.24 s | No | Doble zumbido grave bitcrushed |
| `radio_beep_mateo.wav` | Radio | Voz por letra — Mateo Vega | 0.07 s | No | Pulso cálido tri+sine a `520 Hz` |
| `radio_beep_clara.wav` | Radio | Voz por letra — Clara Ríos | 0.06 s | No | Pulso ágil brillante sine+tri a `740 Hz` |
| `radio_beep_krane.wav` | Radio | Voz por letra — Damián Krane | 0.08 s | No | Pulso grave saw+tri paso-banda a `380 Hz` |
| `radio_beep_mendez.wav` | Radio | Voz por letra — Cmdte. Méndez | 0.07 s | No | Pulso firme square+tri paso-banda a `460 Hz` |
| `radio_beep_abaco.wav` | Radio | Voz por letra — ÁBACO-0 | 0.09 s | No | Acorde metálico `290 + 435 Hz` con modulación IA |
| `jefe_aviso.wav` | Jefes | Entrada / alerta de jefe | 1.35 s | No | Cuatro pulsos de sirena grave + golpes subgraves |
| `jefe_fase.wav` | Jefes | Cambio de fase de jefe | 1.05 s | No | Sobrecarga ascendente bitcrushed + impacto grave |
| `transicion_whoosh.wav` | UI / Cine | Transición entre tramos / pantallas | 0.48 s | No | Barrido envolvente de ruido + cuerpo grave |
| `alarma_nave.wav` | Defensa | Alarma crítica de casco (`< 25 %`) | 0.65 s | No | Doble klaxon urgente de cabina |

## Integración

- `DatosAudio` registra los 53 WAV y 26 OGG. Los efectos tienen volumen, variación de tono, tipo de reproducción, límite de voces e intervalo por ID. `Sonido` carga los WAV al primer uso y reutiliza 16 voces 2D y 24 voces 3D. La radio usa una voz dedicada con un beep sintetizado si falta el archivo del personaje.
- Los buses en el juego son `Master`, `Musica`, `Efectos` y `Voces`. `Ajustes` los prepara y aplica el volumen guardado en el momento.
- `musica_mision(id)` conserva la reproducción durante los cambios de tramo de una misma misión. Sus tres capas arrancan juntas, en bucle, y ajustan su peso durante el combate, las rachas de combo y las fases de jefe. La intensidad baja a cero tras unos 8 s de calma. `musica(id_simple)` y `parar_musica(fundido)` controlan las otras pistas y el fundido. Cada cambio de pista usa un fundido cruzado de 0,8 s.
- El inicio de tramo selecciona el tema de misión y el resultado elige victoria o derrota. La pantalla de hangar inicia su tema. La rotura del escudo usa el reparto real del golpe, y las alertas de misil y casco bajo se repiten según los intervalos del catálogo mientras se mantenga la condición.
- En headless o con el controlador Dummy, `Sonido` conserva el último efecto pedido, la pista, la intensidad y el modo jefe. En ese modo carece de reproductores y deja los archivos de audio sin cargar.

### IDs usados en el juego

- Ataques y avisos de enemigos y jefes — `aviso_anillo`, `aviso_bocina`, `aviso_canonera`, `aviso_carga`, `aviso_destello`, `aviso_doble`, `aviso_mina`, `aviso_panal`, `aviso_rayo`, `aviso_reticula`, `aviso_sirena`, `aviso_zumbido`, `esquiva_enemigo`, `jefe_aviso`, `jefe_fase`, `laser_enemigo`, `misil_enemigo`, `onda`, `orbe`, `rayo`, `relampago`, `sobrecalentado`.
- Vuelo, disparo e impactos — `barrel_roll`, `emp_carga`, `emp_detonacion`, `escudo_roto`, `explosion`, `explosion_jefe`, `fijar`, `impacto_escudo`, `laser`, `raspado`.
- Exploración — `checkpoint`, `recogible`, `rescate_ok`, `secreto`.
- Pedidos por el propio autoload — `alerta_misil`, `checkpoint`, `coleccionable`, `combo_pierde`, `combo_sube`, `escudo_roto`, `impacto_casco`, `impacto_escudo`, `latido`, `secreto`.
- Radio — `radio_beep_abaco`, `radio_beep_clara`, `radio_beep_krane`, `radio_beep_mateo`, `radio_beep_mendez`.
