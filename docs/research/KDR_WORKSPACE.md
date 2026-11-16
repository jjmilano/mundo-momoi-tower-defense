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

DeepSeek Harness identifica cada espacio de trabajo por la ruta de sus sesiones, y esa ruta la
guarda **canonicalizada** (`realpath`), no tal como se escribió:

- `~/.dsh/storages/workspace.json` guarda cada espacio con su `path` canónico;
- la pertenencia de una sesión se decide comparando `realpath(header.cwd)` con ese `path`:
  `WorkspaceEntity.sessionIds` filtra los candidatos con `host.candidateMatches(id, record.path)`,
  y `attachSession` rechaza la operación con «its cwd resolves to …» si no coinciden exactamente;
- los chats viven en `~/.dsh/sessions/--C-Users-jjmil-Documents-King~0020dies~0020rich~0020KDR--/`
  (15 sesiones, incluida la sesión de investigación que seguía abierta).

Mover la carpeta sin conservar la ruta habría dejado esa entrada apuntando a un directorio
inexistente y los chats fuera de su espacio. La junction hace que la ruta antigua siga resolviendo
al lugar nuevo, así que las sesiones siguen leyendo sus archivos desde donde los esperan — pero
**la junction no alcanza para que el registro siga válido**: al canonicalizar, el `path` guardado
deja de coincidir con el de las sesiones. Eso pasó, y está documentado abajo con su reparación.

> No borrar la junction sin antes reparar el registro del espacio en DSH (ver más abajo).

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

## Registro de DSH: intento de unificación, caída y reparación (2026-11-16)

Primero se intentó dejar **una sola lista de chats en «Mundo Momoi»**: se movieron las 15
grabaciones de sesión a `~/.dsh/sessions/--C-Users-jjmil-Documents-ChatGPT-Mundo~0020Momoi--/`
(dejando una junction por sesión en la carpeta vieja) y se sacó la entrada «King Dies Rich (KDR)»
del registro, con backup completo previo en
`~/.dsh/backups/kdr-merge-20261116-152140/` (`workspace.json` y las dos raíces de sesiones).

Ese intento no funcionó, y la documentación original de esta mudanza lo dio por bueno demasiado
pronto:

- Al reiniciar, `~/.dsh/storages/workspace.json` quedó con **7 espacios y sin la fila KDR**
  (`updatedAt` 2026-11-16T18:23:13Z): DSH reescribe el archivo completo desde memoria al arrancar y
  al mutar. Los chats KDR no aparecieron en ningún grupo, ni en «Mundo Momoi» ni fuera de él.
- De las 15 sesiones, solo **3** habían estado alguna vez en la fila (20c9a1f0, 11a34622 y la semilla
  2927e9b5); las otras 12 nunca estuvieron registradas en ningún espacio.

**Causa.** La fila guardaba `path: C:\Users\jjmil\Documents\King dies rich KDR` tal como se
escribió. Como esa ruta pasó a ser una junction, `realpath(header.cwd)` de cada sesión devuelve
`C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi\kdr-workspace`, y la pertenencia se resuelve por
igualdad exacta contra `path`. Sin coincidencia, la fila quedó huérfana y desapareció. Tampoco era
posible sumar las 15 sesiones a «Mundo Momoi»: su `cwd` canónico es otro y `attachSession` rechaza
la mezcla («its cwd resolves to …»).

**Reparación** (misma fecha, 19:19Z, con la app cerrada). Se reinsertó la fila
`61203628-cccd-4303-b4ae-32781b6136c6` con `path` canónico
`C:\Users\jjmil\Documents\ChatGPT\Mundo Momoi\kdr-workspace`, título «King Dies Rich (KDR)» y las
15 sesiones ordenadas por antigüedad, en primer lugar del registro. Backup automático en
`~/.dsh/storages/workspace.json.bak-20261116T191920`. El procedimiento es reutilizable:
`C:\Users\jjmil\.dsh\fix-workspace-kdr.mjs` (se lanza con `fix-workspace-kdr.cmd`) espera a que no
quede ningún proceso `DeepSeek Harness.exe`, relee las cabeceras de sesión, reescribe el archivo de
forma atómica y valida que no haya rutas ni sesiones duplicadas antes de guardar.

**Verificación posterior.** 8 espacios en el registro; «King Dies Rich (KDR)» primero, con las 15
sesiones; las 15 cabeceras resuelven exactamente al `path` del grupo (15/15); ninguna ruta duplicada;
ninguna sesión contada dos veces; «Mundo Momoi» conserva sus 4 sesiones. La app arrancó sin errores de
validación y no volvió a escribir el archivo. Los chats van del 2026-11-04 al 2026-11-11;
`session-2927e9b5` (347 B) es una semilla vacía y sigue en la lista de archivadas.

**Regla durable.** El registro se guarda entero desde memoria: cualquier escritura debe conservar el
orden de `workspaceIds`, la unicidad de rutas y sesiones y el `path` **canónico**. Nunca registrar un
espacio por una ruta junction o symlink; si una carpeta se reemplaza por una junction, hay que
reescribir el `path` del espacio con la app cerrada.
