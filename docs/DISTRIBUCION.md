## Iteración 27 — historial de defensas (13/11/2026)

Corte local de la **iteración 27** sobre `main` (`238290a`), **sin publicar**: la subida a itch.io
sigue como acción externa de José. El build y el paquete están en `exports/iter27/`; el detalle
completo en [ITERACION_27_INDEX](ITERACION_27_INDEX.md) y
[ITERACION_27_HISTORIAL](ITERACION_27_HISTORIAL.md).

- **Qué cambió:** el Códice muestra las últimas diez defensas (resultado, capítulo alcanzado,
  tiempo y luz), guardadas de forma aditiva en el perfil con migración de partidas anteriores y
  textos ES/EN. No cambia combate, economía ni los gates de la iteración 23.
- **Build crudo:** Windows 135.935.480 B (`windows/MundoMomoi.exe`) y web de 9 archivos
  (66.516.879 B). `MANIFEST.json` con commit, SHA-256 y `tracked_dirty_count: 0`.
- **Paquete:** `mundo-momoi-web-iter27.zip` 36.735.041 B (sha256 `86d3d924…e4e1e`) y
  `mundo-momoi-windows-iter27.zip` 65.611.028 B (sha256 `d6bc3aa2…fa91e9`), con `SHA256SUMS.txt`
  (9 entradas), `PACKAGES.json` con `uploaded: false` y los 9 hashes reverificados tras mover el
  paquete a este repositorio (`BAD=0`).
- **Verificación:** suite nueva `iteration_27_history` 46 checks; batería **43/43 suites headless
  (2.142 checks)** y 3 suites nativas PASS (p95 7,74–11,81 ms, `problems: []`).
- **Merge de investigación (iteración 28):** el paquete de conocimiento de King Dies Rich 1.8.0
  quedó integrado en `docs/research/kdr-1.8.0/` con procedencia y hashes; la operación está en
  [ITERACION_28_MERGE](ITERACION_28_MERGE.md). El paquete de la iteración 26 sigue disponible en
  `exports/iter26/`.

## Iteración 25 — mejora continua local (11/11/2026)

Corte local de la **iteración 25** sobre la rama `codex/iter25-continuo` (base `main` `4bc2d6e`),
**sin publicar**: la subida a itch.io queda como acción externa de José. Los paquetes están listos y
verificados en `exports/iter25-release/`; la guía de subida (título, descripción, tags, capturas,
rollback y checklist de 10 pasos) está en
[ITERACION_25_PUBLICACION](ITERACION_25_PUBLICACION.md).

- **Qué cambió:** higiene de `.import` (R1), paquete de publicación verificado (R2), QA web
  extendida a 320×568 y 844×393 más teclado y recarga (R3), gate de performance con 5 pasadas de
  ventana nativa (R4), i18n del texto **dibujado** en combate con lint ampliado (R5) y pulido UX del
  refugio en 320 y 1440 (R6). El detalle vive en [ITERACION_25_INDEX](ITERACION_25_INDEX.md).
- **Paquetes:** `mundo-momoi-web-iter25.zip` 36.715.913 B (sha256 `e91c8155…6f1b`) y
  `mundo-momoi-windows-iter25.zip` 65.591.139 B (sha256 `2c72c908…3279`), con licencias y `LEEME.txt`.
  `SHA256SUMS.txt` tiene 9 entradas y `tools/package_release.ps1 -VerifyOnly` recalcula 11 hashes
  PASS; la extracción de ambos ZIP coincide con el manifiesto (16 y 8 entradas).
- **Artefactos crudos:** web de 9 archivos (66.495.307 B; `index.pck` 26.645.156 B, `index.wasm`
  39.514.754 B) y un único `MundoMomoi.exe` de 135.914.640 B con el PCK embebido (129,62 MiB,
  3,38 % menos que el corte de la iteración 23).
- **Verificación:** 38 suites headless PASS, 3 suites nativas PASS y smoke web `probe-393` con
  `ok=true`, 0 pageerrors y 0 requestfailures sobre el build empaquetado servido por HTTP
  (`crossOriginIsolated=true`, canvas 393×844). Los detalles y comandos están en el índice de la
  iteración.
- **Requisitos:** los mismos del prototipo: Godot 4.7.2 con sus plantillas para reconstruir; navegador
  con WebGL 2 y WASM de un solo hilo (sin COOP/COEP) para la web; Windows x86_64 para el ejecutable,
  sin instalación (puede advertir que no está firmado). El audio web depende del primer gesto del
  jugador y el guardado pertenece al navegador y al sitio.
- **Límites:** no se publicó en itch ni se subió a Drive; sigue sin haber prueba en dispositivo
  físico, audio real ni playtest humano de diversión. El catálogo EN se mantiene a mano y el lint
  detecta huecos de UI/contenido, no estilo de traducción. La ejecución de `iteration_24_ux` debe
  usar un perfil de pruebas nuevo: con saves acumulados su check de fugas da un falso positivo.

## Alpha22 publicada — revisión visual y prueba de hordas (02/11/2026)

URL actual https://jjmilano.itch.io/mundo-momoi. Fuente revisada `15e7fa1`, web20243323 yWindows20243324.21oculta como respaldo. [Recibo/verificación](PUBLICACION_22_ITCH.md) · [Guía breve de prueba](PRUEBA_22_EQUIPO.md). El combate conserva20 y su balance sigue provisional. Los apartados siguientes son historial.

## Alpha21 anterior — refugio visual (02/11/2026)

Estado actual: [itch público21](https://jjmilano.itch.io/mundo-momoi), web y Windows. Fuente `bc5a154`,20 oculto como respaldo. [Recibo, verificación y límites](PUBLICACION_21_ITCH.md). Refugio con iconos, destinos y escuadrón; Armería dividida en Equipo/Gemas/Forja. El combate conserva20. Los apartados siguientes son historial de publicaciones.

## Alpha20 anterior — foco circular (02/11/2026)

- Runtime revisado: `a31070c`, sobre el cierre de DeepSeek `db4c199`. Se corrigió además el tap/swipe de retratos con enrutamiento real del viewport; [revisión y límites](REVISION_20_COORDINACION.md).
- Web y Windows exportados con salida0 a `exports/v20-focus-20261102-reviewed/`; fuente rastreada limpia. El exe arrancó cinco frames en headless con APPDATA aislado y salida0: solo prueba de arranque. Manifiesto SHA256 en `evidence/iteracion-20/coordinator-review/export-manifest.json`.
- ZIP web y Windows publicados desde `exports/itch-20-reviewed-20261102/`, con fuentes/licencias y `index.html` raíz. SHA256 y CRC comprobados. [Recibo, IDs, rollback y límites](PUBLICACION_20_ITCH.md).
- José autorizó retomar la sesión. Subidas20 exitosas,19 oculto como respaldo. Recorrido público web observado: refugio, combate, cambio de guardián, mejora de nivel y pausa.

## Alpha compartible — itch.io (02/11/2026)

- URL actual: https://jjmilano.itch.io/mundo-momoi. Corte20, web y Windows, gratuito sin pagos. Público por enlace y sin indexación en catálogo; código de GitHub permanece privado.
- Publicación, archivos y acceso anónimo leídos de vuelta; recorrido web parcial observado. [Registro y límites](PUBLICACION_20_ITCH.md). Balance con tres guardianes y móvil físico pendientes.
- Sites histórico se conserva en la entrega 15. No se transfieren automáticamente guardados entre dominios.

## Trabajo local — iteración 19 (01/11/2026)

- Código privado en `codex/combate-con-identidad-12`. [Estado actual](ESTADO_IMPLEMENTACION_19.md): resumen de daño efectivo, último golpe, premio breve y build plegable; sin cambio de balance.
- Build de este corte: `exports/v19-resultados-20261101/web/index.html` y `exports/v19-resultados-20261101/windows/MundoMomoi.exe`. El manifiesto en `evidence/iteracion-19/integration-20261101/export-manifest.json` identifica HEAD fuente, hashes y salida de cada exportación; la fuente posterior puede incluir sólo evidencia/documentación de entrega.
- Ambos exports terminaron con salida 0 desde fuente `054dd15`, con estado rastreado limpio. El paquete Windows arrancó cinco frames en headless sobre perfil temporal, salida 0; no equivale a una partida completa ni valida el render web.
- Integración independiente: 382 comprobaciones aprobadas en nueve suites. El fallo previo de dos aserciones heredadas de armería se conserva y se distingue de la pasada corregida. Capturas técnicas a 320×568, 393×844 y 1440×900; sin certificación de teléfono físico ni playtest humano.
- Este corte era local al cerrarse el 01/11. Su publicación posterior en itch.io está registrada arriba; la demo de Sites conserva la entrega 15. Sin merge ni release de GitHub.

## Trabajo local anterior — iteración 18 (01/11/2026)

- Código privado en `codex/combate-con-identidad-12`. [Estado actual y pruebas](ESTADO_IMPLEMENTACION_18.md): corrección de la ruta de poderes del HUD, evolución provisional del Paladín y geometría visual del barrido.
- Build local de esta ronda: `exports/v18-paladin-20261101/web/index.html` y `exports/v18-paladin-20261101/windows/MundoMomoi.exe`. Consultar `evidence/iteracion-18/integration-20261101/export-manifest.json` para HEAD exacto, hashes y resultado de exportación. La fuente posterior al manifiesto puede incluir cambios sólo documentales.
- Integración independiente: 301 comprobaciones en ocho suites. Capturas técnicas a 393×844; no se declara teléfono físico ni prueba humana de dificultad.
- La comprobación web automatizada sigue limitada por captura negra y callbacks de animación cercanos a 1 Hz en ese entorno. Cartas/resultado web continúan pendientes. No se publicó ni se cambió el alojamiento.

## Trabajo local anterior — iteración 16 (31/10/2026)

- Código de trabajo en la rama privada `codex/combate-con-identidad-12`; consultar el commit más reciente en Git. [Estado y verificaciones](ESTADO_IMPLEMENTACION_16.md).
- Se generan exportaciones locales en `exports/v16/web` y `exports/v16/windows`; son pruebas de trabajo y pueden quedar desactualizadas cuando cambia el código. La exportación no acredita una sesión completa ni el funcionamiento en un teléfono físico.
- Corte OpenCode 31/10/2026: exportaciones locales nuevas en `exports/v16-opencode-20261031/web` y `.../windows` (Godot 4.7.2, salida 0, registros sin errores) y revisión del paquete web servido por HTTP local: arranque, apuntado, pausa con espacio, abandono confirmado, compra del árbol y persistencia tras recargar. Sin publicación ni cambio de alojamiento. [Detalle](CORTE_20261031_OPENCODE.md).
- El paquete web fraccionado se probó localmente, pero no se publicó como iteración 16. Por indicación de José, la elección del alojamiento no debe frenar el desarrollo; la distribución definitiva se revisa más adelante.

## Última entrega pública registrada — Defensa activa 15 (30/10/2026)

- URL: https://mundo-momoi-demo.tempestsouthern.chatgpt.site ; Sites versión16, despliegue `appgdep_6ae4c2aafcf081919fb985eceaf793ae`, succeeded.
- Código jugable: `3df8be7`; investigación/evidencia: `b033bf6`, rama privada codex/combate-con-identidad-12. Fuente Sites `fc21cb1313aeaa8cd3db8b0084ca5c53376d014d`. Sin merge a main.
- Web y Windows release exportados; ZIP en exports/v15/MundoMomoi-Web-15.zip y MundoMomoi-Windows-15.zip, con licencias.
- Primer corte del giro a árbol fijo, apuntado espacial y cambio de héroe; XP y elecciones de 14 conservadas. Investigación y hoja de ruta completas: RESEARCH_15_KING_DIES_RICH.md e ITERACION_15_DIRECCION.md.
- Revisión de navegador: inicio, retícula y cambio con E; simulación enfocada de quietud, hit/miss y pausa. Pendiente balance humano y teléfono físico. El catálogo de equipo/gemas/forja del referente aún no está implementado. Ver ITERACION_15_ENTREGA.md.
- Investigación, decisiones y estado de implementación añadidos al documento compartido en Drive sin reemplazar el original de Carlos.

## Entrega anterior — Iteración 14 experimental (23/10/2026)

- Demo en https://mundo-momoi-demo.tempestsouthern.chatgpt.site, Sites versión **15**, despliegue `appgdep_6adb88e9ee40819186d9614fec9231db`, estado `succeeded`.
- Código privado `ebab740b9446617f99aecf28ca52e995c7028de2` en `codex/combate-con-identidad-12`; fuente Sites `698d138ae91a976cb2adcae65e04a42406e349b1`. Sin merge a main.
- Exportaciones release Web/Windows con salida 0 y sin errores de script/exportación en registros finales. ZIP con licencias: `exports/v14/MundoMomoi-Web-14.zip` y `exports/v14/MundoMomoi-Windows-14.zip`.
- Santuario pintado y recinto en rombo; entrenamiento de dos o tres guardianes, XP compartida, 12 mejoras temporales y dos evoluciones; oleadas de 60 s o experimento de 180 s, más limpieza.
- Revisión local a 320 px: refugio, cartas legibles, elección y reanudación, selección e inicio con tres guardianes. Se corrigieron el ancho del refugio y el perfil usado por su vista previa. [Entrega y límites](ITERACION_14_ENTREGA.md).
- Pendientes: playtest humano completo de diversión/balance, teléfono físico, revisión exhaustiva de escritorio/horizontal y arte definitivo de Carlos. No reutilizar las cifras de pruebas de versiones anteriores como certificación de esta entrega.

## Entrega anterior — Iteración 13 experimental (22/10/2026)

- [Demo pública en la misma URL](https://mundo-momoi-demo.tempestsouthern.chatgpt.site), Sites versión **14**, despliegue `appgdep_6ada67550db881918ab9359ab1280818`, estado `succeeded`. `version.json` respondió HTTP 200 con iteración 13, contenido `13.0-experimental` y el commit esperado.
- Código privado: `1655712de9c9bd222c84fecb6a30292081f8c87f` en `codex/combate-con-identidad-12`; fuente Sites: `93733754d5e1df9b9dada4c7e94067bb956dd04a`. No se fusionó a `main`.
- Exportaciones Web y Windows con Godot 4.7.2, salida 0 y registros sin errores de script/exportación: `exports/v13/MundoMomoi-Web-13.zip` y `exports/v13/MundoMomoi-Windows-13.zip`. Incluyen licencias; se conservaron los ZIP 12.2.
- Verificación final: 114 comprobaciones generales, 71 del combate 13 y 50 de regresión 12, todas con salida 0. Interacción Web N2 a 393×844: asignación de puestos, inicio y firma con recarga visible; fixtures N2/N6 a varias dimensiones. [Diseño y límites](ITERACION_13.md) · [QA visual](../evidence/iteracion-13/visual-qa-final.md).
- El entrenamiento 13 usa un calendario propio de 52 enemigos y 90 s; el modo anterior conserva su calendario. El arte actual sigue lejos del concepto elegido. Quedan pendientes playtest humano sin guía, medición en teléfono físico y la producción de un conjunto artístico coherente. La CLI de captura headless se detuvo esperando un frame; no afectó las suites ni los exports.

## Entrega anterior — Iteración 12.2 (22/10/2026)

- Demo en la [misma URL pública](https://mundo-momoi-demo.tempestsouthern.chatgpt.site), Sites versión **13**, despliegue `appgdep_6ada2c86fe4081919833f3c5145c9c80`, `succeeded`. La ficha y el título de la página indican Iteración 12.
- Código del juego `0028d219036915f046afc16f87fa2133fe3ff3bf`; fuente Sites `e87fefe2172a405251bbebda491fb22538b9eab0`. Código privado en `codex/combate-con-identidad-12`, sin merge a `main`.
- Web y Windows release con Godot 4.7.2: `exports/v12.2/MundoMomoi-Web-12.2.zip` y `exports/v12.2/MundoMomoi-Windows-12.2.zip`. Ambos contienen avisos y textos de las licencias aplicables; se preservó la exportación 12.1.
- 50 comprobaciones enfocadas pasaron. La comparación final usa tres semillas emparejadas, cuatro políticas diferenciadas y dos parejas; resultados en [`balance_final12.json`](../evidence/iteracion-12/balance_final12.json). La suite general `headless_checks.gd` dejó 21 fallos por aserciones que no coinciden con la API actual; está descrito en [Iteración 12](ITERACION_12.md).
- Chromium cargó la página publicada con cero errores y advertencias en la consola; `version.json` respondió HTTP 200 e informó contenido 12.2 y el commit esperado. Capturas: [combate local](../output/playwright/captura-web-12.2.png) y [página publicada](../output/playwright/captura-publicacion-12.2.png). Esto no certifica una partida humana ni un teléfono físico.
- [Diseño, resultados y límites](ITERACION_12.md). El registro original de Carlos permanece intacto; el apéndice de Iteración 12 se añadió en Drive.

## Entrega anterior — Iteración 11 (21/10/2026)

- Publicada en la [misma URL pública](https://mundo-momoi-demo.tempestsouthern.chatgpt.site), Sites versión12, despliegue `appgdep_6ad942788f14819188efb4ec6a7a22fe`, estado `succeeded`.
- Código del juego: `3059eb6032e78fcd6168227a6c6eedb4d1334aae`; fuente Sites: `70b0bf434d16bd28ee3c6e5bc91f6b1f89dcc975`. Repositorio privado, rama `codex/ritual-combate-03`; PR1 continúa en borrador, sin merge.
- Release Web y Windows11 exportados sin errores de scripts: `exports/v11/MundoMomoi-Web-11.zip` y `exports/v11/MundoMomoi-Windows-11.zip`, con avisos/licencias preservados. itch.io sigue pendiente.
- Guardianes estáticos en el árbol, dos slots separados de brotes, emergencia máxima2usos, drops temporales y recompensa parcial de derrota. [Diseño, capturas y límites](ITERACION_11.md) · [Preguntas para Carlos](PREGUNTAS_CARLOS_11.md).
- Capturas nativas de escritorio, vertical y horizontal; asignación de botín y conservación de pelea al redimensionar observadas. El despliegue confirma publicación; no certifica comportamiento en todos los navegadores ni teléfonos físicos.
- Documento de diseño del equipo actualizado en Drive; original de Carlos preservado. No se enviaron mensajes al equipo.

---

# Distribución del prototipo

## Iteración 10 — publicación vigente (21/10/2026)

- Demo: https://mundo-momoi-demo.tempestsouthern.chatgpt.site — acceso público autorizado conservado.
- Ronda 10, Sites **11**; despliegue final `appgdep_6ad916dda5888191bec55827ab373415`, **succeeded**. La primera publicación de esta ronda fue Sites 10; se corrigió un separador sin glifo en web.
- Código `c59aae0a6f366de237c973a1ea6445db3542fb6c`; fuente Sites `07cb2cfa0c695009967b42b99d99aec86731ba6b`.
- Web y Windows release con salida 0; registros sin errores de script/exportación. ZIP: `exports/mundo-momoi-v10-web.zip` y `exports/mundo-momoi-v10-windows.zip`, licencias conservadas.
- [Diseño, simulación y límites](ITERACION_10_GUARDIA.md): intercepción, retirada, movimiento por rol, pulso de control, fichas visuales, HUD compacto y shaders del mundo.
- Capturas nativas en tres composiciones. Armería pública vertical revisada, separador corregido y registro consultado sin errores/advertencias. No certifica táctil físico, diversión ni balance humano.
- Git privado actualizado en la misma rama, PR en borrador sin merge. Drive actualizado y leído de vuelta, sin reemplazar el Doc de Carlos ni enviar mensajes.

## Iteración 09 — publicación anterior (21/10/2026)

- Demo: https://mundo-momoi-demo.tempestsouthern.chatgpt.site — audiencia pública conservada.
- Sites **9**, despliegue `appgdep_6ad9082a107c81919a3cffd9498ab389`, **succeeded**.
- Código `2b91e3c251d3fe17abef1e5158176aa4b8bfff25`; fuente Sites `2fa17658a11b15939559e1711a3b40a764fb9537`.
- Web y Windows release con salida 0, sin errores de script/exportación. ZIP: `exports/mundo-momoi-v09-web.zip` y `exports/mundo-momoi-v09-windows.zip`, con licencias conservadas.
- [Cambios, diagnóstico y límites](ITERACION_09_OLEADAS.md): 24/36/50 enemigos, guardia móvil, brotes automáticos, Paladín melee/casteo y victoria por limpieza.
- Navegador público: título 09, Paladín seleccionable e inicio de entrenamiento vertical. Registro consultado sin errores/advertencias; viewport restablecido. Verificaciones nativas y simulaciones documentadas; sin prueba física ni balance humano certificado.
- Git privado actualizado; PR 1 continúa en borrador, sin merge. Drive actualizado y leído de vuelta. Preguntas para Carlos conservadas sin enviarlas.

## Iteración 08 — publicación anterior (21/10/2026)

- Demo: https://mundo-momoi-demo.tempestsouthern.chatgpt.site — público autorizado conservado.
- Sites **8**, despliegue `appgdep_6ad8cf1fb2c4819183735e71b4f142d4`, **succeeded**.
- Código `0c53875bbdc82a6ea4db03bb857af1b99ad81fc2`; fuente Sites `be77a3a66daae0cfff2f6336ef790b20e975f32d`.
- Web/Windows release: salida 0, registros sin errores de script/exportación. ZIP: `exports/mundo-momoi-v08-web.zip` y `exports/mundo-momoi-v08-windows.zip`; licencias anteriores conservadas.
- [Cambios y límites](ITERACION_08_CLARO.md). Capturas nativas y web en `docs/media/iteracion-08-*.png`.
- Revisión web tras publicar: título 08, Entrenar inicia ÁRBOL sin muros; escritorio 1440×900 con canvas 1439×899 y vista vertical emulada. Registro consultado sin errores/advertencias. Override del navegador restablecido al terminar.
- Recorrido local: callbacks de menú, modo tree, disparo manual con daño al impacto, arrastre sin disparar e instancia/cámara conservadas al redimensionar. Sin errores ni fugas reportados en el último registro de captura. No equivale a prueba física ni a playtest de balance.
- Git privado actualizado en la rama existente; PR 1 sigue en borrador, sin merge. Drive del equipo actualizado sin reemplazar el Doc original de Carlos.


## Iteración 07 — publicación anterior (21/10/2026)

- Demo pública: https://mundo-momoi-demo.tempestsouthern.chatgpt.site
- Sites versión **7**, despliegue `appgdep_6ad8c6fec8bc81918dcfdd6523ecb71f`, estado **succeeded**.
- Código del juego: `8abfb4315d53dfb522506bcadc6daf05ade207a3`; rama `codex/ritual-combate-03`, PR 1 en borrador sin fusionar.
- Fuente de Sites: `70f474d0a865c37a00a19cc0ac0297d9a303797a`.
- Exportaciones Web y Windows release con salida 0; registros `artifacts/build-v07-web.log` y `artifacts/build-v07-windows.log` sin errores de script/exportación. No se ejecutó suite de gameplay ni playtest humano.
- ZIP locales: `exports/mundo-momoi-v07-web.zip`, `exports/mundo-momoi-v07-windows.zip`; recursos originales en `exports/v07`. Licencias Godot, Kenney, Pixelify y Atkinson incluidas.
- Capturas de refugio, armería y combate sin muros revisadas a 393×844, versionadas en `docs/media/iteracion-07-*.png`. No certifican tacto físico ni todos los dispositivos.
- [Comparación con Carlos, crítica y plan](ITERACION_07_CARLOS.md). Documento del equipo actualizado en Drive; no se reemplazó el original de Carlos.
- GitHub conserva visibilidad privada; Sites conserva acceso público autorizado.

### Historial de entregas anteriores


## Iteración 06 — entrega actual

Publicada el 21 de octubre de 2026 en https://mundo-momoi-demo.tempestsouthern.chatgpt.site. Sites confirmó `succeeded`, versión 6, despliegue `appgdep_6ad8a65b47348191899514f40aba040d`. Acceso público por URL y GitHub privado conservados.

Código final `ade7900a976e6a196f7b4c0264d1261da8a09d29`; fuente del sitio `d7be1509d6a340be407f2d6d521152a48ddd54a1`. Rama `codex/ritual-combate-03`, PR 1 en borrador, sin fusionar a main. La primera publicación de esta iteración fue la versión 5; se actualizó al detectar sustitución tipográfica y símbolos ausentes en web.

Web y Windows compilados en release con salida 0: carpetas `exports/v06/web` y `exports/v06/windows`; ZIP `exports/v06/mundo-momoi-web.zip` y `exports/v06/mundo-momoi-windows.zip`. Las licencias incluyen Atkinson Hyperlegible OFL además de Godot, Kenney y Pixelify Sans. Se conservan las exportaciones anteriores.

Capturas nativas revisadas a 393 × 844, 844 × 393 y 1440 × 900, guardadas en `docs/media/iteracion-06-*.png`; ambas orientaciones conservan reloj 01:48 durante una pausa. Registros de compilación: `artifacts/build-v06-web.log` y `artifacts/build-v06-windows.log`.

Publicación revisada en navegador con viewport 394 × 844 CSS y densidad emulada 3: el lienzo mide 1182 × 2532 y el hub muestra la composición vertical, con inicio visible y fuente incluida. Sin errores de carga en el registro consultado. El navegador integrado no soporta el envío automatizado de toques; no se certifica interacción táctil física ni todos los teléfonos. No se ejecutó una suite de gameplay.

Diseño y límites en [Iteración 06](ITERACION_06_MOBILE.md), con registro añadido al documento compartido de Drive. El documento original de Carlos se conserva.

## Iteración 05 — entrega histórica

Publicada el 21 de octubre de 2026 en https://mundo-momoi-demo.tempestsouthern.chatgpt.site. Sites confirmó `succeeded`, versión 4, despliegue `appgdep_6ad8936c39d88191aabf7ed1adba623e`. Se conserva acceso público por URL y GitHub privado.

Código del juego `6e31bbc5ca843e538ed745610ec01d66d6a16b89`; fuente del sitio `2b4cf52a165fda7d6abafdc895d8c17356c6619e`. Sigue la rama `codex/ritual-combate-03` y PR 1 en borrador, sin fusionar a main.

Web y Windows exportados en release con salida 0: `exports/v05/web`, `exports/v05/windows`, `exports/v05/mundo-momoi-web.zip` y `exports/v05/mundo-momoi-windows.zip`. Licencias externas incluidas; versiones anteriores conservadas.

Evidencias: registros `artifacts/build-v05-web.log` y `artifacts/build-v05-windows.log`; capturas `artifacts/v05-hub.png` y `artifacts/v05-battle.png`. La captura de combate revisada a 1440 × 900 también queda versionada en `docs/media/iteracion-05-combate.png`. No se ejecutaron pruebas automatizadas de gameplay ni un playtest humano. La respuesta terminal de Sites verifica publicación, no una partida completa en navegador ni compatibilidad móvil.

Diseño, cambios y límites en [Iteración 05](ITERACION_05_TIMING.md), con actualización añadida al documento compartido de Drive. El documento original de Carlos se conserva.

## Iteración 04 — entrega histórica

Publicada el 21 de octubre de 2026 en la misma URL: https://mundo-momoi-demo.tempestsouthern.chatgpt.site. Sites confirmó `succeeded`, versión 3, despliegue `appgdep_6ad87f446140819196a8737f7bd6f91a`. Se conserva acceso público por URL y repositorio GitHub privado.

Código de juego `d76e40e90339bddf153d1af7895ba35032b9d7ff`; fuente del sitio `8a36f5c3ed2224e7dcd3ee606656ef1008b6a4c2`. Continúa la rama `codex/ritual-combate-03` y PR 1 en borrador; no se fusionó a main.

Web y Windows compilados en release con Godot 4.7.2, salida 0, en `exports/v04/web` y `exports/v04/windows`. ZIP nuevos: `exports/v04/mundo-momoi-web.zip` y `exports/v04/mundo-momoi-windows.zip`. Licencias externas acompañan ambas carpetas. Se conservan las exportaciones anteriores.

Capturas locales del hub y combate revisadas a 1440 × 900: `artifacts/layout-hub.png` y `artifacts/layout-battle.png`; comparación anterior en `artifacts/layout-*-before.png`. Registros de compilación: `artifacts/build-v04-web.log` y `artifacts/build-v04-windows.log`. No se ejecutó una suite de gameplay ni un playtest humano, ni se certificó móvil. El despliegue se verificó mediante la respuesta terminal de Sites; no implica una partida completa en navegador.

Diseño y reglas en [Iteración 04](ITERACION_04_HUD.md). Actualización añadida al documento compartido de diseño en Drive, sin modificar el original de Carlos.

## Iteración 03 — entrega histórica

Exportaciones nuevas en `exports/v03/web` y `exports/v03/windows`; las carpetas de v2 se conservan. Web y Windows compilados en release con salida 0. La publicación en Sites usa el proyecto existente y conserva acceso público mediante URL; su versión se consigna al terminar el despliegue.

Publicación confirmada: iteración 03 en la versión 2 de Sites, despliegue `appgdep_6ad8233f83208191a8d25da14edee129`, estado `succeeded`. URL: https://mundo-momoi-demo.tempestsouthern.chatgpt.site. Código de gameplay `17d99f31ad6127b1b759a6a5786eb749c4a85cd4`; fuente del sitio `cd8dfc6b1af34066c73659d843c30b4665ae9072`. El código está en la rama `codex/ritual-combate-03` y [PR 1 en borrador](https://github.com/jjmilano/mundo-momoi-tower-defense/pull/1), sin fusionar a main.

El juego guarda selección y último resultado en archivos locales de laboratorio separados del progreso anterior. No hay sincronización ni telemetría remota. Se conserva el objetivo futuro PC/móvil/web, sin dar por validada la adaptación a móvil.

Las comprobaciones de las secciones históricas de abajo pertenecen a v2. Para esta iteración ver `docs/CAMBIOS_03.md`; no reutilizar resultados antiguos como certificación.

## Archivos preparados

- `exports/mundo-momoi-web.zip`: HTML5 para itch.io, con `index.html` en la raíz.
- `exports/mundo-momoi-windows.zip`: Windows x86_64, ejecutable con recursos embebidos; no requiere instalar Godot.

Construidos con Godot oficial **4.7.2.stable.official.ed1daf0bf** y plantillas oficiales de la misma versión. Fuente: https://github.com/godotengine/godot/releases/tag/4.7.2-stable

## itch.io

Demo temporal en Sites: https://mundo-momoi-demo.tempestsouthern.chatgpt.site. El usuario autorizó acceso público mediante URL; GitHub conserva visibilidad privada. La fuente del sitio vive en `sites/mundo-momoi-demo`, con su propio repositorio de Sites y `.openai/hosting.json`; no subir su `.git` al repositorio del juego. El motor WASM se comprime en gzip y se descomprime en el navegador para respetar límites de tamaño de archivos estáticos.

Crear proyecto restringido de tipo HTML y cargar el ZIP web como archivo jugable en navegador. Activar pantalla completa. El lienzo base es 1440×900; para probar en ventanas menores conviene pantalla completa. No marcar compatibilidad móvil como verificada.

La exportación usa WebGL 2 y **un solo hilo**. No necesita cabeceras COOP/COEP ni SharedArrayBuffer. El audio depende de la interacción inicial del jugador y de las políticas del navegador. El guardado web pertenece al navegador y al sitio: no se sincroniza con Windows ni entre equipos, y puede perderse al borrar sus datos.

El ZIP Windows es descarga alternativa. Windows puede advertir que el ejecutable no está firmado; no se ha comprado certificado.

## Repetir exportaciones

Abrir el proyecto en Godot 4.7.2, instalar sus plantillas y usar los presets `Web` y `Windows Desktop` de `export_presets.cfg`. Incluyen los JSON usados por el juego y excluyen documentación interna, pruebas y herramientas del repositorio.

Las licencias externas deben acompañar ambos ZIP: Godot MIT, Kenney CC0 y Pixelify Sans OFL. Los paquetes actuales contienen sus textos en archivos separados y un `THIRD_PARTY_NOTICES.txt`. No retirar esos avisos al reconstruirlos.

## Comprobaciones realizadas

- Ambas exportaciones release completadas sin errores en sus registros locales.
- Web con `index.html`, JavaScript, WASM y PCK en raíz del ZIP; `GODOT_THREADS_ENABLED = false`.
- Ejecutable Windows autónomo arrancado en modo headless durante tres fotogramas sin error de salida.
- La exportación web inició y mostró el hub en Chrome desde un servidor HTTP local, sin errores de consola. El funcionamiento dentro de itch.io y una partida humana completa allí siguen pendientes.

No se han modificado ni reiniciado perfiles de progreso como parte de la exportación.
