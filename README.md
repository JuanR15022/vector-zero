# VECTOR ZERO

Acción arcade de naves en 3D (Godot 4.7.2). Se juega sin internet en Windows 10/11.

## Descargar y jugar

Descarga la última versión en **[Releases](https://github.com/JuanR15022/vector-zero/releases/latest)** (VECTOR-ZERO.exe).
Windows 10/11, sin instalar nada y sin internet.

Proyecto de Juan José Restrepo, hecho con asistentes de IA (Claude, Codex y Gemini) bajo su dirección.
Código bajo licencia MIT; las voces y los recursos de terceros tienen sus propias condiciones (ver `LICENSE` y `CREDITS.md`).


## Cómo abrir
- Baja `VECTOR-ZERO-1.8.exe` desde [Releases](https://github.com/JuanR15022/vector-zero/releases/latest) y ábrelo con doble clic. Es un solo archivo: no hay que instalar nada.
- Windows puede mostrar «Windows protegió su PC» porque el archivo no está firmado: pulsa **Más información → Ejecutar de todas formas**.
- La primera vez tarda unos segundos en «Preparar gráficos»; después abre rápido.
- El juego usa la tarjeta NVIDIA (RTX) automáticamente. En Opciones › Gráficos se ve qué GPU está en uso.

## Controles (se cambian todos en Opciones › Controles)
| Acción | Teclado y ratón | Mando (Xbox / PlayStation) |
|---|---|---|
| Dirigir la nave | W A S D o flechas | Stick izquierdo |
| Ajuste fino de rumbo | — | Stick derecho |
| Disparar láser | Clic izquierdo | R2 / RT (analógico) o A / Cruz |
| Misil con fijación | Clic derecho | X / Cuadrado |
| Barrel roll (esquiva) | Espacio | B / Círculo |
| Inclinar (roll) | — | Cruceta izquierda / derecha |
| Bengalas (contramedidas) | F | LB / L1 |
| Vista trasera (mantener) | V | RB / R1 |
| Turbo | Mayús | Y / Triángulo |
| Freno | Ctrl o C | L2 / LT (analógico) |
| Vuelta rápida | Q | Cruceta abajo |
| Especial (EMP) | E o clic central | Cruceta arriba o R3 |
| Habilidad del piloto | X | LS / L3 (pulsar el stick izquierdo) |
| Pausa | Esc | Options / Start |

Los íconos en pantalla cambian solos entre teclado, Xbox y PlayStation (DualSense). La vibración se regula o apaga en Opciones.

### En los menús (v1.1)
Todo se maneja con el mando, sin ratón: cruceta o stick para moverse, **A / Cruz** acepta y **B / Círculo** vuelve atrás en cualquier pantalla. Las pestañas y categorías cambian con solo pasar el foco por encima, o directo con **LB / L1** y **RB / R1** (**Q** y **E** en teclado).

### Pantalla (v1.1)
El juego abre en **pantalla completa sin bordes** a la resolución del monitor. En Opciones › Gráficos se elige el modo (ventana, sin bordes o exclusiva) y la resolución. **Alt+Enter** o **F11** alternan entre ventana y pantalla completa en cualquier momento.

### Táctica: lo estrecho (v1.1)
Si un caza se te pega a la cola en una zona abierta, métete por un cañón, un túnel, bajo una losa o entre arcos (las bocas tienen luces frías). Los pilotos novatos dudan o se estrellan (derribo con bono **MANIOBRA**), los medios rodean y llegan tarde, y los ases te siguen por el mismo hueco.

## Modos
- **Campaña**: 6 misiones con historia, medallas y dificultades Fácil, Normal, Difícil y Pesadilla (se desbloquea).
- **Hangar**: mejoras, 6 naves con estilo propio (Albatros, Cernícalo, Bastión, Colibrí, Cóndor y Fénix) y pinturas con los créditos del juego (nunca dinero real).
- **Arcade**: puntaje con vidas y tabla de récords local (nave base, sin tienda).
- **Modo extra** (sin historia): **Infinito**, con dificultad que sube y récord propio, y **Asalto**, una partida corta de 5 etapas con jefe final.
- **Armas, estilos de piloto y rarezas**: 12 armas en cuatro rarezas (común, rara, épica, legendaria) y 4 habilidades/estilos desbloqueables para Mateo Vega (Sobrecarga, Reparación de campo, Frenesí y Barrido). Se encuentran jugando o se compran en el hangar y al comerciante que aparece en las zonas abiertas.
- **Vuelo libre**: los mapas ya completados, con secretos, coleccionables y desafíos.

## Guardado
Automático al terminar una misión, comprar o cambiar opciones. Se guarda en
`%APPDATA%\Godot\app_userdata\VECTOR ZERO\vector_zero.save` (con copia `.bak`).
Para empezar de cero, cierra el juego y borra esa carpeta.

## Requisitos
Windows 10/11 de 64 bits, GPU con Vulkan (probado en Intel Iris Xe integrada y NVIDIA RTX 4060 Laptop), 8 GB de RAM. Presets Bajo, Medio, Alto y Ultra (NVIDIA). Ver `docs/REQUISITOS.md`.

## Logros y Steam (v1.2)
El menú principal tiene **Logros** (30, algunos ocultos; no se ganan con el bot ni en modo inmortal) y muestra la versión en una esquina. El juego lleva preparada la capa de Steam (opcional: sin Steam funciona igual) y el material de la tienda: ver `docs/STEAM.md` (qué está listo y qué solo puede hacer Juan), `docs/REQUISITOS.md` y la carpeta `store/`.

Créditos y licencias: `CREDITS.md`.

## Novedades de la v1.4 – v1.6 (nov–dic 2026)
- **Campaña en 4 ranuras y vuelo libre en corredores (v1.4):** 4 ranuras de partida + modo prueba (`juanjose`), dificultad Fácil, vuelo libre dentro de los corredores (salvo conductos cerrados de M3 y M6) y optimización a ~59 fps en Medio con Intel Iris Xe.
- **Mando, jefes y rarezas (v1.5):** transiciones y carga de misión sin tirones, cascos sólidos en jefes, navegación de mando depurada y balance de las 6 naves y 12 armas.
- **Voces en español con ElevenLabs (v1.6):** 457 líneas habladas en español con voces diseñadas para cada personaje (plan Creator, uso comercial permitido), subtítulos configurables y volumen propio. Cómo regenerarlas: `docs/VOCES.md`.

## Novedades de la v1.3 (26 nov 2026)
- **Campaña en orden**: las misiones se abren de M1 a M6; las superadas se repiten desde "Misiones completadas · rejugar". Vuelo libre, Arcade y Modo extra están en "Otros modos".
- **Historia**: briefing hablado antes de cada misión, cierre y escena de hangar al terminarla (se saltan) y **Diario de misión** en la pausa y en el menú.
- **Voces** en español para todos los diálogos, con subtítulos configurables (Opciones › Accesibilidad) y volumen propio (Opciones › Audio). Cómo regenerarlas: docs/VOCES.md.
- **Frenar para que te pasen**: con un enemigo pegado a tu cola, frena en el momento justo (regla "COLA" bajo la retícula) y se pasa por delante: bono OVERSHOOT.
- **5 enemigos nuevos**: Hidra, Bisonte, Aguja, Velo y el as rival VESPER.
- Choques coherentes, daño por zonas, obstáculos destructibles, cámara lenta al fijar, cacerías, más naves, logros, opciones de accesibilidad y el código "juanjose" en la pausa (modo prueba, sin récords ni logros).
- Evidencia y lo que falta por juzgar jugando: docs/QA.md §10 y docs/PLAYTEST.md.
