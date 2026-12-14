# VECTOR ZERO · Requisitos del sistema

Plantilla para publicar los requisitos (ver `store/requisitos.md` para el texto de Steam). Lo marcado **POR MEDIR** no tiene dato real todavía; no se inventa ninguna cifra.

## Lo que ya se sabe

| Dato | Valor | Fuente |
|---|---|---|
| Sistema operativo | Windows 10/11 de 64 bits | `README.md` |
| API gráfica | Vulkan (Godot 4.7.2, Forward+) | `project.godot`, `README.md` |
| RAM | 8 GB (cifra declarada; consumo real sin medir) | `README.md` |
| Tamaño de la compilación | 171 MB (v1.1, PCK incrustado) | `docs/QA.md` |
| Equipo de desarrollo | RTX 4060 Laptop, i7-12700H, 32 GB, Windows 11 | `docs/GDD.md` §13.1, `docs/QA.md` |
| Internet | No se usa | `README.md` |
| Mando | Opcional; Xbox y PlayStation | `README.md` |
| Presets gráficos | Bajo, Medio, Alto y Ultra | `README.md` |

Rendimiento medido en el equipo de desarrollo (v1.0, 1920x1080, enchufado): preset Medio, escena de estrés con 37 enemigos, 224 fps de media, el 1 % peor en 141 fps; en el resto de escenas y presets, el 1 % peor no baja de 130 fps (`docs/QA.md` §3). No se repitió la medición tras la v1.1.

## Mínimos y recomendados

| | Mínimos | Recomendados |
|---|---|---|
| SO | Windows 10 de 64 bits | Windows 11 de 64 bits |
| Procesador | POR MEDIR | POR MEDIR |
| Memoria | 8 GB (sin medir el consumo) | POR MEDIR |
| Gráficos | Con Vulkan. Probado en Intel Iris Xe integrada (i7-12700H, Vulkan 1.4): juega en preset Medio (~59 fps desde v1.4) o Bajo (~55 fps en v1.3); nivel mínimo de Vulkan POR MEDIR | NVIDIA RTX 4060 Laptop o equivalente (medido) |
| Almacenamiento | POR MEDIR (la compilación v1.4 pesaba 181 MB; ver build v1.6 final) | POR MEDIR |
| Rendimiento esperado | Iris Xe, 1080p, Medio (v1.4): 59,2 fps de media (1 % peor 39,4; estrés 80,5 fps) | RTX 4060 Laptop, 1080p: Medio 226,2 fps / Alto 199,9 fps (v1.4; estrés Alto 119,8 fps) |

## Medición v1.3 (paquete M, 26 nov 2026)
`bash tools/perf.sh --presets=medio,bajo --escenas=m1,estres --segundos=25` (y `--gpu=1` para forzar la integrada; la opción
nueva pasa `--gpu-index` a Godot). 1920x1080, enchufado (81 %), con 4-16 procesos de Godot de otros agentes en paralelo
(las cifras bajas pueden ser algo peores de lo real). Informes: `logs/perf/v13_rtx/` y `logs/perf/v13_irisxe/`.

| GPU | Preset | M1 (raíl) fps medio / 1 % peor | Estrés 35 enemigos fps medio / 1 % peor |
|---|---|---|---|
| RTX 4060 Laptop | Medio | 262 / 146 | 181 / 110 |
| RTX 4060 Laptop | Bajo | 291 / 159 | 182 / 85 |
| Intel Iris Xe (integrada) | Medio | 33 / 12 (200 picos > 25 ms) | 43 / 2 (un tirón de 4,4 s) |
| Intel Iris Xe (integrada) | Bajo | 55 / 21 | 64 / 4 (un tirón de 4,2 s) |

Lectura v1.3: con la Iris Xe el preset Bajo se jugaba (55-64 fps de media) con tirones; Medio no llegaba a 60.

## Medición v1.4 (optimización Iris Xe, 26 nov 2026)
Tras las optimizaciones de preset Medio en v1.4 (FXAA en lugar de MSAA, sombras de 1 cascada a 320 m, sin niebla volumétrica, 75 % partículas, cielo/superficies por preset), medido en 1080p con ventana:
- **Intel Iris Xe (integrada):** `medio` **59,2 fps** de media (1 % peor 39,4; picos >25 ms bajaron de 200 a 3); escena de estrés **80,5 fps** (0 picos, congelamiento de 4,3 s eliminado).
- **NVIDIA RTX 4060 Laptop:** M1 `medio` **226,2 fps**, M1 `alto` **199,9 fps**, estrés `alto` **119,8 fps**.
Nota: repetir medición en ventana tras v1.6 queda listo con `bash tools/perf.sh` (y `--gpu=1` para Iris Xe) cuando Juan autorice pruebas con ventana.

## Cómo medir lo que falta
1. **Consumo de memoria y de disco:** ejecutar la compilación exportada (`bash tools/exportar.sh`) y mirar en el Administrador de tareas el pico de RAM durante una misión larga (M4 o M6) y en el jefe final; anotar el tamaño de `build/VECTOR-ZERO.exe`.
2. **fps en hardware más modesto:** `bash tools/perf.sh --etiqueta=<nombre> --presets=bajo,medio` en un equipo con una GPU de gama de entrada (o limitar la GPU en el equipo de desarrollo, sabiendo que no es lo mismo); el resumen sale en `logs/perf/<nombre>/` y se pasa a `docs/QA.md` §3. Rellenar: fps medio y el 1 % peor.
3. **Nivel mínimo de Vulkan:** comprobar la documentación de Godot 4.7 para el renderizador Forward+ (confirmar ahí el nivel exigido) y, si hace falta cubrir GPU más antiguas, valorar el renderizador de compatibilidad (no está probado en este proyecto).
4. **Steam Deck:** medir los fps en la consola real con cada preset (ver `docs/STEAM.md`).
5. Pasar los datos medidos a `store/requisitos.md` y quitar los `POR MEDIR`.
