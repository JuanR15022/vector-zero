# VECTOR ZERO · Requisitos para la página de Steam

Pegar en el apartado "Requisitos del sistema" de Steamworks. Los datos marcados **POR MEDIR** los rellena el arquitecto con una medición real (ver `docs/REQUISITOS.md` para el método y lo ya medido).

## Mínimos
- **SO:** Windows 10 de 64 bits
- **Procesador:** POR MEDIR
- **Memoria:** 8 GB de RAM (cifra del `README.md`, consumo real POR MEDIR)
- **Gráficos:** tarjeta con soporte de Vulkan (versión mínima pendiente de medir). Referencia medida en v1.4: Intel Iris Xe integrada, preset Medio.
- **Almacenamiento:** POR MEDIR con la compilación final (la exportación de la v1.1 pesa 171 MB; añadir margen para guardados)
- **Notas adicionales:** preset Medio a 1080p con Intel Iris Xe: 59,2 fps de media en v1.4 (1 % peor 39,4; estrés 80,5 fps). Mando recomendado, no obligatorio.

## Recomendados
- **SO:** Windows 11 de 64 bits
- **Procesador:** POR MEDIR (referencia de desarrollo: Intel Core i7-12700H)
- **Memoria:** POR MEDIR
- **Gráficos:** NVIDIA RTX 4060 Laptop o equivalente (medido)
- **Almacenamiento:** POR MEDIR (igual que en mínimos)
- **Notas adicionales:** preset Medio/Alto a 1080p con RTX 4060 Laptop: 226,2 fps en Medio y 199,9 fps en Alto (Misión 1, v1.4; estrés Alto 119,8 fps). Mando Xbox o PlayStation recomendado.

## Datos medidos hasta ahora (referencia, no son requisitos)
- Equipo de desarrollo: RTX 4060 Laptop, i7-12700H, 32 GB, Windows 11, 1920x1080, enchufado.
- Preset Medio, escena de estrés con 37 enemigos: 224 fps de media y el 1 % peor en 141 fps (`docs/QA.md` §3, medición de la v1.0; no se repitió tras la v1.1).
- v1.3 (26 nov): RTX 4060 Laptop Medio/Bajo y Intel Iris Xe Medio/Bajo medidos con `tools/perf.sh` (tabla en `docs/REQUISITOS.md`).
- v1.4 (26 nov): Intel Iris Xe Medio 59,2 fps / estrés 80,5 fps; RTX 4060 Laptop Medio 226,2 fps / Alto 199,9 fps / estrés Alto 119,8 fps (`docs/REQUISITOS.md`).
- Los 8 GB de RAM y "Windows 10/11 de 64 bits" vienen del `README.md`; el consumo real de memoria **no está medido** (POR MEDIR).

## Idiomas (tabla de Steamworks)
| Idioma | Interfaz | Audio | Subtítulos |
|---|---|---|---|
| Español (España / Latinoamérica) | Sí | Sí (457 líneas habladas en español) | Sí |
| Inglés | Sí | Solo en español (o texto con sonido de radio si se apagan voces) | Sí |

(Confirmar en Steamworks cómo declarar el idioma "Español - España" y "Español - Latinoamérica".)
