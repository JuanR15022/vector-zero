# VOCES — voces habladas de VECTOR ZERO (v1.2, paquete K; v1.4: calidad y copiloto, §8)

Todas las líneas habladas (radio, cinemáticas, briefings y fragmentos de archivo) tienen voz generada con un TTS **local**
(Piper), con un filtro de radio por personaje, ducking de música y efectos y subtítulos grandes. La voz es siempre en
español; con el juego en inglés, el subtítulo sale en inglés.

## 1. Qué se instaló y de dónde (fuera de git, en `tools/piper/`)
- **Piper 1.8.0** (`piper-tts` en PyPI, proyecto OHF-Voice/piper1-gpl, https://pypi.org/project/piper-tts/1.8.0/),
  en un venv propio: `tools/piper/venv` (Python 3.13). Licencia del programa: GPL-3.0. Solo se usa como herramienta;
  el audio que genera no queda sujeto a la GPL. Dependencias instaladas por pip: onnxruntime 1.32.0 (MIT), numpy 2.5.5,
  protobuf 7.36.2, flatbuffers 25.12.19, packaging, pathvalidate.
- **Por qué no el binario de Windows** de rhasspy/piper (release 2023.11.14-2, piper_windows_amd64.zip): se probó y
  no sirve para las mejores voces en español (davefx, sharvard, ald-medium dicen "Requires Piper 1.5 or higher" y el
  binario falla con `"aɪ" is not a single codepoint`). Ese repositorio está archivado y no hay binario 1.5+ para
  Windows; se borró.
- **Voces** de https://huggingface.co/rhasspy/piper-voices (rama main), `tools/piper/voces/<voz>/` (.onnx, .onnx.json y
  MODEL_CARD). Reinstalar todo: `bash tools/voces/instalar_piper.sh`.

## 2. Escaneo de seguridad (SkillSpector, `--no-llm`, 25 nov 2026)
`escanear.cmd tools\piper --no-llm --format json`: riesgo "CRITICAL", 3 984 hallazgos HIGH, **todos dentro de
`venv/`** y de solo dos reglas: SC8 (1 404: el paquete trae bytecode .pyc) y SC9 (2 580: "artefacto ejecutable fuera de
la cobertura del analizador": .py, .pyd, .dll y .exe). Cero hallazgos en las voces (.onnx, .json, MODEL_CARD).
**Veredicto (revisión a mano): falso positivo por contexto.** SkillSpector está hecho para skills; un venv de Python
siempre lleva .py, .pyc, .pyd y .dll. Los paquetes vienen de PyPI (pip, TLS) en versiones fijas. En el paquete `piper`
solo tocan la red `download_voices.py`, `http_server.py` y el fonetizador chino (urllib); la generación del juego no
los usa (carga el .onnx local y fonetiza con espeak-ng incluido). La cobertura del escáner sobre el venv fue parcial
(6,9 %): el código de las dependencias no lo inspeccionó; la confianza descansa en su procedencia (PyPI oficial).

## 3. Voces probadas y licencias (leídas de cada MODEL_CARD)
| Voz | Idioma, timbre | Licencia del dataset | Veredicto |
|---|---|---|---|
| es_MX-ald-medium | es-MX, hombre | Unlicense (base rdh: CC0) | **Usada** (Mateo) |
| es_MX-claude-high | es-MX, mujer | Apache-2.0 según su MODEL_CARD | **Usada** (Clara, Vesper). OJO: el dataset es un Space de HuggingFace (HirCoir/Piper-TTS-Spanish) que declara Apache-2.0 pero no dice quién grabó la voz: procedencia sin verificar |
| es_ES-sharvard-medium | es-ES, 2 hablantes (M y F) | CC BY 3.0 (Sharvard, Univ. de Edimburgo); base hifi_tts_92 CC BY 4.0 | **Usada** (Méndez = F; ÁBACO y registro = M). Pide **atribución** (en CREDITS.md) |
| es_ES-davefx-medium | es-ES, hombre | CC0 (base rdh CC0) | **Usada** (Krane, narrador) |
| es_ES-carlfm-x_low | es-ES, hombre, 16 kHz | Dominio público | **Usada** (piloto rescatado: la baja calidad pasa por radio rota) |
| es_AR-daniela-high | es-AR, mujer | CC BY-SA 4.0 (OpenSLR 61); afinada desde en_US lessac | **Descartada**: share-alike sobre el audio dudoso y la base lessac tiene licencia propia no verificada |
| es_ES-mls_10246-low, es_ES-mls_9972-low | es-ES, 16 kHz | CC BY 4.0 | **Descartadas**: medidas rotas (frases de 5 s salían de 11 a 20 s: pausas o balbuceo) |
| es_MX-ald-x_low | es-MX | sintética desde ald-medium | **Descartada**: es la misma voz que ald-medium, peor |

No hay más voces en español en piper-voices (nov 2026). Solo hay dos femeninas limpias (claude y sharvard F), por eso
Clara y Vesper comparten modelo con ajustes y filtro muy distintos.

## 4. Voz de cada personaje (`tools/voces/voces.json`)
| Personaje | Voz | Ajustes | Filtro radio / cine |
|---|---|---|---|
| mateo (protagonista) | ald (MX) | 0,94 de duración (más ágil), tono natural | radio / cine |
| clara (compañera) | claude (MX) | 0,93, +0,5 semitonos, más variación | radio / cine |
| mendez (mando) | sharvard F (ES) | 1,04, −1,5 semitonos, prosodia estable | mando (radio limpia de puente) / cine |
| krane (rival, luego aliado) | davefx (ES) | 1,02, −2 semitonos | radio_sucia (más saturada) / cine |
| abaco (IA villana) | sharvard M | 1,10, −3 semitonos, prosodia casi plana | sintético (modulación en anillo 55 Hz, peine metálico, bits) / sintético suave |
| vesper (as rival, IA fría) | claude | 1,06, −2,5 semitonos, prosodia plana | frío (peine 2,2 ms + eco corto, sin estática) / frío suave |
| piloto_rescatado | carlfm | 0,98 | auxilio (banda estrecha, estática fuerte, 3 cortes de señal) |
| registro (fragmentos de archivo) | sharvard M | 1,04, −1 semitono | registro (memoria vieja: anillo leve, bits, siseo) |
| narrador (rótulos de cinemática) | davefx | 1,12, −3 semitonos | cine |

CINE_POS_06/07 (la transmisión de ÁBACO-1) se sobrescriben a la voz de ÁBACO (`"sobrescribir"` en voces.json).
Vesper aún no tiene líneas en este árbol (las añade otro paquete): su voz está lista y se generará sola.

## 5. Proceso de audio
Piper → remuestreo (cambio de tono, compensando la duración) → recorte de silencios → (anillo / peine / eco) → pasa-banda
→ compresor → saturación → pasa-banda otra vez → normalización por **RMS de la parte hablada a −19 dBFS** (todos los
personajes igual de fuertes) → estática y chasquido de canal → limitador suave a −1,5 dBFS → Ogg Vorbis mono 22 050 Hz,
calidad 2. Todo determinista (semilla por clave).

Medidas de la generación del 25 nov (297 líneas, 8,4 MB, 1 618 s): RMS hablado entre −19,9 y −19,0 dB en todos los
personajes; pico máximo −3,2 dB; **0 muestras recortadas**; ritmo de 10 a 21 caracteres por segundo (normal en
español, sin voces desbocadas); líneas de radio de 3 a 7 s, fragmentos de archivo ~7,4 s, briefings 25–29 s.
**Nadie las ha oído todavía**: Juan decide de oído. Para cambiar una voz basta editar voces.json y volver a generar.

## 6. Cómo regenerar
```
bash tools/voces/instalar_piper.sh            # una vez (descarga Piper y las 5 voces)
py -3.13 tools/voces/generar_voces.py          # incremental: solo lo que cambió (texto, personaje, voz o filtro)
py -3.13 tools/voces/generar_voces.py --solo=radio_m2,cine_intro   # por prefijo de clave
py -3.13 tools/voces/generar_voces.py --forzar --limpiar           # todo de nuevo y borra .ogg huérfanos
py -3.13 tools/voces/generar_voces.py --lista                      # qué líneas encontró y con qué personaje
```
Después, importar en Godot (`--import`, lo hace check.sh). El generador **descubre las líneas en el código** (no hay
lista fija): diccionarios con `"personaje"` + `"clave"` en `src/` (guion de radio, cinemáticas, poscréditos y lo que se
añada con ese formato), variantes "tras_final", llamadas `Radio.decir(&"x", "CLAVE")` y los patrones de voces.json para
claves calculadas (`brief_mN` → Méndez, `ARCH_Mn_k` → registro, `RADIO_PRESA_*` → Clara). Textos con formato
(`%d`, `%s`) se saltan. Un personaje sin voz configurada usa la de Mateo y lo avisa. Pronunciación: tabla
`"pronunciacion"` de voces.json (VZ-01, Corona-IX, Ónix-V...) y reglas generales (ceros a la izquierda dígito a dígito,
"Nébula-6" sin "menos", mayúsculas a minúscula). Índice con hash: `tools/voces/indice_voces.json`; informe de medidas:
`logs/voces_informe.txt`.

## 7. En el juego
- `DatosVoces` (src/datos/voces.gd): rutas, ducking (−9 dB música, −5 dB efectos, rampa 0,2 s / 0,7 s), colas de
  pantalla, tamaños de subtítulos. Archivo: `res://assets/voces/es/<clave en minúsculas>.ogg`.
- `Sonido.reproducir_voz(clave)` (bus Voces, volumen "Radio y voces" en Opciones › Audio; el botón Probar dice una línea).
  En headless es un no-op (las pruebas lo simulan con `Sonido.voces_simuladas`).
- Radio: la línea suena y dura en pantalla lo que el audio + 0,6 s; sin archivo, como antes (texto y "beeps").
  El panel de radio escribe al ritmo de la voz y quita los beeps.
- Subtítulos (`Subtitulos`, src/ui/subtitulos.gd): abajo al centro, nombre corto en el color del personaje, letra
  30 px a 1080p × tamaño (100/115/130/150 %), fondo opcional, encendido/apagado (Opciones › Accesibilidad, en Ajustes).
- Cinemáticas y briefings: la voz suena con su subtítulo; si la voz es más larga que el subtítulo, el plano se alarga
  (`DatosVoces.ajustar_planos`; un briefing reparte su voz entre sus dos planos). El texto del subtítulo crece con el
  tamaño elegido y se oculta si los subtítulos están apagados.

## 8. v1.4 · Calidad al máximo y voz del copiloto (26 nov 2026)

**Voces nuevas: ninguna.** Se revisó el catálogo de piper-voices (`tools/piper/voices.json`): en español siguen siendo las
nueve de la tabla del §3 (cinco usadas, cuatro descartadas por licencia o por medidas rotas). No se descargó nada.

**Qué cambió en el proceso** (`"version_proceso": 3`; todo en `tools/voces/voces.json` y `generar_voces.py`):
- **Una síntesis por frase.** Piper devuelve un trozo por frase, cada uno normalizado por su cuenta y pegado al siguiente
  con la pausa que le salga a esa voz: medido en la v1.3, de 0,06 s (sharvard: las frases de Méndez salían pegadas) a
  0,64 s (ald y davefx). Ahora cada frase se sintetiza aparte, se nivelan entre sí (± 3 dB como mucho) y se unen con una
  pausa medida: `"pausas"` = 0,30 s tras punto, 0,26 s tras exclamación o pregunta, 0,46 s tras puntos suspensivos; los
  silencios dentro de una frase se topan en 0,34 s. Cada personaje la escala con `pausa_factor` (ÁBACO 1,3; VESPER y el
  narrador 1,2; copiloto 0,6) y en la radio de combate todo va a 0,8 (`factor_radio`) para no alargar las líneas.
- **Radio menos agresiva.** Más banda (300–4 600 Hz en vez de 320–3 600; mando 240–5 200), menos saturación (1,35 en vez
  de 1,6) y menos estática (−46 dB en vez de −40). La radio sucia de Krane y el canal de auxilio siguen sucios, un punto
  menos. El filtro sintético de ÁBACO pierde algo de anillo, peine y bits (era el menos inteligible).
- **Realce de presencia** (`presencia_db`, campana en 3 kHz): +2 a +4,5 dB según el filtro, +2 más para Mateo (voz grave
  que la radio dejaba apagada).
- **Nivel por sonoridad.** La normalización mide la parte hablada con una ponderación tipo K (sin graves por debajo de
  100 Hz, +4 dB por encima de 2 kHz), así una voz de radio estrecha y una de cine ancha suenan igual de fuertes
  (objetivo −18 dB ponderado; antes −19 dB sin ponderar).
- **Entonación.** `noise_scale` / `noise_w` suben hacia los valores con los que se entrenaron los modelos en Mateo
  (0,667 / 0,6), Clara (0,667 / 0,7), Krane (0,6 / 0,5) y Méndez (0,5 / 0,4); las máquinas siguen planas a propósito.
- Herramienta: `--muestras=DIR` genera lo elegido en otra carpeta sin tocar `assets/` ni el índice; `VZ_PIPER` apunta a
  un Piper instalado en otra copia del repo (git worktree); `"textos_voz"` fija lo que se DICE cuando no conviene leer el
  texto de pantalla ("Misil a 300 m." → "Trescientos."). `medir.py` mide además dispersión de tono, ancho de banda,
  pausa más larga y factor de cresta; el índice guarda esas medidas por línea.

**Medidas antes → después** (las 386 líneas que ya existían; `medir.py`):
| | v1.3 | v1.4 |
|---|---|---|
| Pausa más larga dentro de una línea (media / p95 / máx.) | 0,18 / 0,48 / 0,64 s | 0,26 / 0,40 / 0,48 s |
| Pausa entre frases de Méndez (media, cine) | 0,09 s | 0,30 s |
| Pausa entre frases de Krane (media, cine) | 0,46 s | 0,28 s |
| Banda con el 95 % de la energía, radio: Clara / Mateo / Méndez / ÁBACO | 1 814 / 1 484 / 1 477 / 1 182 Hz | 2 791 / 2 023 / 3 118 / 2 925 Hz |
| Pico máximo · muestras recortadas | −3,2 dB · 0 | −1,6 dB · 0 |
| Líneas cuya duración cambió más de un 25 % | — | 0 |
| Dispersión de tono (semitonos; Mateo cine / radio) | 1,79 / 2,30 | 1,82 / 2,30 |
| Total | 386 archivos, 7,70 MB, 1 407 s | 439 archivos, 8,30 MB |

Lo honesto: la entonación **no** cambió de forma medible (la dispersión de tono queda igual dentro del ruido de la
medida); lo que sí se mide es el ritmo de las pausas, la banda y el nivel. **Nadie las ha oído**: Juan decide con las
parejas antes/después de `logs/voces_muestras/` (`LISTA.txt`). Para volver a las de la v1.3:
`git checkout <commit v1.3> -- assets/voces tools/voces/indice_voces.json` (y no regenerar).

**Copiloto** (personaje `copiloto`, 45 líneas `COP_V_*`, 0,4–1,6 s cada una, 0,94 s de media): la voz femenina de
sharvard (la de Méndez) llevada a otro registro para que no se confunda con ella: +3 semitonos (tono medio medido 244 Hz
frente a los 196 Hz de Méndez en radio), 14 % más rápida (0,86), prosodia plana (0,35 / 0,2) y filtro `cabina`: limpio,
sin estática ni chasquido de canal (no viene por radio: está en la cabina), banda 220–6 500 Hz, un peine corto de 1,6 ms
que le da color de sintetizador y +3 dB de presencia. Arranca en 10 ms (un aviso no puede esperar al chasquido).
Las distancias del misil son clips sueltos ("Trescientos.", "Ciento cincuenta.") que se encadenan tras "Misil por la
izquierda." y antes de "¡Rompe ya!"; el resto son frases enteras (suenan mejor que pegar palabras).

## 9. v1.5 · Muestra con Kokoro (30 nov 2026)
Juan dijo que las cinemáticas y las voces seguían "muy crudas". Para decidir con el oído y no con medidas, se hizo una
**muestra de 10 líneas de Clara y Mateo** de la Misión 1 (4 de la escena del hangar, 3 del cierre y 3 de radio) con otro
motor, mejor dirigidas, y se dejó al lado de la versión actual. **El catálogo no se tocó.**

- **Motor:** Kokoro-82M (hexgrad) en ONNX (`kokoro-onnx`), local, sin internet al generar. Se instala fuera de git en
  `tools/kokoro/` con `bash tools/voces/instalar_kokoro.sh`. Voces: Clara = `ef_dora`, Mateo = `em_alex`.
- **Licencia (verificada en la fuente oficial, huggingface.co/hexgrad/Kokoro-82M, 29 nov 2026):** pesos y código
  Apache-2.0 ("Kokoro can be deployed anywhere from production environments to personal projects"); `kokoro-onnx` es MIT.
  Apache-2.0 permite el uso comercial; no exige texto de atribución, pero lo damos en CREDITS.md por prudencia, con las dos
  fuentes CC BY que la ficha nombra en su entrenamiento (Koniwa tnc, CC BY 3.0; SIWIS, CC BY 4.0). El fonemizador de
  respaldo (espeak-ng) es GPL-3.0, pero el audio que produce no queda bajo GPL (GPL FAQ, "WhatCaseIsOutputGPL") y el
  juego no lo distribuye. Límite conocido: la ficha avisa de que los idiomas distintos del inglés pueden sonar más flojos.
- **Dirección:** `tools/voces/muestra_kokoro.py` fija por línea lo que se DICE (comas y puntos suspensivos donde debe
  caer la entonación, "Taladro ka siete" en vez de leer "K7"), la velocidad (0,93–1,1) y las pausas entre frases. El
  subtítulo no cambia. Tabla completa en `docs/muestra-voces/MEDIDAS.md`.
- **Mezcla:** el mismo nivel hablado que el catálogo (−18 dB ponderado; medido −18,4 a −19,0 dB), cadena más limpia
  (cine: 70 Hz–11 kHz sin estática; radio: 260 Hz–5,2 kHz con estática a −50 dB) y Ogg a 24 kHz calidad 5 (el catálogo va a
  22 kHz calidad 2). Ningún recorte. La variación de tono sube en 8 de las 10 líneas (p. ej. Mateo cine 1,32 → 3,47
  semitonos): suena menos plano; si mejor o peor, lo decide Juan.
- **Ducking y sincronía:** sin cambios de código: con voz, la música baja 9 dB y los efectos 5 dB (rampa 0,2 s / 0,7 s,
  `DatosVoces.DUCKING_DB`), y la máquina de escribir del subtítulo y la duración del plano se ajustan a la duración real
  del audio (`DatosVoces.ajustar_planos`), así que las líneas nuevas (hasta +0,8 s) no se cortan. Nivel medio de los videos
  con música y efectos: −23,3 a −23,5 dB en las cuatro versiones (la nueva no queda más alta ni más baja que la actual).
- **En el juego:** con `-- --voces=muestra` las líneas que tienen archivo en `assets/voces/muestra_v15/` suenan con esa
  versión y las demás con el catálogo (`DatosVoces.RUTA_MUESTRA`; prueba `test_voces / test_muestra_v15_solo_con_argumento`).
  Sin el argumento no cambia nada.
- **Para oírla:** videos con audio en `docs/muestra-voces/` (hangar_m1 y cierre_m1, `_actual.mp4` y `_nueva.mp4`, 720p),
  grabados con el Movie Maker de Godot: `bash tools/capturas_intro.sh --cine=hangar_m1 --voces=muestra --video=logs/video/x.avi`.
  Verla en vivo: `bash tools/capturas_intro.sh --ver --cine=hangar_m1 --voces=muestra`. Las 10 parejas sueltas en
  `docs/muestra-voces/NN_<clave>_actual.ogg` y `_nueva.ogg`. Instrucciones de 2 minutos en `docs/PRUEBAS-JUAN.md`.
- **Si Juan la aprueba:** pasar las demás líneas de Clara y Mateo por el mismo script (o ElevenLabs, ver
  `docs/VOCES-ELEVENLABS.md`) y escoger voces Kokoro para los otros personajes. Si no, se borra `assets/voces/muestra_v15/`.
- Arreglo de paso (B-062): con Movie Maker el driver de audio es "Dummy" y el juego se callaba; ahora `OS.has_feature("movie")`
  cuenta como audio activo, así los videos salen con sonido.

## 10. v1.6 · Motor ElevenLabs (1 dic 2026)
Juan contrató ElevenLabs (plan de pago: uso comercial permitido). El generador tiene ahora un segundo motor; Piper sigue
igual y es el respaldo de cualquier personaje que no gane con ElevenLabs.

- **Clave:** la crea y la guarda solo Juan (`setx ELEVENLABS_API_KEY "..."`). El código la lee en cada ejecución del
  entorno de usuario de Windows (registro) y **no la escribe, no la imprime y no la guarda** en ningún archivo (lo
  comprueba `prueba_elevenlabs.py`). Permisos que necesita: texto a voz, voces (leer y crear) y leer la suscripción.
- **Licencia:** solo voces **diseñadas para el juego** (Voice Design) o predeterminadas de ElevenLabs. Una voz
  `generated` debe figurar en `casting.json` o en el registro `voces_creadas` de `elevenlabs_voces.json`.
  Nada clonado, nada de la Voice Library, ninguna grabación subida. Atribución en CREDITS.md.
- **Archivos** (`tools/voces/`): `elevenlabs.py` (cliente con urllib: caché, reintentos, presupuesto, registro),
  `motor_elevenlabs.py` (tomas, elección, mezcla), `casting_elevenlabs.py` (candidatas por personaje),
  `elevenlabs_voces.json` (voz, modelo, ajustes, tomas y dirección por línea; sin secretos), `elevenlabs_tomas.json`
  (toma elegida a mano), `elevenlabs_creditos.jsonl` (créditos por lote) y `cache_elevenlabs/` (audio ya pagado, fuera de git).
- **Modelo:** `eleven_v3` (actuación; 1 crédito por carácter). Respaldo automático: `eleven_multilingual_v2` (si `eleven_v3`
  devuelve 400/422, reintenta quitando etiquetas `[...]`; también seleccionable con `--modelo=ID`). Una petición por
  línea entera (la entonación cruza las frases), con semilla fija por línea y toma.
- **Muestra previa al lote:** `muestra_elevenlabs.py` genera las 10 líneas de `docs/muestra-voces/` (Piper vs Kokoro vs
  ElevenLabs) y escribe `MEDIDAS_COMPARATIVA.md`. `generar_voces.py --motor=elevenlabs --presupuesto` estima líneas y casting
  aun antes de tener `voice_id`.
- **Caché por hash** (texto, voz, modelo, ajustes, formato, semilla): repetir un lote no paga nada. `--sin-red`
  regenera solo desde la caché (por ejemplo, al cambiar un filtro). Si FFmpeg identifica audio corrupto, el original
  queda en `cache_elevenlabs/cuarentena/` y el marcador del hash bloquea otra petición. Un fallo local de FFmpeg
  conserva la caché en su sitio.
- **Cerrojo:** el casting y la generación con ElevenLabs o Piper, incluso con `--sin-red`, comparten un cerrojo
  que cubre la lectura y el guardado del índice. Es uno por PC y por cuenta (`%LOCALAPPDATA%\elevenlabs-voces\lote.lock`),
  el mismo que usa NULL//RUNNER: dos lotes de los dos juegos no pueden aprobar el mismo saldo y comerse la reserva.
- **Registro:** en `elevenlabs_creditos.jsonl`, `creditos_reales` es lo que el servidor cobró por las peticiones del
  lote (cabecera `character-cost`); `movimiento_saldo_cuenta` es cuánto bajó el saldo de la cuenta en ese intervalo
  (incluye cualquier otro uso simultáneo de la cuenta). Si alguna petición no trajo esa cabecera o un POST falló con 5xx
  (cobro incierto), `creditos_reales` queda `null` (desconocido): nunca toma el movimiento de la cuenta ni una suma parcial.
  Las filas del 1 dic se corrigieron el 2 dic con ese criterio: su importe pasó a `movimiento_saldo_cuenta` y
  `creditos_reales` quedó `null` (`catalogo_v16` movió 27.162 porque corrió a la vez que el lote de NULL//RUNNER; la
  cabecera de sus peticiones sumó 18.109).
- **Procedencia de las voces:** `voces_creadas` en `elevenlabs_voces.json` guarda las voces diseñadas para el juego,
  así un checkout limpio (sin `logs/voces_casting/`, que no va a git) puede regenerar sin pedir el casting otra vez.
- **Presupuesto:** antes de cada lote se lee `GET /v1/user/subscription`; si el lote dejara menos del **10 % de la cuota**
  no se pide ni una línea. `--tope=N` limita un lote. No existe código que compre créditos o cambie el plan. Con el plan
  gratis no genera (sin uso comercial).
- **Reintentos:** los GET se reintentan ante 429, 5xx o cortes. Los POST solo se reintentan ante 429. Si se
  interrumpe un POST de síntesis o casting antes de guardar su resultado, el marcador `.incierto` bloquea el
  reenvío hasta reconciliarlo con ElevenLabs.
- **Casting:** cada petición de diseño se presupuesta con tres candidatas. `--rehacer` conserva los audios
  anteriores y publica `casting.json` cuando los nuevos están guardados. `crear` reutiliza el ID de una
  candidata ya guardada.
- **Tomas:** reglas en `"tomas"` (3 en cine de Clara y Mateo; 2 en cine de los demás y en radio de Clara, Mateo, Krane,
  ÁBACO y VESPER; 1 en el resto y en el copiloto). Todas las candidatas quedan en `logs/voces_tomas/`. Si no hay una
  elegida a mano en `elevenlabs_tomas.json`, se elige por medidas (descarta recortes, ritmo raro o silencios largos y
  prefiere la entonación más viva) y el índice lo marca (`toma_a_mano: false`).
- **Mezcla:** la misma cadena y el mismo nivel hablado del catálogo (−18 dB ponderado, pico −1,5 dB), los mismos filtros
  de radio por personaje, cine casi sin tocar (60 Hz–14 kHz) y Ogg Vorbis mono a 32 kHz calidad 5.
- **El juego no cambia:** mismas rutas (`assets/voces/es/<clave>.ogg`), mismo ducking y la misma sincronía de subtítulos
  y planos con la duración real del audio (§7).

```
py -3.13 -X utf8 tools/voces/generar_voces.py --suscripcion                 # plan, créditos libres, reserva, renovación
py -3.13 -X utf8 tools/voces/casting_elevenlabs.py disenar                   # candidatas de cada personaje (cobra)
py -3.13 -X utf8 tools/voces/casting_elevenlabs.py crear clara 2             # se queda con la candidata 2
py -3.13 -X utf8 tools/voces/generar_voces.py --motor=elevenlabs --presupuesto   # cuánto costaría, sin gastar
py -3.13 -X utf8 tools/voces/muestra_elevenlabs.py --instalar-muestra         # prueba de 10 líneas (Piper/Kokoro/EL)
py -3.13 -X utf8 tools/voces/generar_voces.py --motor=elevenlabs --solo=hangar_m1 --muestras=logs/voces_muestras_el
py -3.13 -X utf8 tools/voces/generar_voces.py --motor=elevenlabs --lote=catalogo # el lote (incremental)
py -3.13 -X utf8 tools/voces/prueba_elevenlabs.py                            # pruebas con API simulada, sin gastar
```
Con `"activo": true` en `elevenlabs_voces.json` el motor por defecto pasa a ser ElevenLabs, y una línea ya generada con
ElevenLabs no se pisa con Piper salvo `--forzar`.

### Cómo regenerar las voces

Ejecuta los comandos desde la raíz con un Python que tenga NumPy y con `ffmpeg` y `ffprobe` en el PATH.

1. Simula el proceso completo con una API falsa. Para probar una línea real con la caché existente, usa el segundo
   comando. Escribe el resultado en `logs/`. Si falta una toma, la CLI avisa y se detiene.

   ```powershell
   python -X utf8 tools/voces/prueba_elevenlabs.py
   python -X utf8 tools/voces/generar_voces.py --motor=elevenlabs --sin-red --tope=0 --solo=HANGAR_M1_01 --muestras=logs/prueba-voz
   ```

2. Estima los créditos pendientes del catálogo o de un nuevo casting. Ambas estimaciones funcionan sin red.

   ```powershell
   python -X utf8 tools/voces/generar_voces.py --motor=elevenlabs --presupuesto
   python -X utf8 tools/voces/generar_voces.py --motor=elevenlabs --solo=HANGAR_M1_01 --rehacer --presupuesto
   python -X utf8 tools/voces/casting_elevenlabs.py disenar clara --rehacer --presupuesto
   ```

3. Genera una línea o el catálogo completo, respectivamente. Ajusta los topes de ejemplo al coste estimado. El
   catálogo es incremental. `--rehacer` (también `--forzar`) vuelve a mezclar las líneas elegidas y reutiliza las
   tomas en caché. Para un casting nuevo de Clara, el tercer comando vuelve a pedir candidatas y aplica su propio tope.

   ```powershell
   python -X utf8 tools/voces/generar_voces.py --motor=elevenlabs --solo=HANGAR_M1_01 --rehacer --tope=500
   python -X utf8 tools/voces/generar_voces.py --motor=elevenlabs --lote=catalogo --tope=50000
   python -X utf8 tools/voces/casting_elevenlabs.py disenar clara --rehacer --tope=1500
   ```

4. Tras un corte, conserva el índice y la caché y repite el mismo comando del lote. Si aparece una marca
   `.incierto`, revisa el historial de uso o de voces en el panel de ElevenLabs. Si confirmas que no se cobró ni se creó una
   voz, retira solo la marca que indica el mensaje y vuelve a ejecutar el comando. Si se cobró o se creó una voz,
   reconcilia ese resultado antes de volver a pedirlo. Un rediseño de varios personajes se reanuda repitiendo la
   misma lista con `--rehacer`.

   ```powershell
   python -X utf8 tools/voces/generar_voces.py --motor=elevenlabs --lote=catalogo --tope=50000
   ```

### Resultado del lote v1.6 (1 dic 2026)
- Casting: 10 personajes, 3 candidatas de Voice Design por personaje (frase igual para comparar), elegida por medidas
  (tono acorde con la edad y el sexo descritos, variación de entonación, claridad) porque nadie las pudo oír: **Juan decide
  por oído** (docs/PRUEBAS-JUAN.md §2). Si una no convence: `casting_elevenlabs.py disenar <personaje> --rehacer`, `crear`, y
  `generar_voces.py --motor=elevenlabs --solo=<prefijo>`.
- Lote `catalogo_v16`: 457 líneas, 824 peticiones; el modelo v3 cobra menos que 1 crédito por carácter. Ver
  `tools/voces/elevenlabs_creditos.jsonl`. Todas las líneas salen de ElevenLabs (`"activo": true`).
- Los subtítulos de la intro (PROL_01/03/05/07, CINE_INTRO_04/05/06) se reajustaron a la duración de la voz nueva.
- Con las dos cuentas en paralelo el saldo del registro de cada lote mezcla ambos juegos; el saldo real al cierre
  (GET /v1/user/subscription): usados 30.837 de 131.000; libres 100.163 (gastables 87.063 con la reserva del 10 %); renueva 2027-01-01.
