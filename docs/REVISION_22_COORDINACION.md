# Revisión de coordinación22 — 02/11/2026

OpenCode finalizó en `review_needed`, fuente `d4fc21e` y documentación hasta `15505f7`. Codex verificó que el proceso terminó y tomó propiedad de los ajustes finales. El usuario autorizó entregar el enlace para que el equipo pruebe las hordas después de revisar el layout.

## Revisión visual efectiva

Se abrieron capturas finales desktop1440×900, móvil393×844, Defensa móvil, Mercado y Gemas. El cambio ya es estructural: rail/navinferior, retratos PNG, slots equipados con arte, inventario en mosaico y dock compacto, sobre carbón/marfil/bronce/ámbar. No se declara paridad píxel a píxel con el concepto ni aceptación de José/Carlos; el arte sigue provisional.

Se rechazó el hueco de interacción que OpenCode dejó en móvil: tocar una pieza mantenía Equipar al final del inventario. Codex agregó revelado automático del detalle tras selección y acción **Volver a piezas** que conserva el inventario. La prueba usa input real del viewport y comprueba el detalle dentro de la zona visible sin que el test lo desplace por su cuenta.

En320×568 la cabecera ahora se compacta: retrato, cambio de héroe y Ver equipo; las ranuras se despliegan al pedirlas. Hay una pieza completa visible desde el inicio. Se corrigió también la superposición de iconos/etiquetas en subtabs mediante layout compartido, sin reducir targets por debajo de44px.

La falta de captura de gemas pobladas se cerró con un fixture que acredita un resultado válido en perfil temporal. Se identifica como `test_only_gem_award`; no se fingió haber jugado una defensa humana. Imagen revisada `evidence/iteracion-22/coordinator/gems/hub-coord-gems.png`.

## Verificación posterior a cambios de Codex

- `iteration_22_refuge.gd`:35checks/salida0, ampliados desde29 con selección→detalle visible y retorno al grid en393y320. Logs `evidence/iteracion-21/coord22-ui-ready/run.log`.
- `iteration_21_refuge.gd`:54checks/salida0, navegación, costes/persistencia y Defender. Log `coord22-reg21/run.log` bajo el mismo prefijo histórico del runner.
- `iteration_17_armory.gd`:37checks/salida0,100piezas, comparación, equipar/retirar/vender y preservación de selección/scroll. Log `coord22-reg17/run.log`.
- Capturas320yGemas salida0 y sin avisos nuevos de fugas. La base de OpenCode reporta además economía55, forja61, seguridad29 y entrada real20; no se cuentan repeticiones como cobertura nueva.
- Backend22 no se alteró durante esta revisión. Los precios y el balance siguen siendo hipótesis de alpha, no economía humana validada.

## Publicación y límites

Exportar desde el commit posterior que contiene estos ajustes, a carpeta22-reviewed nueva. No usar los ZIP de fuente `d4fc21e` para publicar la versión revisada. Mantener21 oculto como respaldo y leer página/archivos de vuelta, luego cargar el juego desde itch.

El combate sigue siendo20: árbol fijo con foco de área manual y básicos automáticos de todos los guardianes, poderes seleccionables, emergencia separada y hordas42/54/66. El problema conocido de3guardianesAFK no se resolvió con esta UI. Las pruebas del equipo deben evaluar aporte del foco, dificultad y legibilidad; no presentar el balance como cerrado.

Pendientes humanos: teléfono físico, comodidad, sonido escuchado, diversión y balance por build. No impiden compartir una alpha identificada con esos límites, pero sí afirmar compatibilidad universal o juego final.
