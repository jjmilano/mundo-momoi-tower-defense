# Entrega 15 — defensa activa

Fecha: 30/10/2026. Dirección aprobada por José: adoptar el núcleo mecánico de King Dies Rich, con el árbol y los guardianes propios de Mundo Momoi. Investigación y alcance en RESEARCH_15_KING_DIES_RICH.md y ITERACION_15_DIRECCION.md.

## Implementado en este corte

- Árbol central fijo y guardianes estacionarios. Sólo el guardián enfocado ejecuta básicos; brotes conservan automático.
- Toque/arrastre y cursor colocan el foco; cadencia automática hasta pausar, perder foco o abrir una elección. No hay botón por golpe.
- Vigía: trayectoria recta con colisión y fallos reales. Tejedor: impacto de área en el punto. Paladín: cono cercano.
- Selección por retratos, swipe horizontal y Q/E; habilidades y emergencia separadas.
- Cámara fija, frentes visibles, retícula y foco del guardián; reutilización de XP, cartas y evoluciones temporales.
- Calendario de dos atacantes usado como punto inicial de ajuste incluso con tres guardianes elegibles. Este cambio no demuestra balance.

## Revisión de integración

Se detectó y corrigió un error de carga de cámara: Control no tiene to_global; la entrada ahora transforma coordenadas mediante get_global_transform. Exportar sin error no detectó ese fallo de ejecución, por lo que se realizó revisión de navegador.

En navegador local a 1707×908 se observó refugio, inicio, retícula en el lugar pulsado y cambio Vigía→Tejedor con E. La consola de la carga corregida no reportó errores en ese recorrido. Evidencia: evidence/iteracion-15/battle-fixed.png y aim-switch.png. Los registros de exportación se guardan en exports/v15.

Las comprobaciones de simulación enfocadas se detallan en ITERACION_15_COMBATE.md. No se certifica diversión, balance de una partida completa, controles en teléfono físico o todos los tamaños. La composición móvil y el Paladín requieren playtest específico.

## Pendiente de producción

El inventario del referente está investigado; este corte no implementa todavía equipo aleatorio por escuelas, mercado, reforja, gemas fusionables, árbol permanente ampliado, colección, torneos ni todas sus salas. La armería y progresión de 14 siguen siendo una base parcial. El orden técnico de desarrollo, dependencias y criterios críticos están en ITERACION_15_DIRECCION.md.

La referencia de escenario de piedras otoñales queda registrada como inspiración compositiva. Los assets actuales se conservan durante la validación del control; se requiere producción propia de Carlos para consolidar esa estética.
