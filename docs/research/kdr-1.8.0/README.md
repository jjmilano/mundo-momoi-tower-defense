# Base de conocimiento — King Dies Rich 1.8.0

Copia integrada en el repositorio del paquete de conocimiento que originó las iteraciones 23–27 de
Mundo Momoi. Son **notas de investigación propias** sobre el funcionamiento de King Dies Rich 1.8.0,
obtenidas por análisis estático del APK; no incluyen código, arte, audio, textos, nombres ni datos
propietarios del juego.

## Procedencia y método

- Fuente: `King+Dies+Rich_1.8.0_APKPure.xapk` (APKPure), verificado en el momento del análisis.
- Paquete `com.outlane.kingdiesrich`; `versionName` 1.8.0, `versionCode` 22; `minSdk` 32, `targetSdk` 36.
- `base.apk` (31.185.883 B) SHA-256 `871C567F650E09F4C8F0716BD627956796DF6888D727056E08826A7ECBA3F1EF`;
  XAPK (31.783.299 B) SHA-256 `5dc80228f42545b5752ceffeb50fe0705ba96f76018f81be6cbdff8b32cccb6b`.
- Análisis **estático**: extracción del XAPK, lectura de `assets/www` (bundle Vite), formato del
  bundle con Prettier y parsers propios en Python para DEX, AndroidManifest.xml (AXML) y
  resources.arsc. Nunca se instaló ni ejecutó el APK, no se usó Java ni herramientas de terceros,
  y el APK no se redistribuye.
- La evidencia se cita como `archivo:línea` sobre el bundle embellecido (`work/js/pretty/main-CCS9BKh0.js`
  en el espacio de trabajo original) y sobre el inventario nativo (`work/out/native/`).

## Cómo leerlo

Cada afirmación lleva una etiqueta de certeza:

- **A** — leído directamente en el código, los datos o el manifiesto.
- **B** — deducido de varias piezas coherentes, sin ejecución.
- **C** — inferencia razonable con evidencia parcial.
- **D** — pregunta abierta o dato no verificado.

El análisis es de caja blanca sobre el bundle: el juego es una WebView con Canvas 2D y un puente
nativo fino, de modo que la lógica de juego vive en JavaScript. Sin ejecución no se pueden verificar
FPS, latencias ni valores efectivos tras los clamps; eso quedó marcado en cada capítulo.

## Contenido

| Archivo | Qué cubre |
| --- | --- |
| `00_INDEX.md` | Ficha del APK, método, descripción de capítulos, correcciones a informes previos, gaps y límites |
| `01_STACK_Y_APP_NATIVA.md` | Actividad y app nativa, bridge `KDRNative`, almacenamiento, licencia, billing, backends y analítica |
| `02_LOOP_DE_COMBATE.md` | Bucle de combate, stats base, disparo automático, daño, escalado de enemigos, élites, topes, arenas |
| `03_ESCUELAS_HABILIDADES_Y_ARMAS.md` | Siete escuelas, umbrales de maestría y dominio, armas y efectos |
| `04_ITEMS_LOOT_Y_EQUIPO.md` | Ranuras, rarezas, afijos, sets, gemas, tiradas de loot y valor de venta |
| `05_ECONOMIA_PROGRESION_Y_REINO.md` | Monedas, costes, mercado, forja, reforge, reino de 72 nodos y curva de XP |
| `06_META_RETENCION_Y_MONETIZACION.md` | Reino, bestiario, fama, heraldos, tienda y flujos de retención (sin copiar contenido) |
| `07_UI_FLUJOS_E_IDIOMAS.md` | Pantallas, navegación, ajustes, accesibilidad, i18n y textos propios de la UI |
| `08_ASSETS_AUDIO_Y_CONTENIDO.md` | Inventario de assets, atlas de sprites, música/SFX, fuentes y empaquetado |
| `09_APLICACION_A_MUNDO_MOMOI.md` | Traducción del aprendizaje a este proyecto: contratos, tuning, roadmap F0–F5 y matriz de adopción |
| `10_DATOS_ESTRUCTURADOS.json` | Datos verificados en JSON (nativo, gameplay, contenido y aplicación a Momoi) |
| `KDR_KB_STATUS.json` | Estado de la base (cobertura, certeza, gaps) y procedencia |

## Relación con la investigación anterior del repo

`docs/RESEARCH_15_KING_DIES_RICH.md`, `RESEARCH_20_KDR_APK.md`, `RESEARCH_20_FLUIDEZ_KDR.md` y
`RESEARCH_21_KDR_MENUS.md` son cortes anteriores del mismo estudio. Este paquete los consolida,
corrige y amplía; `00_INDEX.md` documenta las diferencias y las correcciones aplicadas.

## Cómo se usó en el juego

- [Iteración 23](../../ITERACION_23_KDR_INDEX.md): F1 presión y escalado, F2 loot y economía,
  F3 afinidades con dominio, F4 refugio (dificultad, kits, botín, historial de introducción),
  F5 ajustes/audio/export-import, F6 i18n ES/EN.
- [Iteración 24](../../ITERACION_24_INDEX.md): ritmo de combate, UX móvil, release limpio y QA web.
- [Iteración 25](../../ITERACION_25_INDEX.md): higiene, paquete de publicación, performance y pulido.
- [Iteración 26](../../ITERACION_26_INDEX.md): crítico elegible, niveles hasta 12, onboarding y
  alto contraste.
- [Iteración 27](../../ITERACION_27_INDEX.md): historial visible de defensas en el Códice.

La regla de identidad se mantiene en todo el proceso: Momoi conserva su paleta carbón/ámbar, sus
textos y su lore; nada se copió de KDR.

## Licencia y límites

Estas notas son documentación técnica interna del proyecto. No reproducen material protegido del
juego analizado y no deben publicarse como documentación oficial de King Dies Rich. Si se analiza una
versión futura, crear `kdr-<versión>/` y actualizar este índice en lugar de sobrescribir esta carpeta.
