# Iteración 12 — amenazas legibles y respuestas con timing

**22/10/2026 · cierre 12.2.** Se conserva el combate de tres fases, 80 enemigos, dos guardianes estáticos, ataques básicos automáticos, apoyos separados y emergencia limitada. No se cambiaron vida, daño, velocidad, recompensas ni perfiles. P0/P1 y el bloqueo perfecto de Amparo siguen vigentes; no se agregaron P3/P4.

## Cambios y calendario

- `data/waves.json` define el calendario, las entradas y los tres escenarios diagnósticos. Cada fase ahora dura **36 s** (108 s en total); la última entrada llega en el segundo **34** de la fase final (segundo **106** del ritual). Se mantienen los grupos de 18, 26 y 36 enemigos, 80 en total. El cambio responde a la campaña 12.1 comprimida a 72 s: da más tiempo entre grupos para observar, decidir y responder, sin inflar estadísticas.
- Se mantiene el registro local versionado por partida (`schema_version: 1`) en `user://combat_logs/<run_id>.json`: semilla, equipo, contenido, eventos, métricas y resultado. Guarda de forma atómica, no reemplaza `run_id` existentes y no incluye red ni identidad personal. Abandonar no entrega recompensa.
- Los eventos de amenaza no dependen del render. El HUD prioriza una amenaza concreta; la vista muestra carga y resolución. El Demoledor expuesto durante 2,5 s recibe 1,25× daño. El targeting mantiene candidatos 150 ms, prioriza amenazas y utilidad, desempata por ID y revalida al activar. Sin blanco válido, el poder no se consume ni entra en recarga.
- Amparo temprano reduce daño; dentro de los últimos 0,8 s de la carga del Demoledor cancela el golpe, evita el impacto y lo expone 2,5 s. La acción queda registrada como interrupción y `perfect_block`.

## Comparación de campaña

Se repitieron las mismas semillas **42, 7319 y 20261020** en cada política y pareja. Todas usan dos puestos, brotes Espino/Escarcha y defensa de árbol. Las políticas quedan separadas así:

- **Pasiva:** no activa poderes.
- **Inmediata:** activa un poder con objetivo útil cuando vuelve de recarga, sin esperar una señal.
- **Solo señales:** usa interrupciones ante amenazas; el Centinela intenta Amparo perfecto ante el Demoledor. No usa daño oportunista.
- **Mixta:** conserva esas respuestas y aprovecha ventanas de daño/curación cuando hay blanco válido.

El bot de solo señales sirve para aislar la respuesta al aviso; no representa una estrategia humana completa. La política mixta cubre el uso oportuno de daño además de interrupciones y Amparo.

| Pareja | Política | Victorias / 3 | Tiempo medio (s) | Interrupciones medias | Bloqueos perfectos medios |
| --- | --- | ---: | ---: | ---: | ---: |
| Vigía + Tejedor | Pasiva | 0 | 103,0 | 0 | 0 |
| Vigía + Tejedor | Inmediata | 3 | 115,5 | 0 | 0 |
| Vigía + Tejedor | Solo señales | 1 | 124,0 | 7,33 | 0 |
| Vigía + Tejedor | Mixta | 3 | 117,3 | 2 | 0 |
| Centinela + Vigía | Pasiva | 3 | 128,9 | 0 | 0 |
| Centinela + Vigía | Inmediata | 3 | 121,5 | 0 | 0 |
| Centinela + Vigía | Solo señales | 3 | 124,6 | 2,33 | 2,33 |
| Centinela + Vigía | Mixta | 3 | 120,3 | 1 | 1 |

La pareja Vigía/Tejedor pasiva aún pierde 3/3; el bot que responde solo a señales gana 1/3, aunque interrumpe más, porque no aprovecha daño oportuno. No se ajustaron estadísticas para garantizar que un bot gane. En `learning`, `cross_pressure` y `final_break`, todas las combinaciones de equipo y política ganaron el escenario aislado; eso verifica contratos diagnósticos, no prueba que la campaña sea divertida ni equilibrada. El detalle completo de 24 campañas, 24 filas de escenarios y timings de Amparo está en [`balance_final12.json`](../evidence/iteracion-12/balance_final12.json). Los antiguos `post_p1.json` y `post_p2.json` quedan preservados como resultados de 12.1.

La prueba acotada de Amparo repite temprano y perfecto con las tres semillas diagnósticas. El golpe causa 38 de daño:

| Momento de Amparo | Daño al núcleo | Daño evitado | Bloqueo perfecto | Exposición |
| --- | ---: | ---: | ---: | ---: |
| Temprano, carga restante 1,2 s | 9,5 | 28,5 | 0 | 0 s |
| Perfecto, carga restante 0,6 s | 0 | 38 | 1 | 2,5 s |

## Verificación y distribución

- Godot **4.7.2** importó el proyecto; las comprobaciones enfocadas pasaron **50/50**. El registro está en `evidence/iteracion-12/focused-checks-final-20261022-2.log`.
- La simulación generó 24 campañas emparejadas y los tres grupos de escenario con `content_version: 12.2`; salida: `evidence/iteracion-12/balance-final-run-20261022.log` y [`balance_final12.json`](../evidence/iteracion-12/balance_final12.json).
- También se ejecutó `tests/headless_checks.gd`: terminó con **21 fallos**. El log incluye llamadas y supuestos que no corresponden a la API vigente, por ejemplo `get_status().threats` y `Main.accelerate_skill`; no se cuenta como una suite aprobada ni se atribuye a un cambio de equilibrio de 12.2. Está preservado en `evidence/iteracion-12/headless-checks-final-20261022.log`.
- Web y Windows se compilaron en release con Godot 4.7.2: carpetas y paquetes `exports/v12.2/web`, `exports/v12.2/windows`, `exports/v12.2/MundoMomoi-Web-12.2.zip` y `exports/v12.2/MundoMomoi-Windows-12.2.zip`. Ambos ZIP incluyen los seis avisos/textos de licencia de Godot MIT, Kenney CC0, Pixelify Sans OFL y Atkinson Hyperlegible OFL. Los registros están en `evidence/iteracion-12/web-export-12.2-final.log` y `windows-export-12.2-final.log`.

Captura de la exportación Web local en navegador (fase 2/3, 37 s restantes, vista de enemigos y próxima entrada):

![Combate de Iteración 12.2 en navegador](../output/playwright/captura-web-12.2.png)

La captura muestra una partida puntual, no una sesión humana completa ni validación en un teléfono físico. La simulación y la compilación tampoco demuestran diversión. Siguen pendientes sesiones con personas y revisión en hardware móvil. El borrador de adaptación permanece en `codex/portabilidad-borrador`.

## Publicación

- La **versión 13 de Sites** quedó en estado `succeeded`, despliegue `appgdep_6ada2c86fe4081919833f3c5145c9c80`; URL pública conservada: <https://mundo-momoi-demo.tempestsouthern.chatgpt.site>. El título del Site y el de la página ahora indican Iteración 12.
- El juego se entregó en el commit `0028d219036915f046afc16f87fa2133fe3ff3bf`, rama privada `codex/combate-con-identidad-12`; la fuente Sites quedó en `e87fefe2172a405251bbebda491fb22538b9eab0`. La versión guardada 13 apunta a ese snapshot exacto. El código no se fusionó a `main`.
- El navegador cargó la publicación con título `Mundo Momoi — Guardianes del claro 12`; la consola consultada mostró cero errores y advertencias. `version.json` respondió HTTP 200 con `content_version: 12.2` y el commit del juego esperado.

Captura de la página publicada:

![Página publicada de Iteración 12.2](../output/playwright/captura-publicacion-12.2.png)

La publicación confirma el artefacto y su carga en Chromium; no sustituye una partida humana completa ni una prueba en teléfono físico.
