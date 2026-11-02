# Revisión21 — menús y estudio del referente

Implementado por Luna max y revisado por Codex: navegación con glifos propios y etiquetas, Defensa compacta con santuarios/retratos, Ajustes en engranaje, Árbol separado, Armería con Equipo/Gemas/Forja. Gemas muestra ranura y tres espacios de fusión; Forja compara Ahora → Después. Conserva modelos, precios, callbacks y recibos; no cambia combate ni balance.

## Verificación

- `iteration_21_refuge.gd`:54 comprobaciones, en393×844 y1440×900. Clic real en navegación y submenús por viewport; compra real mediante botón, coste/rango/recibo persistidos, rechazo sin fondos y entrada a combate.
- `iteration_17_armory.gd`:39 comprobaciones de inventario100 piezas, filtro/orden, selección, equipado, venta y persistencia. No es una prueba humana.
- `iteration_16_forge.gd`:61 comprobaciones de gemas, engaste, fusión, mejora, reforja, errores y recibos. Modelos permanecen sin cambios.
- Capturas revisadas: `evidence/iteracion-21/mobile-final/`, `desktop-final/`, `growth-reviewed/`, `gems-release/`, `forge-final/`, `armory-final/`. Se corrigió pergamino vacío en escritorio, scroll/corte en inicio móvil y contraste de mejoras. La última revisión descubrió un contenedor de ranura de gemas sin padre: se adjuntó, reapareció su texto y desaparecieron los avisos de objetos/RIDs pendientes al salir en las corridas repetidas relevantes.
- Logs finales `release-check/run.log`, `gems-release/run.log`, `forge-regression/run.log`, `armory/run.log`. Los ensayos intermedios fallidos se conservan como diagnóstico, no como estado final.

Los fixtures usaron APPDATA temporal, sin tocar perfiles reales. Capturas nativas verticales no certifican teléfono físico. Se conserva el contenido provisional de arte y los límites de dificultad20.

## Investigación adicional

DeepSeek completó informe estático APK con12 pantallas/estados y40 funciones. Codex contrastó identidad y referencias seleccionadas, corrigió recomendaciones y documentó funciones existentes y pendientes en `RESEARCH_21_KDR_MENUS.md`. No se ejecutó APK ni se copió su código/arte. Mercado/chatarra agrupada/bestiario no están implementados por esta ronda. No declarar equivalencia total con King Dies Rich.
