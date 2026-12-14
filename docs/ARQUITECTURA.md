# ARQUITECTURA — VECTOR ZERO (Godot 4.7.2 · GDScript tipado · 3D Forward+)

Escrita por el arquitecto (Claude) el 24 nov 2026. El GDD (docs/GDD.md) dice QUÉ; esto dice CÓMO. Reglas de código: AGENTS.md.

## 1. Carpetas
```
project.godot  export_presets.cfg  AGENTS.md  README.md  CREDITS.md
src/
  main.tscn/.gd          arranque: lee args (--bot, --mision=, --perf...), abre menú o modo bot
  autoload/              Eventos, Juego, Guardado, Ajustes, Sonido, Efectos, Radio
  datos/                 SOLO números y tablas (const Dictionary): naves.gd, armas.gd, mejoras.gd, enemigos.gd,
                         jefes.gd, puntaje.gd, dificultad.gd, misiones/m1.gd..m6.gd, radio_guion.gd
  nave/                  nave.gd (jugador), control_fuente.gd, control_jugador.gd, vuelo.gd (física arcade pura),
                         armas_nave.gd, fijacion.gd (lock-on), camara_persecucion.gd
  combate/               golpe.gd, salud.gd, proyectil.gd, pool_proyectiles.gd, misil.gd, explosion.gd, capas.gd
  enemigos/              enemigo.gd (base), cerebro.gd (estados), tipos/*.gd, jefes/jefe.gd, jefes/parte_jefe.gd, jefes/j1..j6.gd
  mision/                mision.gd (raíz), tramo.gd, tramo_rail.gd, tramo_arena.gd, oleadas.gd, objetivos.gd,
                         marcador.gd (puntaje/combo), medallas.gd, secretos.gd, coleccionable.gd, rescate.gd, limites.gd
  mundo/                 generadores de geometría por misión (asteroides.gd, canon.gd, estacion.gd, tormenta.gd,
                         nodriza.gd, final.gd), cielo.gd, entorno.gd (WorldEnvironment por misión y preset)
  arte/                  mallas.gd (constructores low-poly con SurfaceTool), paleta.gd, materiales.gd, fx/*.gd
  ui/                    hud.gd, retícula, radio_panel.gd, menús, hangar.gd, opciones.gd, pausa.gd, transiciones.gd
  cine/                  cinematica.gd (AnimationPlayer creado por código), guiones de cámara
  bot/                   control_bot.gd, director_bot.gd, informe_bot.gd
tests/ run_tests.gd + test_*.gd      tools/ check.sh, qa.sh, exportar.sh, godot/ (fuera de git)
i18n/textos.csv (clave,es,en)        assets/ (audio, ui, retratos; solo propios/generados/CC0, fuente en CREDITS.md)
```

## 2. Autoloads
- **Eventos**: bus de señales globales (enemigo_destruido(enemigo, por_jugador), jugador_golpeado, combo_cambio, objetivo_cumplido(id),
  secreto_encontrado(id), coleccionable(id), rescate(id), tramo_iniciado(i), jefe_fase(fase), mision_terminada(resultado), radio(linea_id)).
- **Juego**: `rng: RandomNumberGenerator` (semilla fija en bot/pruebas), dificultad actual, nave elegida, modo (campana|arcade|vuelo_libre),
  `mision_actual`, `pausado`. Factor de tiempo para el bot (`Engine.time_scale`).
- **Guardado** (v1.4, versión 6: VARIAS CAMPAÑAS): `user://vector_zero.save` es el archivo GLOBAL (ajustes, tutoriales, logros,
  cacerías, versión y `ranura` = última campaña normal usada, la que abre "Continuar") y cada campaña vive en
  `user://ranuras/ranura_<1..4|prueba>.save` ({version, ranura, progreso, meta: {creada, fecha, tiempo}}), todos con escritura
  atómica + .bak. En memoria no cambia nada: `Guardado.datos["progreso"]` es el progreso de la ranura ACTIVA. API de ranuras:
  `resumen(id)`, `usar_ranura`, `crear_ranura`, `copiar_ranura`, `borrar_ranura` (borrar o pisar MUEVE el archivo a
  `ranuras/papelera/` con fecha: nunca se destruye nada), `sumar_tiempo`. El MODO PRUEBA nunca llega al archivo de una
  campaña (se guarda la foto real de antes); la ranura PRUEBA es aparte y nunca es la que abre "Continuar". Migración
  v1..v5 → v6: copia intacta `vector_zero.save.v<N>` y el progreso pasa a la ranura 1. Sin `persistir` (bot, pruebas) las
  ranuras viven en memoria. Antes (v1-v5) era un solo archivo: JSON con `version`, escritura atómica y copia .bak. Guarda progreso de misiones
  (medallas, récord, coleccionables, secretos, opcionales por misión y dificultad), créditos, niveles de mejora, naves y desbloqueos, récords arcade
  (top 10), ajustes. Autoguardado al terminar misión, comprar mejora y cambiar ajustes. Migración por versión.
- **Ajustes**: volúmenes (buses Master/Musica/Efectos/Voces), preset gráfico (bajo/medio/alto), sensibilidad, invertir Y, remapeo
  (InputMap guardado), idioma. `aplicar_preset(entorno: Environment, viewport)`.
- **Sonido**: efectos con pool de AudioStreamPlayer3D/2D; música por capas (base + combate + jefe) con fundidos según `intensidad` 0..1.
  Sonidos generados por código (AudioStreamWAV sintetizado) o archivos CC0. En headless: no-op.
- **Efectos**: temblor de cámara (trauma), hit-stop corto, destellos, números flotantes; fábrica de explosiones/partículas con pool.
- **Radio**: cola de líneas (personaje, clave_tr, duración); el panel las muestra con retrato y "beep" por letra.
- **Copiloto** (v1.4): computador de a bordo con voz propia. Sondea a 8 Hz (misiles, terreno, escudo, munición, enemigos a
  la cola), oye Eventos y el daño por zonas de la nave, y habla por una cola con prioridades (`ColaCopiloto`, lógica pura
  en `src/copiloto/`; números en `datos/copiloto.gd`). No pisa a la Radio. Otros sistemas le avisan con `Copiloto.avisar()`.

## 3. Nave y vuelo (lo más importante: tiene que sentirse increíble)
- `nave.gd` es `CharacterBody3D` (colisión con mundo por barrido de move_and_collide: sin atravesar paredes a 120 m/s).
  Lee SOLO un `ControlFuente` (`ejes: Vector2` cabeceo/guiñada, `alabeo`, `turbo`, `freno`, `disparo`, `misil` (mantener=fijar, soltar=lanzar),
  `roll_izq/der` (doble toque = barrel roll), `vuelta` (giro en U), `especial`). `ControlJugador` (teclado+mouse / mando) y `ControlBot`.
- `vuelo.gd`: física arcade PURA (sin nodos; testeable): velocidad objetivo (base/turbo/freno) con aceleración, giro con inercia corta,
  alabeo visual proporcional al giro, barrel roll (0,45 s, i-frames contra proyectiles), vuelta en U (solo arena), barra de turbo.
- **Dos modos** que el tramo decide:
  - **Raíl**: un `Carril` (Node3D) avanza por un Path3D a la velocidad del tramo; la nave es hija lógica: se mueve en un plano local
    (x,y) limitado a un rectángulo suave (p. ej. ±22×±12 m) con algo de adelanto/retraso en z (turbo/freno). Bifurcaciones = el tramo elige
    el siguiente Path3D según por qué portal pasó la nave.
  - **Libre (arena / zona abierta)**: vuelo 360° (cabeceo+guiñada, alabeo automático). Límite: `limites.gd` (esfera o caja) con aviso
    en el HUD y giro asistido de regreso; nunca muerte por límite.
- Colisión con el mundo: daño de raspado + rebote, no muerte instantánea. Si por cualquier causa la nave queda fuera del volumen válido o
  dentro de geometría, `limites.gd` la reubica en el último punto seguro y lo registra (el bot cuenta estos eventos: deben ser 0).
- `camara_persecucion.gd`: sigue un punto detrás/encima con resorte críticamente amortiguado, mira adelante según velocidad, FOV 70→85
  con turbo, temblor por trauma (ruido), ligero desfase lateral al girar. Motion blur leve = shader de pantalla (solo medio/alto).

## 4. Combate
- `Golpe` (RefCounted): dano, tipo (laser|misil|explosion|choque), origen, posicion, critico. `Salud` (Node): vida, escudo con recarga
  tras N s sin daño, i-frames, señales `cambio`, `muerte`. **Todo daño pasa por `Salud.recibir(golpe)`.**
- Proyectiles láser: **sin cuerpos físicos**; `pool_proyectiles.gd` mueve N proyectiles en arrays y hace `intersect_ray` del segmento
  recorrido cada tick (capas: mundo/enemigos o mundo/jugador). Dibujo con MultiMeshInstance3D (un draw call). Proyectiles enemigos igual.
- Misiles: pocos (≤ 24 vivos), nodos con pool; fijación por cono de pantalla (`fijacion.gd`) hasta N blancos según nave/mejora.
- Capas físicas (3D): 1 mundo, 2 jugador, 3 enemigos, 4 partes_jefe, 5 recogibles, 6 disparadores (Area3D de tramos/secretos).

## 5. Enemigos y jefes
- `enemigo.gd` (CharacterBody3D o Node3D cinemático según tipo) + `Salud` + `cerebro.gd` (máquina de estados: entrar, patrullar,
  atacar con AVISO visible (destello + sonido) ≥ 0,4 s, huir/kamikaze). Movimiento por steering simple; evita obstáculos con 1-3 raycasts
  escalonados (no todos los ticks: 10 Hz). Números en `datos/enemigos.gd`, multiplicados por `datos/dificultad.gd`.
- Jefes: `jefe.gd` con `partes: Array[ParteJefe]` (cada una con Salud, al destruirse cambia patrones y suelta efecto), 3 fases por % de vida,
  presentación con cámara, barra en HUD. Patrones en `datos/jefes.gd`.
- Presupuesto: ≤ 40 enemigos activos, ≤ 600 proyectiles, ≤ 24 misiles, ≤ 8 luces dinámicas cercanas (resto emisión+glow).

## 6. Misiones (dirigidas por datos)
- `datos/misiones/mN.gd` describe: entorno (cielo, luz, niebla, paleta), generador de mundo + semilla, lista de **tramos**
  (`rail` con puntos del camino, velocidad, oleadas por distancia, bifurcaciones; `arena`/`abierta` con tamaño, oleadas por tiempo/evento,
  objetivos), secretos (posición, tipo: cueva|tunel|contenedor|rescate), coleccionables (5 núcleos), opcionales, jefe, líneas de radio por evento,
  y **ruta del bot** (waypoints por tramo, incluidos secretos y coleccionables para el modo explorar).
- `mision.gd` construye el nivel en `_ready()` desde los datos (escenas mínimas), encadena tramos, maneja checkpoints y
  vidas/reintentos. **v1.4 · morir pesa (solo campaña, `datos/vidas.gd`)**: naves contadas por dificultad; puntos de control
  solo en momentos clave, declarados en cada misión (`"puntos_control": [índices de tramo]`: mitad de misión, antes del jefe y
  tras él); caer devuelve al último alcanzado (`_volver_a_tramo`) y cuesta puntaje/medalla y parte de la paga; sin naves la
  misión queda en suspenso y emite `derrota(info)` (Flujo abre `ui/derrota.gd`: seguir desde el punto de control con costo,
  reiniciar la misión limpia o volver al hangar; el bot sigue desde el punto de control). Arcade, modos extra, vuelo libre y la
  escena de prueba siguen como antes (checkpoint = inicio de tramo). Emite `mision_terminada` con el resultado (puntaje, tiempo, daño recibido, derribos, %, coleccionables, secretos, opcionales).
- **Vuelo libre**: misma misión sin tramos guiados ni jefe; zonas abiertas conectadas, coleccionables y desafíos (anillos contrarreloj).
- **Arcade**: 6 misiones seguidas, 3 vidas, nave base sin mejoras, récord local.

## 7. Arte (todo coherente y ligero)
- Mallas low-poly por código (`arte/mallas.gd`: naves, enemigos, rocas, módulos de estación) con flat shading y UNA paleta
  (`arte/paleta.gd`) + materiales compartidos (`arte/materiales.gd`: casco, emisivo de acento, vidrio, metal oscuro). Se cachean (una malla por tipo).
  Modelos CC0 (Kenney/Quaternius) solo si suman y se anotan en CREDITS.md.
- Por misión: WorldEnvironment (glow/bloom, niebla volumétrica en medio/alto, tonemap ACES/AgX, ajustes), cielo por shader, luz direccional fuerte.
- Instancias masivas (asteroides, escombros) con MultiMeshInstance3D + colisiones simplificadas solo cerca de la nave.
- Presets: **bajo** (sin niebla volumétrica, glow simple, sombras off, escala 0,75), **medio** (niebla vol. baja, glow, sombras de la luz
  principal 2 cascadas, sin SSAO/SSR/SDFGI), **alto** (sombras 4 cascadas, SSAO, más partículas, motion blur).

## 8. UI
HUD: retícula 2 distancias, marcadores de fijación, escudo/vida, turbo, misiles, combo y puntaje, aviso de misil entrante (flecha + sonido),
indicadores de objetivos y fuera de pantalla, radar simple, panel de radio. Menús: principal, selector de misión (mapa del sistema),
hangar (naves, mejoras, pinturas), opciones, pausa, resultados con medallas animadas, récords. Todo texto con `tr()`.

## 9. Bot y QA
- `ControlBot` produce las mismas entradas que el jugador: en raíl esquiva obstáculos (raycasts hacia adelante) y apunta al enemigo más
  cercano; en libre sigue la ruta de waypoints de la misión, ataca, dispara misiles, entra al jefe. Modos: `--inmortal`, normal, `--ruta=explorar`.
- Informe JSON en `logs/bot-*.json`: por misión y corrida: completada, tiempo, muertes (causa), daño, derribos, eventos de "fuera del volumen"
  y "dentro de geometría" (deben ser 0), fps mín/medio en modo perf, coleccionables/secretos tomados.
- `tools/check.sh`: importación + pruebas (`tests/run_tests.gd`, headless) + bot corto; falla si el log tiene ERROR/WARNING.
  `tools/qa.sh`: bot 20× por misión. Medición de fps con ventana real la hace el arquitecto.

## 10. Rendimiento (60 fps en medio con RTX 4060 Laptop)
Sin `get_nodes_in_group` ni búsquedas en `_process` por enemigo cada tick (registro central); IA a 10-20 Hz escalonada; proyectiles en arrays;
MultiMesh para masas; partículas GPU con pool y límites; sombras solo de la luz principal; materiales compartidos; precalentado de shaders
(una explosión invisible al cargar la misión).