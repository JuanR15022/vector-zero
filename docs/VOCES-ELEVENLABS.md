# ElevenLabs · evaluación (v1.5, 30 nov 2026). Solo evaluación: no se contrató nada, no se subió ninguna grabación y no se regeneró el catálogo

**Para qué:** decidir si vale la pena pagar ElevenLabs para las voces del juego **después** de oír la muestra local
(Kokoro, gratis; ver docs/VOCES.md §9 y docs/PRUEBAS-JUAN.md §2). Si la muestra de Kokoro le convence a Juan, este
informe sobra.

## 1. Lo que habría que generar (contado en el código, no estimado)
`tools/voces/generar_voces.py` descubre las líneas en el código y `i18n/textos.csv`; se contó el texto que se DICE
(`texto_para_voz`), sin la parte que no se lee:

| Lote | Líneas | Caracteres |
|---|---|---|
| Todo el catálogo | 457 | 22.376 |
| Solo Clara y Mateo (lo que compara la muestra) | 212 | 8.545 |
| Méndez (briefings largos) | 81 | 5.956 |
| Registros del archivo (narrador de los fragmentos) | 30 | 3.468 |
| Krane, Ábaco, Vesper, piloto rescatado, narrador | 77 | 3.481 |
| Copiloto (avisos cortos) | 57 | 926 |

Por tipo: 286 de radio, 141 de cinemática y 30 de archivo.

## 2. Precio y créditos (páginas oficiales, consultadas el 30 nov 2026)
- **Créditos por carácter:** "On the website, every model costs 1 credit per character". Por API, Eleven v3 y
  Multilingual v2 cuestan 1 crédito y Flash/Turbo 0,5 (https://elevenlabs.io/pricing). Para español con actuación
  conviene **Eleven v3** (o Multilingual v2): **1 crédito = 1 carácter**.
- **Planes** (https://elevenlabs.io/pricing, USD; pueden variar por país):
  Free 0 USD, 10.000 créditos/mes, **sin uso comercial**. Starter 6 USD/mes (**primer mes 1 USD**), 30.000 créditos.
  Creator 22 USD/mes (**primer mes 11 USD**), 121.000 créditos. En los planes de pago los créditos que no se usan se
  acumulan hasta dos meses (máximo el doble de la cuota) y se pierden si se cancela o se baja de plan.
- **Tomas:** según la documentación de texto a voz (https://elevenlabs.io/docs/overview/capabilities/text-to-speech),
  se puede regenerar gratis hasta 2 veces solo si el texto y los ajustes son idénticos; cualquier cambio cobra de nuevo.
  (Leído en resumen, no la cita literal en inglés: **asumimos que cada toma cobra**.)

| Lote | 1 toma | 2 tomas | 3 tomas | Plan que alcanza |
|---|---|---|---|---|
| Clara y Mateo | 8.545 | 17.090 | 25.635 | **Starter, primer mes: 1 USD** |
| Todo el catálogo | 22.376 | 44.752 | 67.128 | **Creator, primer mes: 11 USD** (Starter no alcanza ni con 2 meses acumulados: 60.000) |

Con Creator sobran unos 54.000 créditos tras 3 tomas de todo: alcanzan para la voz del tráiler y una tanda de
narraciones de reels (propuesta para el otro proyecto; no se tocó nada de él).

## 3. Licencia y requisitos
- **Uso comercial:** los Términos (https://elevenlabs.io/terms-of-use) dicen que los usuarios gratis "may only use the
  Services for non-commercial purposes" y los de pago "may use the Services for commercial purposes"; "you retain all
  rights in and to your Output". Para un juego vendido en Steam hace falta **plan de pago** (Starter basta: las fuentes
  dicen "paid plan" sin distinguir planes).
- **Después de cancelar:** según el artículo de ayuda 15993008593297, lo generado durante la suscripción conserva la
  licencia comercial "forever". **Ojo:** esa página devolvió 403 al leerla; la frase sale del extracto del buscador. Juan
  debería leerla antes de pagar.
- **Voice Library:** su uso comercial depende de un anexo ("Voice Library Addendum") que no se pudo leer. **No
  confirmado.** Por prudencia, usar voces diseñadas por uno (Voice Design) o las predeterminadas, no voces de terceros.
- **Edad:** mayor de 18 años (Términos §1(a)).
- **Clonación:** no se propone. Solo serviría con la voz propia o con autorización escrita.

## 4. Recomendación
1. **Primero, oír la muestra de Kokoro** (PRUEBAS-JUAN §2). Si convence: pasar todo a Kokoro (0 USD, local, Apache-2.0)
   y no contratar nada.
2. Si no convence y la mejora se nota en Clara y Mateo: **Starter, primer mes (1 USD)** para una prueba de 10 líneas
   con v3 y, si sale bien, las 212 líneas de los dos con 3 tomas (25.635 créditos: cabe).
3. Solo si se quiere rehacer **todo** el catálogo con 2-3 tomas: **Creator, primer mes (11 USD)**, y cancelar al
   terminar (los créditos acumulados se pierden al cancelar).
4. Lo que haría falta de Juan: cuenta propia (+18), el pago y elegir las voces. Juan viaja el 5 dic: si se hace, es
   a la vuelta (ene 2027). Nada de esto bloquea la v1.5.

Fuentes: https://elevenlabs.io/pricing · https://elevenlabs.io/docs/overview/capabilities/text-to-speech ·
https://elevenlabs.io/terms-of-use · https://help.elevenlabs.io/hc/en-us/articles/15993008593297 (403; extracto).
