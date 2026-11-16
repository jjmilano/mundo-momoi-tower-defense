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
