# Espacio de trabajo KDR dentro de Mundo Momoi

Fecha: 2026-11-16.

El proyecto de investigación de King Dies Rich que vivía en
`C:\Users\jjmil\Documents\King dies rich KDR` ahora está físicamente dentro de este repositorio:

```text
C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi\kdr-workspace\
```

La ruta original se conserva como **junction de directorio**:

```text
C:\Users\jjmil\Documents\King dies rich KDR  ->  C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi\kdr-workspace
```

## Por qué la junction

DeepSeek Harness identifica cada espacio de trabajo por la ruta literal:

- `~/.dsh/storages/workspace.json` guarda la entrada `King Dies Rich (KDR)` con
  `path: C:\Users\jjmil\Documents\King dies rich KDR`;
- los chats viven en `~/.dsh/sessions/--C-Users-jjmil-Documents-King~0020dies~0020rich~0020KDR--/`
  (15 sesiones, incluida la sesión de investigación que sigue abierta).

Mover la carpeta sin conservar la ruta habría dejado esa entrada apuntando a un directorio
inexistente y los chats fuera de su espacio. La junction hace que la ruta antigua resuelva al
nuevo lugar, así que **el espacio de trabajo y sus chats siguen exactamente donde estaban**,
mientras los archivos pasan a formar parte del proyecto de Mundo Momoi.

> No borrar la junction sin antes re-agregar el espacio de trabajo en DSH y migrar sus sesiones.

## Verificación de la mudanza

- Antes: 4.652 archivos, 1.307.326.888 B en `...\King dies rich KDR`.
- Después: 4.652 archivos, 1.307.326.888 B accesibles desde la ruta antigua (a través de la
  junction) y desde `kdr-workspace\`.
- SHA-256 de `KDR_GAME_KNOWLEDGE/00_INDEX.md` y de `MENU_STATUS_21.json` idénticos antes y después.
- La sesión activa siguió leyendo `scratch\base.apk` y `MENU_STATUS_21.json` desde su directorio
  de trabajo original después de la mudanza.

## Qué contiene el espacio

- `KDR_GAME_KNOWLEDGE/` — los 12 documentos de la investigación KDR 1.8.0 (copia canónica
  publicada, versionada en este repo, en [`docs/research/kdr-1.8.0/`](kdr-1.8.0/README.md)).
- `scratch/` — XAPK/APK base y bundle desminificado usados como evidencia local.
- `work/` — herramientas propias (parsers DEX/AXML/ARSC), JS formateado, logs de verificación,
  evidencia de las iteraciones y protocolos Ralph.
- `MENU_REPORT_21.md`, `MENU_FEATURES_21.csv`, `MENU_STATUS_21.json` — análisis de menús y
  progresión de una fase anterior.

## Git y límites

- `kdr-workspace/` está en `.gitignore`: contiene ~1,25 GB y binarios de terceros (APK) que no
  deben distribuirse.
- Lo que sí se versiona es el paquete curado de investigación en `docs/research/kdr-1.8.0/`.
- El APK base y el XAPK quedan como evidencia local únicamente; no se publican ni se comparten.

## Unificación en DSH: una sola lista de chats

El 2026-11-16 también se unificó el espacio en DeepSeek Harness para que los chats de KDR y los de
Mundo Momoi aparezcan en **un mismo espacio de trabajo** («Mundo Momoi»):

- Las 15 grabaciones de sesión del espacio KDR se movieron de
  `~/.dsh/sessions/--C-Users-jjmil-Documents-King~0020dies~0020rich~0020KDR--/` a
  `~/.dsh/sessions/--C-Users-jjmil-Documents-ChatGPT-Mundo~0020Momoi--/`; en la ruta vieja queda
  una junction por sesión para que cualquier escritura en curso siga llegando al archivo nuevo.
- `~/.dsh/storages/workspace.json` ya no tiene la entrada «King Dies Rich (KDR)»: sus tres sesiones
  registradas se agregaron al espacio «Mundo Momoi». Los chats antiguos conservan su `cwd` original
  (`C:\Users\jjmil\Documents\King dies rich KDR`, que resuelve por la junction al `kdr-workspace`).
- Backup previo completo en
  `~/.dsh/backups/kdr-merge-20261116-152140/` (`workspace.json`, raíz de sesiones KDR y de Momoi).
- Para ver el cambio en la interfaz hay que recargar la ventana o reiniciar la app: el registro de
  espacios se lee al iniciar.

Riesgo a tener en cuenta: si DSH reescribe `workspace.json` desde memoria al cerrar, habría que
repetir la unificación tras el reinicio; el backup permite volver atrás sin pérdida.
