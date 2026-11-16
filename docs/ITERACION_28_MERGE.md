# Iteración 28 — merge del paquete de conocimiento KDR al repositorio

Fecha: 2026-11-16. Rama de trabajo: `codex/merge-kdr-research`, base `main` `238290a`.
Commit de integración: `7a3a76d` «docs: merge the King Dies Rich 1.8.0 knowledge pack into the repository»
(15 archivos, +13.116). Merge fast-forward a `main` y push a `origin/main`.

## Qué se integró

El paquete de investigación de **King Dies Rich 1.8.0** que se produjo en el proyecto separado
`C:\Users\jjmil\Documents\King dies rich KDR` queda ahora dentro de este repositorio, como
documentación de investigación, en:

```text
docs/research/kdr-1.8.0/
├── 00_INDEX.md
├── 01_STACK_Y_APP_NATIVA.md
├── 02_LOOP_DE_COMBATE.md
├── 03_ESCUELAS_HABILIDADES_Y_ARMAS.md
├── 04_ITEMS_LOOT_Y_EQUIPO.md
├── 05_ECONOMIA_PROGRESION_Y_REINO.md
├── 06_META_RETENCION_Y_MONETIZACION.md
├── 07_UI_FLUJOS_E_IDIOMAS.md
├── 08_ASSETS_AUDIO_Y_CONTENIDO.md
├── 09_APLICACION_A_MUNDO_MOMOI.md
├── 10_DATOS_ESTRUCTURADOS.json
├── KDR_KB_STATUS.json
└── README.md
```

`README.md` documenta la procedencia (XAPK `King+Dies+Rich_1.8.0_APKPure.xapk`, SHA-256
`5dc80228…cccb6b`; `base.apk`, SHA-256 `871C567F…A3F1EF`), el método de análisis estático
(DEX/AXML/ARSC propios, bundle Vite desminificado, sin ejecutar el APK), las etiquetas de certeza
A/B/C/D, el índice de capítulos y la relación con las investigaciones previas `RESEARCH_15`,
`RESEARCH_20` y `RESEARCH_21` de este repositorio.

## Verificación del merge

- SHA-256 de los 12 archivos copiados comparado con el origen: `MISMATCH=0`.
- Enlaces relativos del `README.md` nuevo corregidos de `../ITERACION_*` a `../../ITERACION_*`;
  todos resuelven a documentos existentes.
- `README.md` raíz enlaza el paquete en el párrafo de la base de conocimiento.
- `docs/ITERACION_23_KDR_INDEX.md` enlaza la copia íntegra en `docs/research/kdr-1.8.0/`.
- No se tocó código, datos de juego, assets ni guardados; el contenido es documentación de
  investigación y conserva la regla de no copiar código, textos ni assets propietarios.

## Espacio de trabajo KDR (mudanza física)

Además de los documentos, el **espacio de trabajo completo** de la investigación
(`C:\Users\jjmil\Documents\King dies rich KDR`, 4.652 archivos, 1.307.326.888 B) se movió a
`Mundo Momoi\kdr-workspace\`. La ruta original queda como junction de directorio hacia esa carpeta,
así que las sesiones siguen leyendo sus archivos desde donde los esperan. Verificación de la
mudanza: mismo número de archivos y bytes antes/después y SHA-256 idénticos en dos archivos de
control; la sesión activa siguió leyendo sus archivos desde el directorio original.
`kdr-workspace/` está en `.gitignore` por tamaño y por contener el APK de terceros; solo se
versiona el paquete curado.

El primer intento de dejar **una sola lista de chats** en DeepSeek Harness falló y se reparó el mismo
día. DSH guarda el `path` canónico de cada espacio y decide la pertenencia comparando
`realpath(header.cwd)` de cada sesión contra él; la entrada antigua conservaba la ruta de la junction
sin canonicalizar, dejó de coincidir con las 15 sesiones y al reiniciar el registro quedó sin ella
(7 espacios). Se reinsertó con `path: ...\Mundo Momoi\kdr-workspace` y las 15 sesiones, con la app
cerrada y backup previo. Tampoco se pueden sumar a «Mundo Momoi»: tienen otro `cwd` canónico y DSH
rechaza esa mezcla. Causa, reparación y verificación en [KDR_WORKSPACE](research/KDR_WORKSPACE.md).

## Limpieza asociada (mismo turno)

- El build y el paquete de la iteración 27 se habían escrito por error en
  `C:\Users\jjmil\Documents\King dies rich KDR\exports\iter27`. Se movieron a `exports/iter27` de
  este repo y se verificaron los 9 hashes de `SHA256SUMS.txt` contra los archivos (`BAD=0`).
- `.gitignore` cubre ahora `tmp/`, `.playwright-cli/`, `__pycache__/` y `*.pyc`; se eliminaron
  `tmp/` y `.playwright-cli/` del árbol de trabajo.
- Se podaron las ramas locales ya fusionadas en `main`; se conserva `codex/portabilidad-borrador`
  por no estar fusionada.
- `docs/DISTRIBUCION.md` registra el corte de la iteración 27 como el más reciente.
- Los exports históricos (`v03`…`v22`, `itch-*`, `iteracion-23`, `iter24`, `iter25-release`,
  `iter26`, `iter27`) se conservan porque los documentos de cada iteración los referencian.

## Límites

- El paquete describe un APK de terceros; no se distribuyen binarios, assets ni código del juego.
- La publicación en itch.io sigue siendo una acción externa de José (requiere credenciales) y no
  forma parte de este merge.
