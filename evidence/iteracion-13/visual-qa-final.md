# QA visual — Iteración 13

**Fecha:** 22/10/2026 · **Build Web revisado:** Godot 4.7.2, export con salida 0 (16:33 local) · **Escenario:** `iteration_13_90s_two_fronts_52` · **Versión de contenido:** `13.0-experimental`.

**Frescura del export:** `web/index.html` quedó escrito a las 16:33:00 y `scripts/main.gd` a las 16:33:58. Por eso este informe identifica el export probado, pero no certifica que contenga esa última escritura del runtime. La QA serial debe volver a exportar la versión congelada antes de llamarla definitiva.

## Resultado

El HUD responde bien a los tamaños probados y el fixture N6 muestra las seis firmas en dos filas. En 320×568 el encabezado conserva `Ola 1/3` y SOS queda visible como un target de 44×44. La batalla sigue mostrando una brecha de arte grande frente al concepto aprobado: el runtime usa tiles y personajes pixelados, mientras que el concepto propone una escena pictórica ilustrada con una composición y controles mucho más terminados. **No apruebo la correspondencia visual con el concepto v2.**

## Recorrido web real

En el export Web final, a 393×844, abrí Guardianes, confirmé el roster 2/2 con Vigía en Norte y Tejedor en Sur, e inicié `Entrenar · Árbol sin muros`. La batalla mostró `Oleada 1/3`, `Emerg. 1/2` y la primera entrada de seis enemigos; el reloj avanzó. Un toque en el retrato de Vigía activó su firma: apareció el anillo de objetivo y el retrato mostró 12 s de recarga.

La versión de contenido de esa ruta se corroboró por separado con `Battle.setup` cargando el mismo `data/scenarios/iteration_13.json`, porque el canvas Web no expone su estado a la accesibilidad del navegador. Los PNG y JSON de la matriz de tamaños son **fixtures test-only**, no capturas de una partida real. Se generan con `tests/iteration_13_visual_fixture.gd`, el `main.tscn` real y `Battle` real, con estado congelado y enemigos de presentación.

## Medición de roster y controles

| Fixture | Vista | Firmas | Filas | Target de firma | Emergencia | Visibilidad |
|---|---:|---:|---:|---:|---:|---|
| N2 | 320×568 | 2 | 1 | 68×66 | SOS 44×44 | Todo visible y dentro |
| N2 | 393×844 | 2 | 1 | 68×66 | Emerg. 78×44 | Todo visible y dentro |
| N2 | 844×393 | 2 | 1 | 68×66 | Emerg. 78×44 | Todo visible y dentro |
| N2 | 1440×900 | 2 | 1 | 78×70 | Emerg. 96×44 | Todo visible y dentro |
| N4 | 320×568 | 4 | 1 | 68×66 | SOS 44×44 | Todo visible; rango horizontal residual de 2 px |
| N4 | 393×844 | 4 | 1 | 68×66 | Emerg. 78×44 | Todo visible y sin desplazamiento efectivo |
| N6 | 320×568 | 6 | 2 | 92×64 | SOS 44×44 | 6/6 visibles, dentro del viewport, sin scroll |
| N6 | 393×844 | 6 | 2 | 117×64 | Emerg. 78×44 | 6/6 visibles, dentro del viewport, sin scroll |

En N4 a 320 px queda un recorrido horizontal máximo de 2 px en el contenedor; los cuatro targets se ven y no hace falta desplazarlos para activarlos. En N6 el dock ya es una cuadrícula de tres columnas por dos filas y no contiene un contenedor desplazable.

## Evidencia

Los PNG del fixture y su reporte JSON usan el mismo nombre base:

- N2: [320×568](fixture-n2-320x568.png), [393×844](fixture-n2-393x844.png), [844×393](fixture-n2-844x393.png), [1440×900](fixture-n2-1440x900.png).
- N4: [320×568](fixture-n4-320x568.png), [393×844](fixture-n4-393x844.png).
- N6: [320×568](fixture-n6-320x568.png), [393×844](fixture-n6-393x844.png).
- Export: [stdout](godot-export-final-13.0.stdout.log), [stderr](godot-export-final-13.0.stderr.log).
- Referencia visual: [concepto-escuadrón-v2](../../docs/images/plan13/concepto-escuadron-v2.png).

## Límites

La captura en viewport no certifica interacción en un teléfono físico. El recorrido web real sí confirma el flujo N2 y una activación directa, pero los fixtures N4/N6 solo verifican presentación, tamaño y visibilidad de controles; no demuestran diversión ni balance.
