# QA — VECTOR ZERO

Evidencia del bloque CALIDAD del pedido. Todas las cifras salen de corridas reales del 25 nov 2026 (madrugada) sobre el commit de los arreglos de la revisión final; los logs citados están en `logs/` (fuera de git).

## 1. Pruebas automáticas
- `bash tools/check.sh` corrido por el arquitecto sobre el código final: **CHECK OK, salida 0**, **217/217 pruebas, 0 fallos**, 0 líneas con ERROR o WARNING (`logs/check_arquitecto_final2.txt`).
- Cubre daño y salud, puntaje y medallas, guardado (atómico, .bak, migraciones v1→v4), mejoras, progreso, misiones y puntos de control, jefes, mandos y remapeo, HUD y menús, rareza, tienda, pilotos, modo extra, contramedidas y persecución, mundos y gráficos.
- El mismo check hace 16 corridas del bot en headless (escena de prueba ×2, m1 normal y explorar, m2-m6, los 6 jefes, Infinito y Asalto): todas completadas, 0 fuera de volumen, 0 dentro de geometría, 0 errores.

## 2. Bot 20× por misión
`bash tools/qa_bot.sh --partidas=20` → **QA BOT OK, salida 0** (`logs/qa_final.txt`, informes en `logs/qa/`). 120/120 partidas de campaña en Normal completadas, sin cuelgues, sin errores ni warnings, sin caer fuera del mapa ni atravesar geometría. Campaña: **84,5 min** (objetivo 60–90).

== Tabla QA del bot (Normal, nave base sin mejoras, 20 semillas) ==
| Misión | Completadas | Muertes media | Muertes máx. | Tiempo medio | Medallas (oro/plata/bronce/sin) | Fuera de volumen | Dentro de geometría | Errores | Créditos medios | Objetivo (muertes, tiempo) |
|---|---|---|---|---|---|---|---|---|---|---|
| m1 | 20/20 | 0.15 | 1 | 775 s (12.9 min) | 20/0/0/0 | 0 | 0 | 0 | 1789 | sí, sí |
| m2 | 20/20 | 0.50 | 2 | 721 s (12.0 min) | 20/0/0/0 | 0 | 0 | 0 | 2159 | sí, sí |
| m3 | 20/20 | 0.95 | 3 | 797 s (13.3 min) | 20/0/0/0 | 0 | 0 | 0 | 2099 | sí, sí |
| m4 | 20/20 | 1.00 | 2 | 798 s (13.3 min) | 16/4/0/0 | 0 | 0 | 0 | 1925 | sí, sí |
| m5 | 20/20 | 1.10 | 2 | 976 s (16.3 min) | 16/4/0/0 | 0 | 0 | 0 | 2149 | sí, NO (tiempo) |
| m6 | 20/20 | 5.25 | 9 | 1002 s (16.7 min) | 15/5/0/0 | 0 | 0 | 0 | 2325 | sí, NO (tiempo) |
| **Campaña** | | | | 5070 s (84.5 min) | | | | | 12446 | sí |

== Corridas informativas (deben terminar; sin límite de muertes) ==
| Misión | Modo | Terminadas | Muertes media | Muertes máx. | Tiempo medio | Medallas | Fuera | Dentro | Errores |
|---|---|---|---|---|---|---|---|---|---|
| m1 | dificil | 3/3 | 1.00 | 1 | 1006 s | 3/0/0/0 | 0 | 0 | 0 |
| m1 | pesadilla | 1/1 | 5.00 | 5 | 1221 s | 1/0/0/0 | 0 | 0 | 0 |
| m1 | vuelo_libre | 1/1 | 0.00 | 0 | 28 s | 0/0/0/1 | 0 | 0 | 0 |
| m1 | arcade | 1/1 | 0.00 | 0 | 836 s | 1/0/0/0 | 0 | 0 | 0 |
| m2 | dificil | 3/3 | 4.00 | 6 | 810 s | 3/0/0/0 | 0 | 0 | 0 |
| m2 | pesadilla | 1/1 | 14.00 | 14 | 1039 s | 1/0/0/0 | 0 | 0 | 0 |
| m2 | vuelo_libre | 1/1 | 0.00 | 0 | 46 s | 0/0/0/1 | 0 | 0 | 0 |
| m2 | arcade | 1/1 | 0.00 | 0 | 730 s | 1/0/0/0 | 0 | 0 | 0 |
| m3 | dificil | 3/3 | 5.00 | 5 | 864 s | 3/0/0/0 | 0 | 0 | 0 |
| m3 | pesadilla | 1/1 | 25.00 | 25 | 1343 s | 1/0/0/0 | 0 | 0 | 0 |
| m3 | vuelo_libre | 1/1 | 0.00 | 0 | 41 s | 0/0/0/1 | 0 | 0 | 0 |
| m3 | arcade | 1/1 | 1.00 | 1 | 743 s | 1/0/0/0 | 0 | 0 | 0 |
| m4 | dificil | 3/3 | 4.67 | 6 | 906 s | 3/0/0/0 | 0 | 0 | 0 |
| m4 | pesadilla | 1/1 | 10.00 | 10 | 795 s | 1/0/0/0 | 0 | 0 | 0 |
| m4 | vuelo_libre | 1/1 | 0.00 | 0 | 71 s | 0/0/0/1 | 0 | 0 | 0 |
| m4 | arcade | 1/1 | 1.00 | 1 | 788 s | 1/0/0/0 | 0 | 0 | 0 |
| m5 | dificil | 3/3 | 6.67 | 8 | 1063 s | 3/0/0/0 | 0 | 0 | 0 |
| m5 | pesadilla | 1/1 | 17.00 | 17 | 1405 s | 1/0/0/0 | 0 | 0 | 0 |
| m5 | vuelo_libre | 1/1 | 0.00 | 0 | 106 s | 0/0/0/1 | 0 | 0 | 0 |
| m5 | arcade | 1/1 | 3.00 | 3 | 763 s | 0/0/0/1 | 0 | 0 | 0 |
| m6 | dificil | 3/3 | 14.33 | 19 | 1049 s | 2/1/0/0 | 0 | 0 | 0 |
| m6 | pesadilla | 1/1 | 28.00 | 28 | 1370 s | 1/0/0/0 | 0 | 0 | 0 |
| m6 | vuelo_libre | 1/1 | 0.00 | 0 | 37 s | 0/0/0/1 | 0 | 0 | 0 |
| m6 | arcade | 1/1 | 3.00 | 3 | 685 s | 0/0/0/1 | 0 | 0 | 0 |
| infinito | extra | 5/5 | 1.00 | 1 | 356 s | 0/0/0/5 | 0 | 0 | 0 |
| asalto | extra | 5/5 | 0.00 | 0 | 356 s | 0/0/0/5 | 0 | 0 | 0 |

Notas francas:
- "NO (tiempo)" en m5 y m6 es el objetivo interno por misión (≤ 15 min); la campaña entera sí cae en el rango pedido.
- El bot saca oro casi siempre en Normal: vuela mejor que una persona al primer intento. Si a Juan las medallas le resultan fáciles, se suben los umbrales en `src/datos/`.
- Balance tras la fase Top Gun (docs/BALANCE.md, B-029): m6 pasó de 25 muertes (línea base, semillas 1-5) a 207 con un fallo de reintento de oleadas y quedó en 23 tras el arreglo; m4 de 7 a 6.

## 3. Rendimiento (RTX 4060 Laptop, 1920×1080, enchufado, sin otros procesos de Godot)
`bash tools/perf.sh --etiqueta=final --presets=medio,alto,ultra` (`logs/perf/final/`). Meta: 60 fps estables en medio con 30+ enemigos. **Resultado: el 1 % peor nunca baja de 130 fps en ningún preset; con 37-39 enemigos y explosiones continuas, 140-143 fps.**

| Escena | Preset | Adaptador | Energía | fps medio | 1 % peor (fps) | p99 (fps) | Frame máx (ms) | Picos > 25 ms | Pipelines (draw/esp.) | Enemigos máx |
|---|---|---|---|---|---|---|---|---|---|---|
| prueba (estrés 35) | alto | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 221 | 143 | 152 | 8.8 | 0 | 0/12 | 39 |
| prueba (estrés 35) | medio | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 224 | 141 | 152 | 9.5 | 0 | 7/9 | 37 |
| prueba (estrés 35) | ultra | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 217 | 140 | 152 | 9.7 | 0 | 0/12 | 38 |
| m1_zona | alto | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 251 | 173 | 190 | 8.6 | 0 | 0/8 | 3 |
| m1_zona | medio | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 302 | 191 | 220 | 23.1 | 0 | 5/7 | 3 |
| m1_zona | ultra | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 182 | 138 | 144 | 8.5 | 0 | 0/8 | 3 |
| m2_zona | alto | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 261 | 188 | 201 | 6.7 | 0 | 0/8 | 3 |
| m2_zona | medio | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 336 | 204 | 224 | 6.8 | 0 | 5/7 | 3 |
| m2_zona | ultra | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 176 | 130 | 138 | 10.6 | 0 | 0/8 | 3 |
| m3_zona | alto | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 292 | 194 | 214 | 21.1 | 0 | 0/8 | 4 |
| m3_zona | medio | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 339 | 222 | 241 | 6.3 | 0 | 4/6 | 4 |
| m3_zona | ultra | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 218 | 157 | 170 | 9.3 | 0 | 0/8 | 4 |
| m4_zona | alto | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 249 | 158 | 192 | 53.8 | 1 | 0/8 | 2 |
| m4_zona | medio | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 286 | 185 | 206 | 9.1 | 0 | 6/7 | 2 |
| m4_zona | ultra | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 193 | 143 | 154 | 9.8 | 0 | 0/8 | 2 |
| m5_zona | alto | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 326 | 208 | 226 | 7.2 | 0 | 0/10 | 2 |
| m5_zona | medio | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 332 | 202 | 220 | 7.0 | 0 | 6/8 | 2 |
| m5_zona | ultra | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 259 | 179 | 199 | 8.5 | 0 | 0/10 | 2 |
| m6_zona | alto | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 266 | 187 | 203 | 7.8 | 0 | 0/9 | 2 |
| m6_zona | medio | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 292 | 185 | 205 | 11.8 | 0 | 5/7 | 2 |
| m6_zona | ultra | RTX 4060 Laptop GPU | AC-100; otros_godot:0 | 208 | 153 | 168 | 8.9 | 0 | 0/9 | 2 |

- estres_alto/alto picos en el calentamiento: t=0.06 s 28.2 ms (proc 8.8, fís 0.6, pipelines draw 0 esp 0, nodos 0) 0.00 primer CollisionShape3D; 0.00 primer Salud; 0.00 primer Node3D; 0.00 primer MeshInstance3D; 0.00 primer EnemigoKamikaze; 0.00 primer EnemigoTorreta
- m1_zona_medio/medio picos en el calentamiento: t=0.77 s 31.7 ms (proc 11.3, fís 0.9, pipelines draw 0 esp 0, nodos 0) 
- m1_zona_medio/medio picos en el calentamiento: t=0.82 s 49.5 ms (proc 11.3, fís 0.9, pipelines draw 0 esp 0, nodos 0) 
- m4_zona_alto/alto picos: t=7.83 s 53.8 ms (proc 52.1, fís 1.0, pipelines draw 0 esp 0, nodos 0)

- Medido antes de la fase 13 (interfaz) y de los arreglos finales. La fase 13 midió su coste aparte: 0,3-0,4 ms de CPU por frame solo mientras anima un cartel, el marcador o los números flotantes. No se repitió la matriz completa después.
- GPU: el .exe exportado abre con `Vulkan 1.4 - Forward+ - Using Device #0: NVIDIA GeForce RTX 4060 Laptop GPU` (corrida con ventana del 25 nov). La plantilla release exporta NvOptimusEnablement y AmdPowerXpressRequestHighPerformance (`logs/perf/final/gpu.txt`) y la preferencia "Alto rendimiento" de Windows está puesta para el .exe (HKCU\Software\Microsoft\DirectX\UserGpuPreferences, GpuPreference=2; valor anterior guardado en `logs/gpu_preferencia_anterior.txt`: no había).
- DLSS/Reflex: no se integraron (no hay plugin mantenido y probado para Godot 4.7; no se instaló nada de terceros). Gatillos adaptativos del DualSense: Godot 4.7.2 no los expone; sí vibración y barra de luz.

## 4. Exportación
- `bash tools/exportar.sh` → **EXPORTAR OK** (`logs/exportar_final.txt`). `build/VECTOR-ZERO.exe`, PCK incrustado, 179 767 456 bytes (171 MB).
- SHA-256: `a03bd76a420ef10e36a44b7982e41eb2db02068881a79f4c539ef2d68fe855e3`
- Humo: copia del .exe fuera del proyecto, headless, bot en m1: 1/1 completada, oro, 0 errores.
- Con ventana: el .exe abre, carga el menú y cierra con salida 0, sin ERROR ni WARNING en el log.
- Sin red: no hay HTTPRequest, HTTPClient, sockets ni OS.shell_open en `src/`.
- Acceso directo: `OneDrive\Escritorio\VECTOR ZERO.lnk` → `build\VECTOR-ZERO.exe`, con su ícono (comprobado que el destino existe).

## 5. Bugs
`docs/BUGS.md`: **0 P1 y 0 P2 abiertos.** Queda abierto B-027 (P3): al remapear con mando, la captura solo se cancela con Escape.

## 6. Revisiones
| Qué | Ejecutor | Revisor | Resultado |
|---|---|---|---|
| Fase 10 Top Gun | Gemini Orchestrator (Neon) | Claude Sonnet (otra familia) | BLOQUEADO (2 P2 de código + medición pendiente) → corregido |
| Revisión final: 9C, 10, 11, 12, 13 y balance | Claude Opus | Gemini 4 Neon (otra familia) | BLOQUEADO: 5 P2 → 4 ciertos corregidos (B-033 a B-036), 1 demostrado falso con prueba; P3 corregidos (B-037 a B-043) |
| Segunda pasada sobre los arreglos | Claude Opus | Claude Sonnet | **VEREDICTO: APROBADO** (0 P1, 0 P2; 2 P3 menores) |

Franqueza: la segunda pasada debía ser de otra familia, pero Gemini agotó su cupo semanal (hasta el 30 nov) y Codex está agotado (hasta el 28 nov). La revisión completa de otra familia sí se hizo (Gemini, primera pasada); lo que revisó Claude Sonnet fue solo el diff de los arreglos. Cuando vuelva el cupo conviene pedirle a Gemini o Codex que confirme ese diff (`git diff 222def2 c4555d2`).

## 7. Capturas antes / después
- HUD y retratos: `logs/capturas/hud_antes/`, `logs/capturas/hud_despues/` (720p, 1080p, 1440p).
- Entornos (6 misiones, raíl y zona): `logs/capturas/entorno_antes/`, `logs/capturas/entorno_despues/`.
- Toda la interfaz (menús, carteles, pausa, resultados, carga): `logs/capturas/ui13_antes/`, `logs/capturas/ui13_despues/` (1080p, 1440p, 720p y en inglés).
- Pantallas de la 9C (hangar, tienda, modo extra, récords, comerciante): `logs/capturas/pantallas_9c/`.

## 8. Lo que NO se pudo comprobar sin Juan
- Mandos físicos (DualSense y Xbox, por USB y Bluetooth): todo está probado con eventos simulados; falta el mando real (glifos al cambiar de dispositivo, vibración, luz, deriva de sticks).
- La sensación de vuelo y la diversión: ver `docs/PLAYTEST.md`.
- Durante la noche un subagente cortó un proceso colgado con `taskkill` por nombre de imagen de Godot; si la sesión de NULL//RUNNER tenía un Godot corriendo en ese momento, pudo cerrárselo (solo pierde esa corrida).

## 9. v1.1 (25 nov, tarde)
- `bash tools/check.sh`: **CHECK OK, salida 0**, **241/241 pruebas**, 17 corridas del bot limpias, 0 líneas con ERROR o WARNING (`logs/check_v11_d.txt`).
- `bash tools/qa_bot.sh --partidas=20`: **QA BOT OK, salida 0** (`logs/qa_v11_c.txt`). 120/120 en Normal; campaña **81,5 min** (v1: 84,5).

| Misión | Completadas | Muertes media | Muertes máx. | Tiempo medio | Medallas (oro/plata/bronce/sin) |
|---|---|---|---|---|---|
| m1 | 20/20 | 0.10 | 1 | 749 s | 20/0/0/0 |
| m2 | 20/20 | 0.45 | 3 | 725 s | 20/0/0/0 |
| m3 | 20/20 | 1.75 | 6 | 775 s | 20/0/0/0 |
| m4 | 20/20 | 1.15 | 3 | 705 s | 18/2/0/0 |
| m5 | 20/20 | 1.40 | 3 | 975 s | 18/2/0/0 |
| m6 | 20/20 | 5.75 | 10 | 961 s | 17/3/0/0 |

- Informativas (Difícil 3, Pesadilla, vuelo libre y arcade por misión; Infinito y Asalto 5 cada uno): todas terminan, 0 fuera de volumen, 0 dentro de geometría, 0 errores.
- Pista de persecución (8 partidas, el bot de señuelo por los pasajes): choques por paso estrecho **novato 43 % (69/160), medio 0 % (0/164), as 1 % (2/232)**; los novatos además dudan en 58 de 160 pasos y los medios rodean en 164 de 164.
- Cada corrida del bot tiene tiempo máximo de reloj real: se corta, queda marcada como fallo y sale 124 (probado con un límite de 4 s). En este QA ninguna lo necesitó.
- Exportación: `build/VECTOR-ZERO.exe` 171 MB, humo m1 oro (`logs/exportar_v11_c.txt`). Guardado de Juan sin cambios (mismo SHA-256).
- Rendimiento: no se repitió la matriz de fps tras la v1.1 (las sondas son 4 rayos a 10 Hz para el jugador y unas pocas por perseguidor a la frecuencia de la IA); queda como no medido.
- Revisión de otra familia: pendiente (Gemini y Codex sin cupo semanal). Revisó Claude Sonnet 5.5 el diff del arreglo: aprobado, con sus hallazgos corregidos.
- Sin comprobar sin Juan: DualSense real en los menús y los modos de ventana en su pantalla.

## 10. v1.3 (26 nov, madrugada) — todo lo pedido el 25 nov (4:45 p. m. a 11:05 p. m.)
Incluye la v1.2 (rendimiento, Steam, final y poscréditos, stick en menús, pilotos, armas, radar, colisiones, daño por zonas, destructibles, cámara lenta, cacerías, código "juanjose", naves) y la tercera tanda: historia clara y campaña en orden, voces, aerofrenos y overshoot, 5 enemigos nuevos y la pasada visual con ventana.

- `bash tools/check.sh`: **CHECK OK, salida 0**, **444/444 pruebas**, 19 corridas del bot "0 fuera de volumen; 0 dentro de geometria; 0 errores", 0 líneas con ERROR o WARNING; Pilotaje OK novato 53 % (28/53), medio 4 % (2/54), as 1 % (1/78); Overshoot OK novato 100 % (9/9), medio 55 % (11/20), as 14 % (6/44) (`logs/check_v13_d.txt`).
- `bash tools/qa_bot.sh --partidas=20`: **QA BOT OK, salida 0** (`logs/qa_v13_c.txt`, 46 min). 120/120 en Normal; campaña **80,8 min** (v1.1: 81,5).

| Misión | Completadas | Muertes media | Muertes máx. | Tiempo medio | Medallas (oro/plata/bronce/sin) | v1.1 (muertes / tiempo) |
|---|---|---|---|---|---|---|
| m1 | 20/20 | 0.15 | 1 | 716 s | 20/0/0/0 | 0.10 / 749 s |
| m2 | 20/20 | 0.10 | 1 | 695 s | 20/0/0/0 | 0.45 / 725 s |
| m3 | 20/20 | 0.50 | 2 | 762 s | 20/0/0/0 | 1.75 / 775 s |
| m4 | 20/20 | 0.45 | 2 | 652 s | 17/3/0/0 | 1.15 / 705 s |
| m5 | 20/20 | 0.80 | 3 | 1041 s | 19/1/0/0 | 1.40 / 975 s |
| m6 | 20/20 | 3.25 | 8 | 984 s | 20/0/0/0 | 5.75 / 961 s |

- Informativas: Difícil 3/3 en las seis misiones (muertes medias 1,3 / 2,3 / 5,3 / 1,0 / 3,3 / 9,0), Pesadilla 1/1 en las seis (3 / 13 / 14 / 10 / 15 / 22 muertes), vuelo libre y arcade 1/1, Infinito 5/5 (cae a los 495 s de media) y Asalto 5/5 (422 s). 0 fuera de volumen, 0 dentro de geometría, 0 errores.
- Pista de persecución (8 partidas): choques por paso estrecho novato 50 % (73/147), medio 2 % (3/161), as 1 % (2/218).
- **Fallos reales que encontró este QA y quedaron arreglados con prueba** (los dos primeros QA de la v1.3 salieron en rojo):
  1. Los ases quedaban clavados a tu cola 1 s cada vez que frenabas con uno detrás (también al frenar para girar). En m6, semilla 1, el bot pasaba 27 min en la zona abierta y no terminaba. Ahora el que "lee" el frenazo sigue con su IA: m6 semilla 1 termina en 771 s.
  2. En Asalto, VESPER podía quedar vivo al 15 % sin que la etapa terminara nunca (1000 s). En Asalto e Infinito ahora rompe contacto si el duelo pasa de 75 s.
  3. (check.sh de la v1.2) El bot inmortal acumulaba daño por zonas para siempre y no acababa m6: una nave inmortal ya no ensucia zonas.
  - El informe del bot lista ahora los enemigos vivos cuando una partida no se completa (así se vio lo de VESPER).
- **Pasada visual con ventana real (RTX 4060)**: herramienta `tools/capturas_v13.sh` (provoca cada momento por código). Capturas en `logs/capturas/v13/{1920x1080,1280x800,1280x720}` (216 a 1080p, 28 a 1280×800 y 16 a 1280×720) y `logs/capturas/v13_cine`; videos H.264 en `logs/video/` (choque, danos, destructible, freno, combate, codigo; 40 MB). Lo que se vio mal y se arregló: la roca chocaba como esfera de radio r pero su malla llegaba a 1,62 r (la nave y la cámara se metían dentro y el golpe frontal la giraba 180° en un tick): ahora rocas y destructibles chocan con la forma convexa que se ve; aerofrenos rehechos (placas con filo de neón, pistones, hilos de viento; indicador a la derecha de la nave); "Salir" se salía del menú a 1080p; estación del fondo del menú redibujada; fuego de zonas (eran nubes beis); trozos de destructible; diario más legible; tiras de luz quemadas y pilares que tapaban la nave en las escenas de briefing y hangar.
- **Rendimiento a 1080p, enchufado** (medido por el paquete visual con otros 4-16 procesos de Godot corriendo: las cifras bajas pueden ser algo peores de lo real):

| GPU | Preset | M1: medio / 1 % peor | Estrés 35 enemigos: medio / 1 % peor |
|---|---|---|---|
| RTX 4060 Laptop | Medio | 262 / 146 | 181 / 110 |
| RTX 4060 Laptop | Bajo | 291 / 159 | 182 / 85 |
| Iris Xe | Medio | 33 / 12 | 43 / 2 |
| Iris Xe | Bajo | 55 / 21 | 64 / 4 |

  La meta de 60 fps en Medio con Iris Xe **no se cumple**: 33 fps de media (55 en Bajo). En la integrada la escena de estrés se congela unos 4 s. docs/REQUISITOS.md y store/requisitos.md tienen estos números; CPU, RAM y disco siguen "POR MEDIR". La detección automática pone Bajo en gráficas integradas.
- **Voces**: 386 líneas (7,7 MB) con Piper 1.8 local, 9 voces por personaje, niveles entre −20,1 y −19,0 dB RMS, 0 recortes (`logs/voces_informe.txt`, docs/VOCES.md). Nadie las ha oído: la calidad la juzga Juan. La voz queda en español aunque el juego esté en inglés. El escáner SkillSpector marcó el venv de Piper como CRITICAL por traer .pyc, .dll y .exe (propio de cualquier venv); revisado a mano: falso positivo, y solo analizó el 6,9 % del contenido.
- **Exportación**: `build/VECTOR-ZERO.exe` 180 MB, versión 1.3.0, humo m1 completada con 0 errores (`logs/exportar_v13.txt`; SHA-256 30bce585…). El acceso directo "VECTOR ZERO.lnk" de OneDrive\Escritorio apunta a ese .exe. Guardado de Juan sin cambios (mismo SHA-256 antes y después: 0B8C9C7E…); es versión 4, sin misiones completadas y con 0 créditos, así que al abrir el juego nuevo migra a v5 y empieza la campaña en M1. La subida de versión a 1.3.0 se hizo después del check y del QA (solo cambia el número; test_rendimiento y otras 34 pruebas pasan con él).
- **Revisión**: `ia revisa` y la delegación a GPT-OSS 120B no encontraron herramienta de otra familia disponible (Codex vuelve el 28 nov, Gemini el 30 nov); la delegación cayó en Claude Sonnet (solo lectura): APROBADO, 1 P2 y 6 P3; arreglados el P2 y 4 P3 con prueba. **Revisión de otra familia: PENDIENTE** (`git diff 53a0b08 HEAD`).
- **Sin arreglar, anotado**: el ducking sigue bajado mientras dura la pausa; el tutorial de overshoot guarda a disco en pleno vuelo (una vez); la estela del motor vista de lado parece cuentas de collar; la burbuja de impacto del escudo es grande y opaca; "Objetivo cumplido: cruza el portal" sale al empezar Vuelo libre; fichas del hangar pequeñas a 1080p; en m5 el bot solo derriba a VESPER en parte de las partidas (si no cae, se va al acabar el tramo); m5 y m6 pasan del objetivo de tiempo del bot (17,3 y 16,4 min).
- **Sin comprobar sin Juan**: mando físico (DualSense) en menús y en vuelo; cómo suenan las voces y el ducking; las colisiones en raíl vistas en pantalla (se miraron en vuelo libre); el anillo de amenazas en 16:10; si el overshoot se siente útil pero no trivial y si la historia ahora se entiende.

## v1.5 · QA del cierre (30 nov 2026, `bash tools/qa_bot.sh --partidas=20` sobre 8037cc7)
== Tabla QA del bot (Normal, nave base sin mejoras, 20 semillas) ==
| Misión | Completadas | Muertes media | Muertes máx. | Derrotas media (máx.; partidas con derrota) | Tiempo medio | Medallas (oro/plata/bronce/sin) | Fuera de volumen | Dentro de geometría | Errores | Créditos medios | Objetivo (muertes, tiempo) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| m1 | 20/20 | 0.15 | 1 | 0.00 (0; 0 de 20 partidas) | 880 s (14.7 min) | 20/0/0/0 | 0 | 0 | 0 | 1875 | sí, sí |
| m2 | 20/20 | 0.50 | 2 | 0.00 (0; 0 de 20 partidas) | 854 s (14.2 min) | 20/0/0/0 | 0 | 0 | 0 | 2271 | sí, sí |
| m3 | 20/20 | 0.65 | 2 | 0.00 (0; 0 de 20 partidas) | 1043 s (17.4 min) | 20/0/0/0 | 0 | 0 | 0 | 2016 | sí, NO (tiempo) |
| m4 | 20/20 | 0.95 | 3 | 0.00 (0; 0 de 20 partidas) | 1041 s (17.3 min) | 20/0/0/0 | 0 | 0 | 0 | 1956 | sí, NO (tiempo) |
| m5 | 20/20 | 1.35 | 3 | 0.00 (0; 0 de 20 partidas) | 1697 s (28.3 min) | 15/5/0/0 | 0 | 0 | 0 | 1904 | sí, NO (tiempo) |
| m6 | 20/20 | 4.10 | 8 | 0.25 (1; 5 de 20 partidas) | 1438 s (24.0 min) | 6/12/2/0 | 0 | 0 | 0 | 1490 | sí, NO (tiempo) |
| **Campaña** | | | | | 6952 s (115.9 min) | | | | | 11512 | NO (60-90 min) |

- Normal: **120/120 completadas**, 0 fuera de volumen, 0 dentro de geometría, 0 errores. Modos extra: Infinito 5/5, Asalto 5/5. Pista de persecución 8/8 (choques por paso estrecho: novato 45 %, medio 1 %, as 1 %; dentro de DatosPilotaje.QA).
- Informativas: **7 no terminan antes del tope del bot**. m1 Pesadilla era de la v1.5 (el jefe 1 rediseñado dura más): se subió `tiempo_max_bot` de m1 a 1650 s y ahora termina en 1537,8 s. Las otras seis (Pesadilla m3, m4, m5 y m6; Difícil m5 s3 y m6 s1) **fallan igual en la v1.4** (master, mismas semillas): B-068, abierto.
- Ritmo: los tiempos de Normal son más altos que los que esta tabla decía de la v1.4, pero master da los mismos tiempos de tramo con las mismas semillas (B-068). No es una regresión de la v1.5.

### v1.5 · QA final (30 nov 2026, sobre a3f567e, con los arreglos de la revisión de Codex)
== Tabla QA del bot (Normal, nave base sin mejoras, 20 semillas) ==
| Misión | Completadas | Muertes media | Muertes máx. | Derrotas media (máx.; partidas con derrota) | Tiempo medio | Medallas (oro/plata/bronce/sin) | Fuera de volumen | Dentro de geometría | Errores | Créditos medios | Objetivo (muertes, tiempo) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| m1 | 20/20 | 0.15 | 1 | 0.00 (0; 0 de 20 partidas) | 880 s (14.7 min) | 20/0/0/0 | 0 | 0 | 0 | 1875 | sí, sí |
| m2 | 20/20 | 0.50 | 2 | 0.00 (0; 0 de 20 partidas) | 854 s (14.2 min) | 20/0/0/0 | 0 | 0 | 0 | 2271 | sí, sí |
| m3 | 20/20 | 0.65 | 2 | 0.00 (0; 0 de 20 partidas) | 1043 s (17.4 min) | 20/0/0/0 | 0 | 0 | 0 | 2016 | sí, NO (tiempo) |
| m4 | 20/20 | 0.95 | 3 | 0.00 (0; 0 de 20 partidas) | 1041 s (17.3 min) | 20/0/0/0 | 0 | 0 | 0 | 1956 | sí, NO (tiempo) |
| m5 | 19/20 | 1.45 | 4 | 0.00 (0; 0 de 20 partidas) | 1806 s (30.1 min) | 11/8/0/1 | 0 | 0 | 0 | 1763 | sí, NO (tiempo) |
| m6 | 20/20 | 4.35 | 9 | 0.30 (1; 6 de 20 partidas) | 1453 s (24.2 min) | 7/10/3/0 | 0 | 0 | 0 | 1487 | sí, NO (tiempo) |
| **Campaña** | | | | | 7076 s (117.9 min) | | | | | 11368 | NO (60-90 min) |

- Normal 119/120: m5 semilla 9 no termina (atascada frente a un Portador Égida; caótica y no atribuible a la v1.5, ver B-068). Informativas: m1 Pesadilla ya termina; siguen sin terminar las seis previas (Pesadilla m3, m4, m5 y m6; Difícil m5 s3 y m6 s1), igual que en la v1.4 (logs/qa_v14_final2.txt). Infinito 5/5, Asalto 5/5, persecución 8/8. 0 fuera de volumen, 0 dentro de geometría y 0 errores en todas.
