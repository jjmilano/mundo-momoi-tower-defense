# Estado exacto de transferencia22 — 02/11/2026

## Propiedad liberada

Luna visual22 y economy22 finalizaron su corte y declararon que no seguirán escribiendo. Codex termina documentación, verificación inicial y arranque de OpenCode. **OpenCode pasa a ser el único escritor de runtime al recibir este encargo.** No reactivar esos agentes mientras trabaje.

Última entrega pública:21, runtime `bc5a154`, documentación posterior `816be80`. Los cambios22 actuales son un corte local incompleto, no una alpha publicada. El código22 puede estar respaldado en un commit WIP de handoff posterior; comprobar HEAD y status, sin reset.

## Qué existe22

- `scripts/refuge_ui.gd`: primer corte de layout carbón/marfil/bronce/ámbar, rail desktop, nav móvil inferior, dock squad+Defender; retrato de armería y atlas real en tarjetas. No se generó helperchrome.
- `scripts/item_inventory.gd` y `scripts/expedition_store.gd`: backend de chatarra segura y mercado con métodos del contrato; sin integraciónUI.
- `tests/iteration_22_economy.gd`, `docs/ECONOMIA_22.md`: pruebas y reglas exactas.
- Imagen de referencia y atlas real en `assets/iteration22/`, con README de origen/mapa. `.impeccable.md` refleja la corrección de José.
- Handoff detallado `docs/HANDOFF_22_OPENCODE.md`; no sustituye esta lista de defectos observados.

## Verificaciones efectivas de Codex

- Parse de `refuge_ui.gd` con Godot4.7.2: salida0 (`evidence/iteracion-21/handoff22-parse/run.log`; el runner anterior conserva ese prefijo, no implica fuente21).
- `iteration_22_economy.gd`: repetido por Codex sobre el corte integrado,55checks/salida0 (`evidence/iteracion-21/handoff22-backend/run.log`). Luna reportó además inventario44, economía17/21 y save_safety29; esos resultados no sustituyen nueva QA visual.
- Capturas reales desde Main: `evidence/iteracion-22/handoff-mobile/hub-handoff-mobile.png` (393×844), `handoff-desktop/hub-handoff-desktop.png` (1440×900). Ambas producen imagen y salida0, pero hay avisos nuevos de fuga1CanvasItem/4ObjectDB/1resource al salir: investigar, no declarar cierre limpio.
- Importar el proyecto intentó leer el CSV de investigación como traducción y emitió errores por columnas con '/'. Codex añadió `evidence/.gdignore` para que evidencia no sea recurso del juego, y `assets/iteration22/studies/.gdignore` para excluir estudios. Conservar informes originales; no borrar carpetas enteras. Verificar el siguiente import tras ese ajuste.

## P0 visuales encontrados: NO publicar este corte

1. **Móvil recorta ancho:** en la captura393×844, selector de héroe sale por la derecha; subtabs/ranuras se ensanchan y contenido se corta. Hacer que contenedores expandan dentro del ancho real, mínimo0, wrap/shrink adecuados y sin sumar ancho de retrato+descripción+OptionButton mayor que la hoja. No bajar tipografía como solución.
2. **Sigue pareciendo formulario:** filas Arma/Vínculo, filtro y orden siguen siendo botones textuales enormes. Sustituir selector de slots por dos ranuras visuales con objeto equipado y estado; filtro/orden como toolbar compacta, no otra fila principal de cajas.
3. **Panel desktop demasiado vacío:** hoja oscura690px con una pieza arriba y gran hueco no reproduce la referencia. Usar altura/densidad adecuadas al contenido y al catálogo. En fixturepoblado mostrar grilla/slots reales; en perfilnuevo vacío estado intencional, no objetosfalsos.
4. **Ilustración de equipo diminuta:** el arco renderiza pequeño dentro de una tarjeta aún dominada por texto. Dar~64–80px al objeto en tarjetas de inventario y~72–96en equipadas según viewport; respetar aspectratio/transparencia. El atlasnoes un recursopromocional: debe verse en el juego.
5. **Dock largo y sin jerarquía:** desktop distribuye dos retratos en cajas inmensas en vez de chips compactos. Mover capacidad+retratos compactos juntos y CTA destacado con espacio real, sin tres rectángulos vacíos ocupando todo.
6. **Navegación desproporcionada:** rail convierte cada destino en botónaltísimo; el activoÁmbar tiene icono poco legible/ausente. Usar entradas compactas con estado de selección claro; negro/ámbar con contraste suficiente.
7. **Retrato del héroe y estadísticas pendientes:** retrato actual pequeño, sin slots equipados ni métricas compactas que expliquen la build. Datos reales, sin niveles inventados de la imagen.
8. **Todo lo demás requiere coherencia:** Guardianes/Gemas/Forja/Árbol/Códice todavía necesitan revisiónconelnuevotema; no asumir que cambiarconstantesasegura contraste.
9. **Cuidado con fuga de nodos:** avisos al salir aparecen trasprimerlayout22; buscar nodos creados que no se agregan alparent (el problema21fueunsocket_details noañadido).
10. **CTA no debe usar emoji:** el corte agregó un carácter de espadas antes de DEFENDER; sustituir por glifo propio/texture de la UI, con alineación y contraste controlados.

Los fixtures visuales pueden decir `problems:[]` a la vez que la imagen demuestra un recorte. Esa lista no es aceptación automática. La métrica `armory_visible_rows:0` en mobile revela asimismo que el inspector de fixture sigue buscando la estructura anterior; actualizarlo solo después de corregir visibilidad real.

El import posterior con `.gdignore` pasó salida0 sin los errores de traducción CSV. Solo avisó de regeneración del UID del test22 que Luna había eliminado; conservar el UID de Godot junto al test, no repetir esa eliminación.

## Backend22: cierre y límites

Ver `ECONOMIA_22.md`. No está expuesto enUI. Mercado4ofertas, precios6/9actuales ≥3×venta, un refresco por resultado de defensa nuevo aceptado, sin crédito en abandono/replay. Chatarra solo comunes/infrecuentes duplicados simples dominados con alternativa retenida; excluye equipado/protegido/favorito/start/legacy/socket/afijos/raridadalta. Preview y confirmación atómicos, recibos idempotentes. No asumir que tener flags en el modelo significa que hay UI de favoritos.

## Primera secuencia de OpenCode

1. Leer handoff+esteestado+imagen+diff.
2. Escribir `evidence/iteracion-22/opencode/STATUS.json` running, ownership y fase.
3. Corregir P0mobile/P0composición y fuga antes de integrar Mercado.
4. Capturar nuevamente mismoestado/tamaño, comparar sin imagenmockuppegada.
5. Cerrar restantes páginas y transaccionesUI; suite/rutas indicadas.
6. Buildlocal22 y `review_needed` paraCodex. No publicar, no cambiar credenciales, no reinstalar Godot.

## Aviso y seguimiento

Codex registrará PID/sessionID del proceso nuevo en `evidence/iteracion-22/opencode/LAUNCH.json`, y un seguimiento revisará STATUS/actividad/Git. No necesitas enviar mensajes externos; actualizar esos archivos y terminar con un resumen claro constituye el aviso. No relanzarte ni duplicar procesos.
